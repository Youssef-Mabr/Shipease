"""
Fast Distance Calculator with Pre-calculated Major City Coordinates
No API calls needed - instant distance calculations
"""

import pandas as pd
import numpy as np
from math import radians, cos, sin, asin, sqrt

# Major shipping hub coordinates (lat, lon)
CITY_COORDS = {
    # Asia Pacific
    'Malaysia': (3.1390, 101.6869),  # Kuala Lumpur
    'Singapore': (1.3521, 103.8198),  # Singapore
    'China': (31.2304, 121.4737),  # Shanghai (main port)
    'Japan': (35.6762, 139.6503),  # Tokyo
    'Thailand': (13.7563, 100.5018),  # Bangkok
    'Indonesia': (6.2088, 106.8456),  # Jakarta
    'Philippines': (14.5995, 120.9842),  # Manila
    'India': (19.0760, 72.8777),  # Mumbai
    'Vietnam': (10.8231, 106.6297),  # Ho Chi Minh
    'South Korea': (37.5665, 126.9780),  # Seoul
    'Hong Kong': (22.3193, 114.1694),  # Hong Kong
    
    # Middle East
    'UAE': (25.2048, 55.2708),  # Dubai
    'Saudi Arabia': (24.7136, 46.6753),  # Riyadh
    'Qatar': (25.2854, 51.5310),  # Doha
    'Turkey': (41.0082, 28.9784),  # Istanbul
    
    # Europe
    'UK': (51.5074, -0.1278),  # London
    'Germany': (50.1109, 8.6821),  # Frankfurt (main hub)
    'France': (48.8566, 2.3522),  # Paris
    'Italy': (41.9028, 12.4964),  # Rome
    'Spain': (40.4168, -3.7038),  # Madrid
    'Netherlands': (52.3676, 4.9041),  # Amsterdam
    'Belgium': (50.8503, 4.3517),  # Brussels
    'Switzerland': (47.3769, 8.5417),  # Zurich
    'Austria': (48.2082, 16.3738),  # Vienna
    'Poland': (52.2297, 21.0122),  # Warsaw
    'Russia': (55.7558, 37.6173),  # Moscow
    
    # Africa
    'Morocco': (33.5731, -7.5898),  # Casablanca (main port)
    'Egypt': (30.0444, 31.2357),  # Cairo
    'South Africa': (33.9249, 18.4241),  # Cape Town
    'Nigeria': (6.5244, 3.3792),  # Lagos
    'Kenya': (1.2921, 36.8219),  # Nairobi
    
    # Americas
    'USA': (40.7128, -74.0060),  # New York (main port)
    'Canada': (43.6532, -79.3832),  # Toronto
    'Mexico': (19.4326, -99.1332),  # Mexico City
    'Brazil': (23.5505, -46.6333),  # São Paulo
    'Argentina': (34.6037, -58.3816),  # Buenos Aires
    'Chile': (33.4489, -70.6693),  # Santiago
    
    # Oceania
    'Australia': (33.8688, 151.2093),  # Sydney
    'New Zealand': (36.8485, 174.7633),  # Auckland
}

# City-level coordinates per country (for domestic + precise routing)
COUNTRY_CITIES = {
    'Malaysia': {
        'Kuala Lumpur': (3.1390, 101.6869),
        'Penang': (5.4141, 100.3288),
        'Johor Bahru': (1.4927, 103.7414),
        'Ipoh': (4.5975, 101.0901),
        'Kota Kinabalu': (5.9804, 116.0735),
        'Kuching': (1.5497, 110.3592),
        'Shah Alam': (3.0738, 101.5183),
        'Petaling Jaya': (3.1073, 101.6067),
    },
    'USA': {
        'New York': (40.7128, -74.0060),
        'Los Angeles': (34.0522, -118.2437),
        'Chicago': (41.8781, -87.6298),
        'Houston': (29.7604, -95.3698),
        'Miami': (25.7617, -80.1918),
        'San Francisco': (37.7749, -122.4194),
        'Dallas': (32.7767, -96.7970),
        'Seattle': (47.6062, -122.3321),
        'Boston': (42.3601, -71.0589),
        'Atlanta': (33.7490, -84.3880),
    },
    'UK': {
        'London': (51.5074, -0.1278),
        'Manchester': (53.4808, -2.2426),
        'Birmingham': (52.4862, -1.8904),
        'Glasgow': (55.8642, -4.2518),
        'Edinburgh': (55.9533, -3.1883),
        'Bristol': (51.4545, -2.5879),
        'Leeds': (53.8008, -1.5491),
        'Liverpool': (53.4084, -2.9916),
    },
    'China': {
        'Shanghai': (31.2304, 121.4737),
        'Beijing': (39.9042, 116.4074),
        'Guangzhou': (23.1291, 113.2644),
        'Shenzhen': (22.5431, 114.0579),
        'Chengdu': (30.5728, 104.0668),
        'Hangzhou': (30.2741, 120.1551),
        'Wuhan': (30.5928, 114.3055),
        'Chongqing': (29.4316, 106.9123),
    },
    'Germany': {
        'Frankfurt': (50.1109, 8.6821),
        'Berlin': (52.5200, 13.4050),
        'Munich': (48.1351, 11.5820),
        'Hamburg': (53.5753, 10.0153),
        'Cologne': (50.9333, 6.9500),
        'Düsseldorf': (51.2217, 6.7762),
        'Stuttgart': (48.7758, 9.1829),
        'Leipzig': (51.3397, 12.3731),
    },
    'France': {
        'Paris': (48.8566, 2.3522),
        'Lyon': (45.7640, 4.8357),
        'Marseille': (43.2965, 5.3698),
        'Toulouse': (43.6047, 1.4442),
        'Bordeaux': (44.8378, -0.5792),
        'Nice': (43.7102, 7.2620),
        'Nantes': (47.2184, -1.5536),
        'Strasbourg': (48.5734, 7.7521),
    },
    'UAE': {
        'Dubai': (25.2048, 55.2708),
        'Abu Dhabi': (24.4539, 54.3773),
        'Sharjah': (25.3463, 55.4209),
        'Ajman': (25.4052, 55.5136),
        'Ras Al Khaimah': (25.7895, 55.9432),
    },
    'Australia': {
        'Sydney': (33.8688, 151.2093),
        'Melbourne': (37.8136, 144.9631),
        'Brisbane': (27.4698, 153.0251),
        'Perth': (31.9505, 115.8605),
        'Adelaide': (34.9285, 138.6007),
        'Canberra': (35.2809, 149.1300),
        'Gold Coast': (28.0167, 153.4000),
        'Darwin': (12.4634, 130.8456),
    },
    'Japan': {
        'Tokyo': (35.6762, 139.6503),
        'Osaka': (34.6937, 135.5023),
        'Nagoya': (35.1815, 136.9066),
        'Sapporo': (43.0642, 141.3469),
        'Fukuoka': (33.5904, 130.4017),
        'Kyoto': (35.0116, 135.7681),
        'Kobe': (34.6901, 135.1956),
    },
    'Singapore': {
        'Singapore': (1.3521, 103.8198),
        'Jurong': (1.3329, 103.7436),
        'Woodlands': (1.4382, 103.7890),
        'Tampines': (1.3521, 103.9449),
    },
    'India': {
        'Mumbai': (19.0760, 72.8777),
        'Delhi': (28.6139, 77.2090),
        'Bangalore': (12.9716, 77.5946),
        'Chennai': (13.0827, 80.2707),
        'Kolkata': (22.5726, 88.3639),
        'Hyderabad': (17.3850, 78.4867),
        'Pune': (18.5204, 73.8567),
        'Ahmedabad': (23.0225, 72.5714),
    },
    'Canada': {
        'Toronto': (43.6532, -79.3832),
        'Vancouver': (49.2827, -123.1207),
        'Montreal': (45.5017, -73.5673),
        'Calgary': (51.0447, -114.0719),
        'Ottawa': (45.4215, -75.6972),
        'Edmonton': (53.5461, -113.4938),
        'Quebec City': (46.8139, -71.2080),
        'Winnipeg': (49.8951, -97.1384),
    },
    'Italy': {
        'Rome': (41.9028, 12.4964),
        'Milan': (45.4654, 9.1859),
        'Naples': (40.8518, 14.2681),
        'Turin': (45.0703, 7.6869),
        'Palermo': (38.1157, 13.3615),
        'Genoa': (44.4056, 8.9463),
        'Bologna': (44.4949, 11.3426),
        'Florence': (43.7696, 11.2558),
    },
    'Morocco': {
        'Casablanca': (33.5731, -7.5898),
        'Rabat': (34.0209, -6.8416),
        'Marrakech': (31.6295, -7.9811),
        'Fes': (34.0181, -5.0078),
        'Tangier': (35.7595, -5.8340),
        'Agadir': (30.4278, -9.5981),
    },
    'Spain': {
        'Madrid': (40.4168, -3.7038),
        'Barcelona': (41.3851, 2.1734),
        'Valencia': (39.4699, -0.3763),
        'Seville': (37.3891, -5.9845),
        'Bilbao': (43.2630, -2.9350),
        'Malaga': (36.7213, -4.4213),
    },
    'Netherlands': {
        'Amsterdam': (52.3676, 4.9041),
        'Rotterdam': (51.9244, 4.4777),
        'The Hague': (52.0705, 4.3007),
        'Utrecht': (52.0907, 5.1214),
    },
    'Turkey': {
        'Istanbul': (41.0082, 28.9784),
        'Ankara': (39.9334, 32.8597),
        'Izmir': (38.4189, 27.1287),
        'Bursa': (40.1885, 29.0610),
        'Antalya': (36.8969, 30.7133),
    },
    'South Korea': {
        'Seoul': (37.5665, 126.9780),
        'Busan': (35.1796, 129.0756),
        'Incheon': (37.4563, 126.7052),
        'Daegu': (35.8714, 128.6014),
        'Daejeon': (36.3504, 127.3845),
    },
    'Brazil': {
        'São Paulo': (23.5505, -46.6333),
        'Rio de Janeiro': (22.9068, -43.1729),
        'Brasília': (15.8267, -47.9218),
        'Salvador': (12.9714, -38.5014),
        'Fortaleza': (3.7172, -38.5433),
        'Manaus': (3.1190, -60.0217),
    },
    'Mexico': {
        'Mexico City': (19.4326, -99.1332),
        'Guadalajara': (20.6597, -103.3496),
        'Monterrey': (25.6866, -100.3161),
        'Puebla': (19.0414, -98.2063),
        'Cancún': (21.1619, -86.8515),
    },
    'Saudi Arabia': {
        'Riyadh': (24.7136, 46.6753),
        'Jeddah': (21.5433, 39.1728),
        'Mecca': (21.3891, 39.8579),
        'Medina': (24.5247, 39.5692),
        'Dammam': (26.4207, 50.0888),
    },
    'Qatar': {
        'Doha': (25.2854, 51.5310),
        'Al Wakrah': (25.1720, 51.6031),
        'Al Khor': (25.6836, 51.4975),
    },
    'Egypt': {
        'Cairo': (30.0444, 31.2357),
        'Alexandria': (31.2001, 29.9187),
        'Giza': (30.0131, 31.2089),
        'Luxor': (25.6872, 32.6396),
        'Aswan': (24.0889, 32.8998),
    },
    'South Africa': {
        'Cape Town': (33.9249, 18.4241),
        'Johannesburg': (26.2041, 28.0473),
        'Durban': (29.8587, 31.0218),
        'Pretoria': (25.7479, 28.2293),
        'Port Elizabeth': (33.9608, 25.6022),
    },
    'Indonesia': {
        'Jakarta': (6.2088, 106.8456),
        'Surabaya': (7.2575, 112.7521),
        'Bandung': (6.9175, 107.6191),
        'Medan': (3.5952, 98.6722),
        'Bali': (8.3405, 115.0920),
    },
    'Thailand': {
        'Bangkok': (13.7563, 100.5018),
        'Chiang Mai': (18.7883, 98.9853),
        'Pattaya': (12.9236, 100.8825),
        'Phuket': (7.8804, 98.3923),
        'Khon Kaen': (16.4419, 102.8360),
    },
    'Philippines': {
        'Manila': (14.5995, 120.9842),
        'Cebu': (10.3157, 123.8854),
        'Davao': (7.0707, 125.6087),
        'Quezon City': (14.6760, 121.0437),
    },
    'Vietnam': {
        'Ho Chi Minh City': (10.8231, 106.6297),
        'Hanoi': (21.0285, 105.8542),
        'Da Nang': (16.0544, 108.2022),
        'Hai Phong': (20.8449, 106.6881),
    },
    'Pakistan': {
        'Karachi': (24.8607, 67.0011),
        'Lahore': (31.5804, 74.3587),
        'Islamabad': (33.6844, 73.0479),
        'Rawalpindi': (33.5651, 73.0169),
    },
    'Bangladesh': {
        'Dhaka': (23.8103, 90.4125),
        'Chittagong': (22.3569, 91.7832),
        'Sylhet': (24.8949, 91.8687),
    },
    'Nigeria': {
        'Lagos': (6.5244, 3.3792),
        'Abuja': (9.0765, 7.3986),
        'Kano': (12.0022, 8.5920),
        'Ibadan': (7.3775, 3.9470),
    },
    'Kenya': {
        'Nairobi': (1.2921, 36.8219),
        'Mombasa': (4.0435, 39.6682),
        'Kisumu': (0.0917, 34.7680),
    },
    'Argentina': {
        'Buenos Aires': (34.6037, -58.3816),
        'Córdoba': (31.4201, -64.1888),
        'Rosario': (32.9442, -60.6505),
        'Mendoza': (32.8908, -68.8272),
    },
    'Chile': {
        'Santiago': (33.4489, -70.6693),
        'Valparaíso': (33.0472, -71.6127),
        'Concepción': (36.8270, -73.0503),
    },
    'Hong Kong': {
        'Hong Kong': (22.3193, 114.1694),
        'Kowloon': (22.3193, 114.1694),
    },
    'Russia': {
        'Moscow': (55.7558, 37.6173),
        'Saint Petersburg': (59.9343, 30.3351),
        'Novosibirsk': (54.9884, 82.9057),
        'Yekaterinburg': (56.8389, 60.6057),
    },
    'Belgium': {
        'Brussels': (50.8503, 4.3517),
        'Antwerp': (51.2194, 4.4025),
        'Ghent': (51.0543, 3.7174),
        'Bruges': (51.2093, 3.2247),
    },
    'Poland': {
        'Warsaw': (52.2297, 21.0122),
        'Kraków': (50.0647, 19.9450),
        'Wrocław': (51.1079, 17.0385),
        'Gdańsk': (54.3520, 18.6466),
    },
    'Switzerland': {
        'Zurich': (47.3769, 8.5417),
        'Geneva': (46.2044, 6.1432),
        'Basel': (47.5596, 7.5886),
        'Bern': (46.9480, 7.4474),
    },
    'Austria': {
        'Vienna': (48.2082, 16.3738),
        'Graz': (47.0707, 15.4395),
        'Salzburg': (47.8095, 13.0550),
        'Innsbruck': (47.2692, 11.4041),
    },
    'New Zealand': {
        'Auckland': (36.8485, 174.7633),
        'Wellington': (41.2866, 174.7756),
        'Christchurch': (43.5321, 172.6362),
    },
}

def get_country_cities(country: str) -> list:
    """Get list of cities for a given country"""
    cities = COUNTRY_CITIES.get(country, {})
    return sorted(cities.keys())

def get_city_coords(country: str, city: str):
    """Get coordinates for a specific city"""
    country_data = COUNTRY_CITIES.get(country, {})
    if city in country_data:
        return country_data[city]
    # Fall back to country-level coordinates
    if country in CITY_COORDS:
        return CITY_COORDS[country]
    return (0.0, 0.0)

def get_distance_by_city(origin_country: str, origin_city: str,
                          dest_country: str, dest_city: str) -> float:
    """Calculate distance using city-level coordinates for precision"""
    lat1, lon1 = get_city_coords(origin_country, origin_city)
    lat2, lon2 = get_city_coords(dest_country, dest_city)
    return haversine_distance(lat1, lon1, lat2, lon2)

# Continent mapping for dynamic predictions
COUNTRY_CONTINENT = {
    # Asia (1)
    'Malaysia': 1, 'Singapore': 1, 'China': 1, 'Japan': 1, 'Thailand': 1,
    'Indonesia': 1, 'Philippines': 1, 'India': 1, 'Vietnam': 1, 'South Korea': 1,
    'Hong Kong': 1, 'Cambodia': 1, 'Laos': 1, 'Myanmar': 1, 'Bangladesh': 1,
    'Pakistan': 1, 'Sri Lanka': 1, 'Nepal': 1, 'Taiwan': 1, 'Macau': 1,
    
    # Europe (2)
    'UK': 2, 'Germany': 2, 'France': 2, 'Italy': 2, 'Spain': 2,
    'Netherlands': 2, 'Belgium': 2, 'Switzerland': 2, 'Austria': 2, 'Poland': 2,
    'Russia': 2, 'Portugal': 2, 'Greece': 2, 'Sweden': 2, 'Norway': 2,
    'Denmark': 2, 'Finland': 2, 'Ireland': 2, 'Czech Republic': 2, 'Hungary': 2,
    
    # Africa (3)
    'Morocco': 3, 'Egypt': 3, 'South Africa': 3, 'Nigeria': 3, 'Kenya': 3,
    'Algeria': 3, 'Tunisia': 3, 'Ghana': 3, 'Ethiopia': 3, 'Tanzania': 3,
    'Uganda': 3, 'Zimbabwe': 3, 'Senegal': 3, 'Cameroon': 3, 'Libya': 3,
    
    # Middle East (4)
    'UAE': 4, 'Saudi Arabia': 4, 'Qatar': 4, 'Turkey': 4, 'Israel': 4,
    'Kuwait': 4, 'Oman': 4, 'Bahrain': 4, 'Jordan': 4, 'Lebanon': 4,
    'Iraq': 4, 'Iran': 4, 'Yemen': 4, 'Syria': 4,
    
    # North America (5)
    'USA': 5, 'Canada': 5, 'Mexico': 5, 'Costa Rica': 5, 'Panama': 5,
    'Jamaica': 5, 'Cuba': 5, 'Dominican Republic': 5, 'Guatemala': 5,
    
    # South America (6)
    'Brazil': 6, 'Argentina': 6, 'Chile': 6, 'Colombia': 6, 'Peru': 6,
    'Venezuela': 6, 'Ecuador': 6, 'Bolivia': 6, 'Paraguay': 6, 'Uruguay': 6,
    
    # Oceania (7)
    'Australia': 7, 'New Zealand': 7, 'Fiji': 7, 'Papua New Guinea': 7,
}

def get_continent(country):
    """Get continent code for a country (1-7)"""
    return COUNTRY_CONTINENT.get(country, 1)  # Default to Asia if unknown

def get_geographic_features(country):
    """
    Get latitude, longitude, and continent for any country
    Returns: (lat, lon, continent_code)
    """
    if country in CITY_COORDS:
        lat, lon = CITY_COORDS[country]
        continent = get_continent(country)
        return lat, lon, continent
    else:
        # Fallback: Unknown country, use world center
        return 0.0, 0.0, 1

def haversine_distance(lat1, lon1, lat2, lon2):
    """
    Calculate distance between two points on Earth using Haversine formula
    Returns distance in kilometers
    """
    # Convert to radians
    lat1, lon1, lat2, lon2 = map(radians, [lat1, lon1, lat2, lon2])
    
    # Haversine formula
    dlat = lat2 - lat1
    dlon = lon2 - lon1
    a = sin(dlat/2)**2 + cos(lat1) * cos(lat2) * sin(dlon/2)**2
    c = 2 * asin(sqrt(a))
    
    # Earth radius in kilometers
    km = 6371 * c
    
    return round(km, 2)

def get_distance(origin_country, dest_country):
    """Get distance between two countries (using major city hubs)"""
    
    origin_coords = CITY_COORDS.get(origin_country)
    dest_coords = CITY_COORDS.get(dest_country)
    
    if not origin_coords or not dest_coords:
        # Estimate based on continent
        return 5000  # Default ~5000km
    
    return haversine_distance(
        origin_coords[0], origin_coords[1],
        dest_coords[0], dest_coords[1]
    )

def add_distances_to_dataset(csv_file, output_file=None):
    """Add distance column to dataset"""
    
    print(f"\n{'='*70}")
    print(f"Adding Real Distances to Dataset")
    print(f"{'='*70}\n")
    
    # Load dataset
    df = pd.read_csv(csv_file)
    print(f"✓ Loaded {len(df)} records from {csv_file}")
    
    # Check if distance already exists
    if 'distance_km' in df.columns:
        print("⚠ Distance column already exists, recalculating...")
        df = df.drop('distance_km', axis=1)
    
    # Calculate distances
    print(f"⚙ Calculating distances for {len(df)} records...")
    
    df['distance_km'] = df.apply(
        lambda row: get_distance(row['origin_country'], row['destination_country']),
        axis=1
    )
    
    # Save updated dataset
    if output_file is None:
        output_file = csv_file
    
    df.to_csv(output_file, index=False)
    
    print(f"\n{'='*70}")
    print(f"✅ SUCCESS! Added distances to {len(df)} records")
    print(f"{'='*70}\n")
    
    print("📊 Distance Statistics:")
    print(f"  Min: {df['distance_km'].min():,.0f} km")
    print(f"  Max: {df['distance_km'].max():,.0f} km")
    print(f"  Average: {df['distance_km'].mean():,.0f} km")
    print(f"  Median: {df['distance_km'].median():,.0f} km")
    
    # Show unique routes
    routes = df[['origin_country', 'destination_country', 'distance_km']].drop_duplicates()
    print(f"\n📍 Sample Routes:")
    print(routes.head(10).to_string(index=False))
    
    print(f"\n💾 Saved to: {output_file}\n")
    
    return df

def test_examples():
    """Test with example routes"""
    
    print("\n" + "="*70)
    print("Testing Distance Calculations")
    print("="*70 + "\n")
    
    test_routes = [
        ('Morocco', 'Italy', 'Casablanca → Rome'),
        ('Malaysia', 'USA', 'Kuala Lumpur → New York'),
        ('Singapore', 'UK', 'Singapore → London'),
        ('China', 'USA', 'Shanghai → New York'),
        ('UAE', 'Australia', 'Dubai → Sydney'),
        ('Malaysia', 'Singapore', 'Kuala Lumpur → Singapore'),
        ('USA', 'Canada', 'New York → Toronto'),
        ('UK', 'France', 'London → Paris'),
    ]
    
    for origin, dest, description in test_routes:
        distance = get_distance(origin, dest)
        print(f"{description:40s} {distance:8,.0f} km")
    
    print("\n" + "="*70)

if __name__ == '__main__':
    import sys
    
    if len(sys.argv) == 1:
        # Test mode
        test_examples()
        
        print("\n💡 To add distances to your datasets:")
        print("   python calculate_distances.py dataset/your_file.csv")
        print("="*70 + "\n")
    
    elif len(sys.argv) >= 2:
        # Process file mode
        csv_file = sys.argv[1]
        output_file = sys.argv[2] if len(sys.argv) > 2 else None
        add_distances_to_dataset(csv_file, output_file)
