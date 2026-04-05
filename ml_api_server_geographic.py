"""
Flask API Server with GEOGRAPHIC MODEL
Works for ANY country in the world! (No country encoding limits)
"""

import sys
sys.stdout.reconfigure(encoding='utf-8', errors='replace')

from flask import Flask, request, jsonify
from flask_cors import CORS
import joblib
import numpy as np
import os
import random
from datetime import datetime, timedelta
from calculate_distances import (
    get_geographic_features, get_distance,
    get_country_cities, get_city_coords, get_distance_by_city,
    COUNTRY_CITIES
)
from pricing_factors import (
    get_all_factors, get_current_market_snapshot,
    get_fuel_multiplier, get_seasonal_multiplier, get_lead_time_multiplier
)

app = Flask(__name__)
CORS(app)

# Load model
MODEL_PATH = 'ml_model/shipping_cost_model_geographic.pkl'
model_data = None

def load_model():
    """Load the ML model"""
    global model_data
    try:
        print(f"[INFO] Attempting to load model from: {MODEL_PATH}")
        print(f"[INFO] Current directory: {os.getcwd()}")
        print(f"[INFO] Model file exists: {os.path.exists(MODEL_PATH)}")
        
        if os.path.exists(MODEL_PATH):
            model_data = joblib.load(MODEL_PATH)
            print(f"[OK] Model loaded: {MODEL_PATH}")
            print(f"[OK] Features: {len(model_data['feature_columns'])}")
            return True
        else:
            # Try to list what's available
            if os.path.exists('ml_model'):
                print(f"[ERROR] ml_model directory exists, files: {os.listdir('ml_model')}")
            else:
                print(f"[ERROR] ml_model directory not found")
                print(f"[ERROR] Current directory files: {os.listdir('.')}")
            return False
    except Exception as e:
        print(f"[ERROR] Failed to load model: {e}")
        import traceback
        traceback.print_exc()
        return False

# Load model on startup (called at module import time)
print("[STARTUP] Loading ML model...")
load_model()

@app.route('/health', methods=['GET'])
def health():
    """Health check endpoint"""
    return jsonify({
        'status': 'healthy',
        'model_loaded': model_data is not None,
        'model_type': 'geographic',
        'supports_any_country': True
    })

@app.route('/predict', methods=['POST'])
def predict():
    """
    Predict shipping cost for ANY country pair
    
    Request JSON:
    {
        "origin_country": "Qatar",
        "destination_country": "Morocco",
        "weight_kg": 2.0,
        "length_cm": 30,
        "width_cm": 25,
        "height_cm": 20,
        "service_type": "Express",  // Express, Standard, or Economy
        "is_fragile": false,
        "is_insured": false
    }
    """
    try:
        if model_data is None:
            return jsonify({'error': 'Model not loaded'}), 500
        
        data = request.get_json()
        
        # Validate required fields
        required = ['origin_country', 'destination_country', 'weight_kg', 
                   'length_cm', 'width_cm', 'height_cm']
        for field in required:
            if field not in data:
                return jsonify({'error': f'Missing field: {field}'}), 400
        
        # Extract model components
        model = model_data['model']
        feature_columns = model_data['feature_columns']
        
        # Get input data
        origin = data['origin_country']
        dest = data['destination_country']
        weight = float(data['weight_kg'])
        length = float(data['length_cm'])
        width = float(data['width_cm'])
        height = float(data['height_cm'])
        
        # Get geographic features (works for ANY country!)
        origin_lat, origin_lon, origin_cont = get_geographic_features(origin)
        dest_lat, dest_lon, dest_cont = get_geographic_features(dest)
        same_cont = 1 if origin_cont == dest_cont else 0
        distance = get_distance(origin, dest)
        
        # Calculate derived features
        volume = length * width * height
        dim_weight = volume / 5000
        billable_weight = max(weight, dim_weight)
        
        # Service type encoding
        service_type = data.get('service_type', 'Standard')
        service_mapping = {'Express': 2, 'Standard': 1, 'Economy': 0}
        service_encoded = service_mapping.get(service_type, 1)
        
        # Boolean features
        is_fragile = 1 if data.get('is_fragile', False) else 0
        is_insured = 1 if data.get('is_insured', False) else 0
        
        # Create feature vector (18 features)
        features = np.array([[
            # Geographic features (8)
            origin_lat, origin_lon, origin_cont,
            dest_lat, dest_lon, dest_cont,
            same_cont, distance,
            
            # Package features (7)
            weight, length, width, height,
            volume, dim_weight, billable_weight,
            
            # Service features (3)
            service_encoded, is_fragile, is_insured
        ]])
        
        # Predict
        predicted_cost = model.predict(features)[0]
        
        # Calculate confidence interval
        tree_predictions = [tree.predict(features)[0] for tree in model.estimators_]
        confidence_min = np.percentile(tree_predictions, 10)  # 10th percentile
        confidence_max = np.percentile(tree_predictions, 90)  # 90th percentile
        
        # Response
        response = {
            'predicted_cost': round(float(predicted_cost), 2),
            'currency': 'USD',
            'confidence_range': {
                'min': round(float(confidence_min), 2),
                'max': round(float(confidence_max), 2)
            },
            'distance_km': round(float(distance), 0),
            'billable_weight_kg': round(float(billable_weight), 2),
            'dimensional_weight_kg': round(float(dim_weight), 2),
            'volume_cm3': round(float(volume), 0),
            'route': f"{origin} → {dest}",
            'geographic_info': {
                'origin_continent': int(origin_cont),
                'dest_continent': int(dest_cont),
                'same_continent': bool(same_cont)
            }
        }
        
        return jsonify(response)
    
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/model-info', methods=['GET'])
def model_info():
    """Get model information"""
    if model_data is None:
        return jsonify({'error': 'Model not loaded'}), 500
    
    return jsonify({
        'features': model_data['feature_columns'],
        'model_type': 'RandomForestRegressor_Geographic',
        'supports_any_country': True,
        'note': 'Uses geographic features - works for ANY country!'
    })

@app.route('/countries', methods=['GET'])
def get_countries():
    """Return all supported countries sorted alphabetically"""
    countries = sorted(COUNTRY_CITIES.keys())
    return jsonify({'countries': countries, 'total': len(countries)})

@app.route('/cities', methods=['GET'])
def get_cities():
    """Return cities for a given country
    Query param: country=Malaysia
    """
    country = request.args.get('country', '')
    if not country:
        return jsonify({'error': 'Missing country parameter'}), 400
    
    cities = get_country_cities(country)
    if not cities:
        return jsonify({'error': f'Country not found: {country}', 'cities': []}), 404
    
    return jsonify({'country': country, 'cities': cities, 'total': len(cities)})

@app.route('/market-conditions', methods=['GET'])
def market_conditions():
    """
    Returns current real-time market pricing factors.
    Sources: EIA fuel API (live), seasonal calendar, FX rates.
    Optional query params: origin_country=Malaysia&destination_country=USA
    """
    origin  = request.args.get('origin_country', '')
    dest    = request.args.get('destination_country', '')
    snapshot = get_current_market_snapshot(origin, dest)
    return jsonify(snapshot)


@app.route('/predict-range', methods=['POST'])
def predict_range():
    """
    Predict shipping costs for a date range showing price trends.
    Returns prices per day for Economy, Standard, Express service types.

    Request JSON:
    {
        "origin_country": "Malaysia",
        "origin_city": "Kuala Lumpur",
        "destination_country": "USA",
        "destination_city": "New York",
        "weight_kg": 2.0,
        "length_cm": 30,
        "width_cm": 25,
        "height_cm": 20,
        "start_date": "2026-03-09",
        "end_date": "2026-03-19",
        "is_fragile": false,
        "is_insured": false
    }
    """
    try:
        if model_data is None:
            return jsonify({'error': 'Model not loaded'}), 500

        data = request.get_json()
        required = ['origin_country', 'destination_country',
                    'weight_kg', 'length_cm', 'width_cm', 'height_cm',
                    'start_date', 'end_date']
        for field in required:
            if field not in data:
                return jsonify({'error': f'Missing field: {field}'}), 400

        origin = data['origin_country']
        dest = data['destination_country']
        origin_city = data.get('origin_city', '')
        dest_city = data.get('destination_city', '')
        weight = float(data['weight_kg'])
        length = float(data['length_cm'])
        width = float(data['width_cm'])
        height = float(data['height_cm'])
        is_fragile = 1 if data.get('is_fragile', False) else 0
        is_insured = 1 if data.get('is_insured', False) else 0

        # Domestic shipping check
        is_domestic = (origin == dest)

        # Get coordinates - use city-level if available
        if origin_city and dest_city and not is_domestic:
            lat1, lon1 = get_city_coords(origin, origin_city)
            lat2, lon2 = get_city_coords(dest, dest_city)
            from calculate_distances import haversine_distance
            distance = haversine_distance(lat1, lon1, lat2, lon2)
        elif is_domestic and origin_city and dest_city:
            # Domestic: calculate city-to-city distance
            lat1, lon1 = get_city_coords(origin, origin_city)
            lat2, lon2 = get_city_coords(dest, dest_city)
            from calculate_distances import haversine_distance
            distance = haversine_distance(lat1, lon1, lat2, lon2)
        else:
            distance = get_distance(origin, dest)

        origin_lat, origin_lon, origin_cont = get_geographic_features(origin)
        dest_lat, dest_lon, dest_cont = get_geographic_features(dest)
        same_cont = 1 if origin_cont == dest_cont else 0

        # Package calculations
        volume = length * width * height
        dim_weight = volume / 5000
        billable_weight = max(weight, dim_weight)

        model = model_data['model']
        service_mapping = {'Express': 2, 'Standard': 1, 'Economy': 0}

        # Get base price for each service type
        base_prices = {}
        for service_name, service_enc in service_mapping.items():
            features = np.array([[
                origin_lat, origin_lon, origin_cont,
                dest_lat, dest_lon, dest_cont,
                same_cont, distance,
                weight, length, width, height,
                volume, dim_weight, billable_weight,
                service_enc, is_fragile, is_insured
            ]])
            price = float(model.predict(features)[0])
            base_prices[service_name] = max(1.0, price)

        # ── Day-of-week base multipliers ──────────────────────────────────
        # Tue/Wed cheapest (lowest carrier demand), Sat most expensive
        DOW_MULT = {
            0: 0.97,  # Monday
            1: 0.95,  # Tuesday  ← cheapest
            2: 0.95,  # Wednesday ← cheapest
            3: 1.00,  # Thursday  ← baseline
            4: 1.06,  # Friday
            5: 1.08,  # Saturday  ← most expensive
            6: 1.05,  # Sunday
        }

        start_date = datetime.strptime(data['start_date'], '%Y-%m-%d')
        end_date   = datetime.strptime(data['end_date'],   '%Y-%m-%d')
        today      = datetime.now()

        # Fetch live/cached market factors ONCE per request (same fuel/FX for all days)
        # Only lead_time changes per day
        fuel_info = get_fuel_multiplier()

        daily_predictions = []
        current = start_date
        seed_offset = (ord(origin[0]) + ord(dest[0])) % 10

        while current <= end_date:
            weekday  = current.weekday()
            dow_mult = DOW_MULT[weekday]

            # Real-time factors (season + lead-time vary per day, fuel is shared)
            seasonal_info  = get_seasonal_multiplier(current, origin, dest)
            lead_info      = get_lead_time_multiplier(current, today)

            # Small consistent route-noise (± 2%)
            random.seed(current.toordinal() + seed_offset)
            noise = 1.0 + random.uniform(-0.02, 0.02)

            final_mult = dow_mult * fuel_info['multiplier'] * seasonal_info['multiplier'] * lead_info['multiplier'] * noise

            day_prices = {}
            for service_name, base_price in base_prices.items():
                day_prices[service_name] = round(base_price * final_mult, 2)

            # Price level relative to the un-adjusted Economy base price
            ratio = day_prices['Economy'] / base_prices['Economy'] if base_prices['Economy'] > 0 else 1.0
            if ratio <= 0.96:
                price_level = 'cheapest'
            elif ratio <= 1.05:
                price_level = 'average'
            elif ratio <= 1.20:
                price_level = 'expensive'
            else:
                price_level = 'very_expensive'

            daily_predictions.append({
                'date':       current.strftime('%Y-%m-%d'),
                'day_name':   current.strftime('%a'),
                'day_number': current.day,
                'weekday':    weekday,
                'prices':     day_prices,
                'price_level': price_level,
                'factors': {
                    'fuel': {
                        'multiplier':  round(fuel_info['multiplier'], 4),
                        'price_usd':   fuel_info['raw_price_usd'],
                        'price_type':  fuel_info.get('price_type', 'fuel'),
                        'source':      fuel_info['source'],
                    },
                    'seasonal': {
                        'multiplier':  round(seasonal_info['multiplier'], 4),
                        'season':      seasonal_info['season'],
                        'level':       seasonal_info['level'],
                        'description': seasonal_info['description'],
                    },
                    'lead_time': {
                        'multiplier':  round(lead_info['multiplier'], 4),
                        'lead_days':   lead_info['lead_days'],
                        'tier':        lead_info['tier'],
                        'description': lead_info['description'],
                    },
                    'day_of_week': round(dow_mult, 4),
                    'combined':    round(final_mult, 4),
                },
            })
            current += timedelta(days=1)

        # Find cheapest day (by Economy price)
        cheapest_day = min(daily_predictions, key=lambda d: d['prices']['Economy'])

        return jsonify({
            'origin': f"{origin_city + ', ' if origin_city else ''}{origin}",
            'destination': f"{dest_city + ', ' if dest_city else ''}{dest}",
            'distance_km': round(distance, 0),
            'is_domestic': is_domestic,
            'billable_weight_kg': round(billable_weight, 2),
            'base_prices': base_prices,
            'daily_predictions': daily_predictions,
            'cheapest_day': cheapest_day,
            'total_days': len(daily_predictions),
        })

    except Exception as e:
        return jsonify({'error': str(e)}), 500

if __name__ == '__main__':
    print("=" * 60)
    print("Starting Shipping Cost Prediction API (GEOGRAPHIC MODEL)")
    print("=" * 60)
    
    if load_model():
        print("\n[READY] API server started - predicting for ANY country in the world!")
        
        # Get port from environment variable (for cloud deployment) or use 5000
        port = int(os.environ.get('PORT', 5000))
        
        print(f"\nStarting server on http://0.0.0.0:{port} (accessible from phone)")
        print("Endpoints:")
        print("  GET  /health                        - Health check")
        print("  GET  /countries                     - List all countries")
        print("  GET  /cities?country=X              - List cities for country")
        print("  GET  /market-conditions             - Live fuel / seasonal / FX factors")
        print("  POST /predict                       - Single prediction")
        print("  POST /predict-range                 - Date range with real-time factors")
        print("  GET  /model-info                    - Model details")
        app.run(debug=False, host='0.0.0.0', port=port)  # debug=False for production
    else:
        print("\n[ERROR] Model file not found!")
        print(f"Expected: {MODEL_PATH}")
        print("\nRun: python train_geographic.py")
