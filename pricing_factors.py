"""
Real-Time Shipping Pricing Factors
====================================
Fetches live data from public APIs to compute dynamic price multipliers.

Sources used:
  - OilPrice API (PRIMARY) — Brent Crude spot price (live, keyed)
    https://api.oilpriceapi.com  — code: BRENT_CRUDE_USD
  - EIA (FALLBACK) — US on-highway diesel price (free, no key)
    https://api.eia.gov
  - Open Exchange Rates — USD rates for currency-adjusted pricing
    https://open.er-api.com/v6/latest/USD
  - Calendar-based seasonal demand (FedEx/UPS published peak surcharge schedules)
  - Lead-time logic (industry standard: last-minute bookings cost 20-40% more)

Fuel surcharge method:
  Carriers (FedEx, DHL, UPS) publish weekly fuel surcharge tables keyed to
  Brent Crude price brackets (not diesel directly).  We replicate those tables:
    < $60/bbl  →  +8%     $60–75   → +12%    $75–90  → +16%
    $90–105    → +20%    $105–115  → +24%    > $115   → +28%
"""

import requests
import time
import os
from datetime import datetime, timedelta

# ─────────────────────────────────────────────────────────────────────────────
# CACHE — refresh each source at most once every 6 hours
# ─────────────────────────────────────────────────────────────────────────────
_CACHE_TTL = 21_600  # 6 hours in seconds

_fuel_cache = {'multiplier': None, 'raw_price': None, 'price_type': None,
               'source': None, 'fetched_at': 0}
_fx_cache   = {'rates': None, 'fetched_at': 0}

# ─────────────────────────────────────────────────────────────────────────────
# 1. FUEL SURCHARGE
#    Primary:  OilPrice API  →  Brent Crude $/barrel
#    Fallback: EIA API       →  US diesel $/gallon  (converted via 1 bbl ≈ 42 gal)
# ─────────────────────────────────────────────────────────────────────────────
_OIL_API_KEY = os.getenv("OIL_API_KEY", "")
_OIL_API_URL = "https://api.oilpriceapi.com/v1/prices/latest?by_code=BRENT_CRUDE_USD"

# EIA diesel fallback
_EIA_URL = (
    "https://api.eia.gov/v2/petroleum/pri/gnd/data/"
    "?frequency=weekly&data[0]=value"
    "&facets[duoarea][]=NUS&facets[product][]=EPD2DXL0"
    "&sort[0][column]=period&sort[0][direction]=desc"
    "&offset=0&length=1&api_key=DEMO_KEY"
)

# Static monthly Brent Crude averages (2023-2024 historical) for full offline use
_BRENT_FALLBACK_BY_MONTH = {
    1: 80.0, 2: 82.5, 3: 84.0, 4: 87.0, 5: 76.5,
    6: 74.8, 7: 79.0, 8: 84.5, 9: 92.0, 10: 89.0,
    11: 81.5, 12: 77.0,
}


def _brent_barrel_to_multiplier(brent_usd: float) -> float:
    """
    Convert Brent Crude price ($/barrel) to a shipping fuel surcharge multiplier.

    Based on FedEx / DHL published International Fuel Surcharge Index tables
    (publicly released quarterly — these bracket are representative):
      < $60     →  1.08   $60-75   →  1.12   $75-90  →  1.16
      $90-105   →  1.20   $105-115 →  1.24   > $115   →  1.28
    Clamped: never below 1.06 (carriers always charge some surcharge).
    """
    if brent_usd < 60:
        return 1.08
    elif brent_usd < 75:
        return round(1.08 + (brent_usd - 60) / 15 * 0.04, 4)   # 1.08 → 1.12
    elif brent_usd < 90:
        return round(1.12 + (brent_usd - 75) / 15 * 0.04, 4)   # 1.12 → 1.16
    elif brent_usd < 105:
        return round(1.16 + (brent_usd - 90) / 15 * 0.04, 4)   # 1.16 → 1.20
    elif brent_usd < 115:
        return round(1.20 + (brent_usd - 105) / 10 * 0.04, 4)  # 1.20 → 1.24
    else:
        return min(1.35, round(1.24 + (brent_usd - 115) / 30 * 0.11, 4))  # 1.24 → 1.35


def get_fuel_multiplier() -> dict:
    """
    Returns current fuel surcharge multiplier sourced from:
      1. OilPrice API (Brent Crude live) — primary
      2. EIA diesel API                  — secondary
      3. Static historical monthly table — offline fallback
    Cached for 6 hours.
    """
    global _fuel_cache
    now = time.time()

    if _fuel_cache['multiplier'] is not None and (now - _fuel_cache['fetched_at']) < _CACHE_TTL:
        return {
            'multiplier':  _fuel_cache['multiplier'],
            'raw_price_usd': _fuel_cache['raw_price'],
            'price_type':  _fuel_cache['price_type'],
            'source':      _fuel_cache['source'],
        }

    # ── Primary: OilPrice API (Brent Crude) ──────────────────────────────────
    try:
        if not _OIL_API_KEY:
            raise RuntimeError("OIL_API_KEY is not configured")

        resp = requests.get(
            _OIL_API_URL,
            headers={'Authorization': f'Token {_OIL_API_KEY}'},
            timeout=7,
        )
        if resp.status_code == 200:
            body = resp.json()
            if body.get('status') == 'success':
                brent = float(body['data']['price'])
                updated = body['data'].get('updated_at', '')[:10]
                chg24h = body['data'].get('changes', {}).get('24h', {})
                pct_change = chg24h.get('percent', 0)
                multiplier = _brent_barrel_to_multiplier(brent)
                note = f"OilPriceAPI Brent Crude ({updated}"
                if pct_change:
                    direction = '+' if pct_change > 0 else ''
                    note += f", {direction}{pct_change:.1f}% vs prev day"
                note += ")"
                _fuel_cache.update({
                    'multiplier': multiplier,
                    'raw_price': brent,
                    'price_type': 'Brent Crude $/barrel',
                    'source': note,
                    'fetched_at': now,
                })
                return {'multiplier': multiplier, 'raw_price_usd': brent,
                        'price_type': 'Brent Crude $/barrel', 'source': note}
    except Exception:
        pass  # Fall through to EIA

    # ── Secondary: EIA diesel ─────────────────────────────────────────────────
    try:
        resp = requests.get(_EIA_URL, timeout=6)
        if resp.status_code == 200:
            body = resp.json()
            records = body.get('response', {}).get('data', [])
            if records:
                diesel_gal = float(records[0]['value'])
                # Convert diesel $/gal → Brent-equivalent $/bbl for bracket lookup
                # Rough parity: diesel $/gal × 42 × 0.70 ≈ Brent equivalent
                brent_equiv = diesel_gal * 42 * 0.70
                multiplier = _brent_barrel_to_multiplier(brent_equiv)
                source = f"EIA diesel ${diesel_gal:.3f}/gal ({records[0]['period']})"
                _fuel_cache.update({
                    'multiplier': multiplier,
                    'raw_price': diesel_gal,
                    'price_type': 'US Diesel $/gallon',
                    'source': source,
                    'fetched_at': now,
                })
                return {'multiplier': multiplier, 'raw_price_usd': diesel_gal,
                        'price_type': 'US Diesel $/gallon', 'source': source}
    except Exception:
        pass

    # ── Fallback: static monthly Brent average ────────────────────────────────
    month = datetime.now().month
    brent = _BRENT_FALLBACK_BY_MONTH.get(month, 82.0)
    multiplier = _brent_barrel_to_multiplier(brent)
    source = f"static monthly avg Brent ${brent:.0f}/bbl"
    _fuel_cache.update({
        'multiplier': multiplier,
        'raw_price': brent,
        'price_type': 'Brent Crude $/barrel (static)',
        'source': source,
        'fetched_at': now,
    })
    return {'multiplier': multiplier, 'raw_price_usd': brent,
            'price_type': 'Brent Crude $/barrel (static)', 'source': source}


# ─────────────────────────────────────────────────────────────────────────────
# 2. LIVE EXCHANGE RATES  (open.er-api.com — always free, no key)
# ─────────────────────────────────────────────────────────────────────────────
_FX_URL = "https://open.er-api.com/v6/latest/USD"

# Pairs that have historically elevated shipping costs when USD is strong
# (exporter countries whose goods get cheaper in USD = more export volume = higher demand)
_HIGH_DEMAND_FX_COUNTRIES = {'China', 'Vietnam', 'Malaysia', 'Indonesia', 'Thailand', 'India'}


def get_exchange_rates() -> dict:
    """Fetch current USD exchange rates. Cached 6 hours."""
    global _fx_cache
    now = time.time()

    if _fx_cache['rates'] is not None and (now - _fx_cache['fetched_at']) < _CACHE_TTL:
        return _fx_cache['rates']

    try:
        resp = requests.get(_FX_URL, timeout=6)
        if resp.status_code == 200:
            body = resp.json()
            if body.get('result') == 'success':
                rates = body['rates']   # {'EUR': 0.92, 'CNY': 7.24, ...}
                _fx_cache.update({'rates': rates, 'fetched_at': now})
                return rates
    except Exception:
        pass

    return {}  # Empty dict → multiplier will default to 1.0


def get_fx_multiplier(origin_country: str, dest_country: str) -> dict:
    """
    Returns exchange-rate-based demand multiplier.
    When the USD is very strong vs origin currency, export demand rises → higher shipping prices.
    """
    rates = get_exchange_rates()
    if not rates:
        return {'multiplier': 1.0, 'note': 'FX data unavailable'}

    # Country → ISO currency mapping (expanded subset)
    COUNTRY_CURRENCY = {
        'China': 'CNY', 'Japan': 'JPY', 'South Korea': 'KRW',
        'India': 'INR', 'Malaysia': 'MYR', 'Indonesia': 'IDR',
        'Thailand': 'THB', 'Vietnam': 'VND', 'Philippines': 'PHP',
        'Singapore': 'SGD', 'Australia': 'AUD', 'New Zealand': 'NZD',
        'United Kingdom': 'GBP', 'Germany': 'EUR', 'France': 'EUR',
        'Italy': 'EUR', 'Spain': 'EUR', 'Netherlands': 'EUR',
        'Canada': 'CAD', 'Mexico': 'MXN', 'Brazil': 'BRL',
        'Argentina': 'ARS', 'Colombia': 'COP',
        'Turkey': 'TRY', 'Egypt': 'EGP', 'Nigeria': 'NGN',
        'South Africa': 'ZAR', 'Kenya': 'KES',
        'UAE': 'AED', 'Saudi Arabia': 'SAR', 'Israel': 'ILS',
        'Qatar': 'QAR', 'Kuwait': 'KWD', 'Pakistan': 'PKR',
        'Bangladesh': 'BDT', 'Sri Lanka': 'LKR',
    }

    multiplier = 1.0
    note_parts = []

    for country in (origin_country, dest_country):
        currency = COUNTRY_CURRENCY.get(country)
        if currency and currency in rates and currency != 'USD':
            # Rate = units of local currency per 1 USD
            # High rate vs historical avg = USD strong = more export demand
            rate = rates[currency]

            # Historical mid-point estimates (approximate long-term averages)
            HIST_RATES = {
                'CNY': 6.8, 'JPY': 115, 'KRW': 1200, 'INR': 80, 'MYR': 4.2,
                'IDR': 15000, 'THB': 33, 'VND': 23000, 'PHP': 54,
                'SGD': 1.35, 'AUD': 1.35, 'NZD': 1.50,
                'GBP': 0.78, 'EUR': 0.90,
                'CAD': 1.30, 'MXN': 18, 'BRL': 5.0,
                'TRY': 20, 'ZAR': 18, 'EGP': 30,
            }
            hist = HIST_RATES.get(currency)
            if hist:
                # Positive deviation = USD stronger than average = more demand (slightly)
                deviation = (rate - hist) / hist   # e.g. 0.10 = 10% stronger USD
                contrib = 1.0 + deviation * 0.1    # low-impact: 10% FX change → +1% shipping
                multiplier *= max(0.95, min(1.08, contrib))
                if abs(deviation) > 0.05:
                    note_parts.append(f"{currency} {'weak' if deviation > 0 else 'strong'}")

    return {
        'multiplier': round(multiplier, 4),
        'note': ', '.join(note_parts) if note_parts else 'normal FX conditions',
    }


# ─────────────────────────────────────────────────────────────────────────────
# 3. SEASONAL DEMAND  (calendar-based, uses published carrier peak schedules)
# ─────────────────────────────────────────────────────────────────────────────
# Source: FedEx/UPS annual Peak Surcharge announcements (publicly available)

def get_seasonal_multiplier(date: datetime, origin_country: str = '', dest_country: str = '') -> dict:
    """
    Returns seasonal demand multiplier and the reason for it.
    Based on published carrier peak surcharge schedules (FedEx/UPS).
    """
    month = date.month
    day   = date.day

    asia_route = any(c in _ASIA_COUNTRIES for c in (origin_country, dest_country))
    europe_route = any(c in _EUROPE_COUNTRIES for c in (origin_country, dest_country))

    # ── Christmas / Holiday peak (FedEx: up to 100% surcharge Oct-Dec) ──────
    if month == 12 and 21 <= day <= 25:
        return {'multiplier': 1.95, 'season': 'Christmas Peak', 'level': 'critical',
                'description': 'Last shipping days before Christmas — carriers add up to 95% surcharge'}
    if month == 12 and 1 <= day <= 20:
        return {'multiplier': 1.65, 'season': 'Holiday Season', 'level': 'high',
                'description': 'December holiday shipping peak — high carrier demand'}
    if month == 12 and 26 <= day <= 31:
        return {'multiplier': 1.10, 'season': 'Post-Christmas', 'level': 'moderate',
                'description': 'Slight premium for post-holiday returns'}

    # ── Black Friday / Cyber Monday (3rd week of November) ──────────────────
    if month == 11 and 20 <= day <= 30:
        return {'multiplier': 1.40, 'season': 'Black Friday / Cyber Monday', 'level': 'high',
                'description': 'E-commerce peak week — carriers heavily congested'}

    # ── Q4 general peak (FedEx/UPS both add Oct surcharge) ──────────────────
    if month == 10:
        return {'multiplier': 1.18, 'season': 'Q4 Pre-Holiday Build-Up', 'level': 'moderate',
                'description': 'October inventory build-up ahead of holiday season'}

    # ── Chinese New Year (Asia routes only) ─────────────────────────────────
    cny_month = _cny_month(date.year)
    if asia_route and month == cny_month:
        if 5 <= day <= 20:
            return {'multiplier': 1.55, 'season': 'Chinese New Year Rush', 'level': 'high',
                    'description': 'Asia factories rush exports before CNY shutdown'}
        if 21 <= day <= 28:
            return {'multiplier': 0.70, 'season': 'Chinese New Year Holiday', 'level': 'low',
                    'description': 'Most Asian factories closed — very low shipping volume'}

    # ── Post-CNY restocking surge (Asia) ────────────────────────────────────
    if asia_route and month == (cny_month % 12 + 1) and 1 <= day <= 20:
        return {'multiplier': 1.25, 'season': 'Post-CNY Restocking', 'level': 'moderate',
                'description': 'Asian factories reopen — surge in outbound shipments'}

    # ── Summer e-commerce peak (July/Aug Prime Day effect) ───────────────────
    if month == 7 and 10 <= day <= 18:
        return {'multiplier': 1.20, 'season': 'Amazon Prime Day', 'level': 'moderate',
                'description': 'Annual mega-sale creates global shipping demand spike'}
    if month in (7, 8):
        return {'multiplier': 1.12, 'season': 'Summer Peak', 'level': 'moderate',
                'description': 'Summer e-commerce and travel goods season'}

    # ── Valentine's Day ──────────────────────────────────────────────────────
    if month == 2 and 8 <= day <= 14:
        return {'multiplier': 1.12, 'season': "Valentine's Day", 'level': 'low',
                'description': 'Flower, gift, and luxury goods shipping peak'}

    # ── Mother's Day ─────────────────────────────────────────────────────────
    if month == 5 and 5 <= day <= 14:
        return {'multiplier': 1.10, 'season': "Mother's Day", 'level': 'low',
                'description': 'Gift and floral shipping increase'}

    # ── January post-holiday slump (cheapest month to ship) ─────────────────
    if month == 1 and (not asia_route or day > 28):
        return {'multiplier': 0.90, 'season': 'Post-Holiday Slump', 'level': 'cheap',
                'description': 'Lowest demand of the year — great time to ship'}

    # ── European summer lull (Aug) ────────────────────────────────────────────
    if europe_route and month == 8:
        return {'multiplier': 0.93, 'season': 'European Summer Holiday', 'level': 'cheap',
                'description': 'Reduced business activity in Europe'}

    return {'multiplier': 1.00, 'season': 'Normal', 'level': 'normal',
            'description': 'Standard shipping demand — no seasonal premium'}


_ASIA_COUNTRIES = {
    'China', 'Japan', 'South Korea', 'Taiwan', 'Hong Kong', 'Singapore',
    'Malaysia', 'Thailand', 'Vietnam', 'Indonesia', 'Philippines',
    'India', 'Bangladesh', 'Sri Lanka', 'Pakistan',
}

_EUROPE_COUNTRIES = {
    'Germany', 'France', 'United Kingdom', 'Italy', 'Spain',
    'Netherlands', 'Belgium', 'Poland', 'Sweden', 'Norway',
    'Denmark', 'Finland', 'Austria', 'Switzerland', 'Portugal',
}


def _cny_month(year: int) -> int:
    """Returns month (1 or 2) of Chinese New Year for a given year."""
    cny = {2024: 2, 2025: 1, 2026: 2, 2027: 1, 2028: 2, 2029: 1, 2030: 1}
    return cny.get(year, 2)


# ─────────────────────────────────────────────────────────────────────────────
# 4. LEAD TIME  (industry standard booking curves)
# ─────────────────────────────────────────────────────────────────────────────

def get_lead_time_multiplier(ship_date: datetime, today: datetime = None) -> dict:
    """
    How far in advance is the shipment booked?
    Airlines and carriers price last-minute bookings significantly higher.

    Industry benchmarks (based on airline cargo published yield data):
      Same/next day:   +35-45%  (emergency rate)
      2-3 days:        +18-22%  (express booking premium)
      4-7 days:        +0%      (standard window)
      8-14 days:       -5%      (advance booking discount)
      15-30 days:      -10%     (early booker discount)
    """
    if today is None:
        today = datetime.now()
    lead_days = max(0, (ship_date.date() - today.date()).days)

    if lead_days == 0:
        return {'multiplier': 1.45, 'lead_days': lead_days, 'tier': 'Same Day',
                'description': 'Emergency / same-day booking — maximum premium applies'}
    elif lead_days == 1:
        return {'multiplier': 1.38, 'lead_days': lead_days, 'tier': 'Next Day',
                'description': 'Next-day booking — significant last-minute premium'}
    elif lead_days <= 3:
        return {'multiplier': 1.20, 'lead_days': lead_days, 'tier': '2-3 Days',
                'description': 'Short notice booking — above standard rates'}
    elif lead_days <= 7:
        return {'multiplier': 1.00, 'lead_days': lead_days, 'tier': '4-7 Days',
                'description': 'Standard booking window — normal rates apply'}
    elif lead_days <= 14:
        return {'multiplier': 0.95, 'lead_days': lead_days, 'tier': '1-2 Weeks',
                'description': 'Advance booking — slight discount available'}
    else:
        return {'multiplier': 0.90, 'lead_days': lead_days, 'tier': '15+ Days',
                'description': 'Early booking — best available rate'}


# ─────────────────────────────────────────────────────────────────────────────
# 5. COMBINED — master function used by the Flask server
# ─────────────────────────────────────────────────────────────────────────────

def get_all_factors(ship_date: datetime, origin_country: str = '',
                    dest_country: str = '', today: datetime = None) -> dict:
    """
    Returns all pricing factors for a given ship date and route.
    Used by /predict-range to enrich each day's prediction.

    Returns:
    {
        "fuel":      {multiplier, raw_price_usd, source},
        "seasonal":  {multiplier, season, level, description},
        "lead_time": {multiplier, lead_days, tier, description},
        "fx":        {multiplier, note},
        "combined":  float,   # product of all four multipliers
    }
    """
    fuel     = get_fuel_multiplier()
    seasonal = get_seasonal_multiplier(ship_date, origin_country, dest_country)
    lead     = get_lead_time_multiplier(ship_date, today)
    fx       = get_fx_multiplier(origin_country, dest_country)

    combined = round(
        fuel['multiplier'] * seasonal['multiplier'] *
        lead['multiplier'] * fx['multiplier'], 4
    )

    return {
        'fuel':      fuel,
        'seasonal':  seasonal,
        'lead_time': lead,
        'fx':        fx,
        'combined':  combined,
    }


def get_current_market_snapshot(origin_country: str = '', dest_country: str = '') -> dict:
    """
    Returns current market conditions snapshot (for /market-conditions endpoint).
    """
    today = datetime.now()
    fuel     = get_fuel_multiplier()
    seasonal = get_seasonal_multiplier(today, origin_country, dest_country)
    fx       = get_fx_multiplier(origin_country, dest_country)

    # Derived market sentiment
    combined_now = fuel['multiplier'] * seasonal['multiplier'] * fx['multiplier']
    if combined_now < 0.93:
        sentiment = 'Great time to ship — prices are below average'
    elif combined_now < 1.05:
        sentiment = 'Good conditions — prices near average'
    elif combined_now < 1.20:
        sentiment = 'Moderate demand — prices slightly elevated'
    elif combined_now < 1.40:
        sentiment = 'High demand — prices well above average'
    else:
        sentiment = 'Peak period — expect maximum surcharges'

    return {
        'as_of': today.strftime('%Y-%m-%d %H:%M UTC'),
        'fuel_surcharge': {
            'multiplier':       fuel['multiplier'],
            'price_usd':        fuel['raw_price_usd'],
            'price_type':       fuel.get('price_type', 'fuel'),
            'source':           fuel['source'],
            'impact':           _pct_label(fuel['multiplier']),
        },
        'seasonal_demand': {
            'multiplier': seasonal['multiplier'],
            'season': seasonal['season'],
            'level': seasonal['level'],
            'description': seasonal['description'],
            'impact': _pct_label(seasonal['multiplier']),
        },
        'fx_conditions': {
            'multiplier': fx['multiplier'],
            'note': fx['note'],
            'impact': _pct_label(fx['multiplier']),
        },
        'market_sentiment': sentiment,
        'overall_multiplier': round(combined_now, 4),
        'overall_impact': _pct_label(combined_now),
    }


def _pct_label(mult: float) -> str:
    pct = round((mult - 1.0) * 100, 1)
    if pct > 0:
        return f'+{pct}%'
    elif pct < 0:
        return f'{pct}%'
    return '0% (neutral)'
