"""
Test Geographic API with ANY Countries
Including countries NEVER seen in training!
"""

import requests
import json

API_URL = "http://localhost:5000"

# Test cases including NEW countries
test_cases = [
    # Original test
    {'origin': 'Qatar', 'dest': 'Morocco', 'weight': 2.0, 'service': 'Express', 'note': '🎯 YOUR EXAMPLE'},
    
    # Previously trained countries
    {'origin': 'Malaysia', 'dest': 'USA', 'weight': 1.0, 'service': 'Express', 'note': 'Known route'},
    {'origin': 'Morocco', 'dest': 'Italy', 'weight': 2.0, 'service': 'Express', 'note': 'Previously failed'},
    
    # NEW countries NOT in original 23 (testing geographic model!)
    {'origin': 'Peru', 'dest': 'Argentina', 'weight': 3.0, 'service': 'Standard', 'note': '🌎 South America'},
    {'origin': 'Kenya', 'dest': 'South Africa', 'weight': 5.0, 'service': 'Economy', 'note': '🌍 Africa'},
    {'origin': 'Vietnam', 'dest': 'Bangladesh', 'weight': 1.5, 'service': 'Standard', 'note': '🌏 Asia'},
    {'origin': 'Norway', 'dest': 'Sweden', 'weight': 2.0, 'service': 'Express', 'note': '🇳🇴 Nordics'},
    {'origin': 'Egypt', 'dest': 'Saudi Arabia', 'weight': 4.0, 'service': 'Standard', 'note': '🕌 Middle East'},
]

def test_api():
    """Test API server"""
    print("=" * 80)
    print("TESTING GEOGRAPHIC MODEL - ANY COUNTRY SUPPORT")
    print("=" * 80)
    
    # Health check
    try:
        response = requests.get(f"{API_URL}/health", timeout=5)
        if response.status_code == 200:
            health = response.json()
            print(f"\n✓ API Server: {health['status']}")
            print(f"✓ Model Type: {health['model_type']}")
            print(f"✓ Supports Any Country: {health['supports_any_country']}")
        else:
            print("\n❌ API not responding")
            print("Start server: python ml_api_server_geographic.py")
            return
    except requests.exceptions.ConnectionError:
        print("\n❌ Cannot connect to API server")
        print("\nStart the server first:")
        print("  python ml_api_server_geographic.py")
        return
    
    # Test predictions
    print("\n" + "=" * 80)
    print("PREDICTIONS (Including NEVER-SEEN Countries):")
    print("=" * 80)
    
    success_count = 0
    
    for tc in test_cases:
        try:
            payload = {
                'origin_country': tc['origin'],
                'destination_country': tc['dest'],
                'weight_kg': tc['weight'],
                'length_cm': 30,
                'width_cm': 25,
                'height_cm': 20,
                'service_type': tc['service'],
                'is_fragile': False,
                'is_insured': False
            }
            
            response = requests.post(f"{API_URL}/predict", json=payload, timeout=10)
            
            if response.status_code == 200:
                result = response.json()
                
                print(f"\n{tc['note']}")
                print(f"{tc['origin']} → {tc['dest']}")
                print(f"  Weight: {tc['weight']}kg | Service: {tc['service']}")
                print(f"  Distance: {result['distance_km']:,.0f} km")
                print(f"  💰 Predicted Cost: ${result['predicted_cost']:.2f}")
                print(f"  📊 Range: ${result['confidence_range']['min']:.2f} - ${result['confidence_range']['max']:.2f}")
                
                geo = result['geographic_info']
                continents = {1: 'Asia', 2: 'Europe', 3: 'Africa', 4: 'Middle East', 
                            5: 'N.America', 6: 'S.America', 7: 'Oceania'}
                print(f"  🌍 {continents.get(geo['origin_continent'], 'Unknown')} → {continents.get(geo['dest_continent'], 'Unknown')}", end='')
                if geo['same_continent']:
                    print(" (✓ Same continent)")
                else:
                    print(" (✗ Different continents)")
                
                success_count += 1
            else:
                print(f"\n❌ {tc['origin']} → {tc['dest']}")
                print(f"   Error: {response.json().get('error', 'Unknown')}")
        
        except Exception as e:
            print(f"\n❌ {tc['origin']} → {tc['dest']}")
            print(f"   Exception: {str(e)}")
    
    # Summary
    print("\n" + "=" * 80)
    print(f"✅ SUCCESS: {success_count}/{len(test_cases)} predictions")
    print("=" * 80)
    
    if success_count == len(test_cases):
        print("\n🎉 PERFECT! ALL countries work - even those NEVER trained!")
        print("🌍 Qatar, Peru, Kenya, Vietnam, Egypt - ALL WORKING!")
    
    # Get model info
    print("\n" + "=" * 80)
    print("MODEL DETAILS:")
    print("=" * 80)
    response = requests.get(f"{API_URL}/model-info", timeout=5)
    if response.status_code == 200:
        info = response.json()
        print(f"Model Type: {info['model_type']}")
        print(f"Supports Any Country: {info['supports_any_country']}")
        print(f"Features ({len(info['features'])}):")
        for i, feat in enumerate(info['features'], 1):
            print(f"  {i}. {feat}")

if __name__ == '__main__':
    test_api()
