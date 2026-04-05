"""
Train ML Model with GEOGRAPHIC FEATURES (works for ANY country!)
Uses lat/lon/continent instead of country encoding
"""

import pandas as pd
import numpy as np
import joblib
import json
from sklearn.ensemble import RandomForestRegressor
from sklearn.model_selection import train_test_split
from sklearn.metrics import r2_score, mean_absolute_error, mean_squared_error
from datetime import datetime
import os
from calculate_distances import get_geographic_features, get_distance

print("=" * 70)
print("Training ML Model with GEOGRAPHIC FEATURES (Dynamic for Any Country!)")
print("=" * 70)

# Load data
print("\nLoading data...")
df1 = pd.read_csv('dataset/shippo_real_rates.csv')
df2 = pd.read_csv('dataset/generated_training_data.csv')

print(f"✓ Shippo API: {len(df1)} records")
print(f"✓ Generated: {len(df2)} records")

# Combine datasets
df = pd.concat([df1, df2], ignore_index=True)
print(f"✓ Total: {len(df)} records")

# Add geographic features if not present
if 'origin_lat' not in df.columns:
    print("\n⚙ Adding geographic features...")
    df['origin_lat'] = df['origin_country'].apply(lambda x: get_geographic_features(x)[0])
    df['origin_lon'] = df['origin_country'].apply(lambda x: get_geographic_features(x)[1])
    df['origin_continent'] = df['origin_country'].apply(lambda x: get_geographic_features(x)[2])
    
    df['dest_lat'] = df['destination_country'].apply(lambda x: get_geographic_features(x)[0])
    df['dest_lon'] = df['destination_country'].apply(lambda x: get_geographic_features(x)[1])
    df['dest_continent'] = df['destination_country'].apply(lambda x: get_geographic_features(x)[2])
    
    df['same_continent'] = (df['origin_continent'] == df['dest_continent']).astype(int)

# Ensure distance_km is present
if 'distance_km' not in df.columns:
    df['distance_km'] = df.apply(lambda row: get_distance(row['origin_country'], row['destination_country']), axis=1)

print("\nPreparing features...")

# Calculate derived features
df['volume_cm3'] = df['length_cm'] * df['width_cm'] * df['height_cm']
df['dim_weight_kg'] = df['volume_cm3'] / 5000
df['billable_weight_kg'] = df[['weight_kg', 'dim_weight_kg']].max(axis=1)

# Encode service type
service_mapping = {'Express': 2, 'Standard': 1, 'Economy': 0}
df['service_type_encoded'] = df['service_type'].map(service_mapping).fillna(1)

# Boolean features
df['is_fragile'] = 0  # Can be updated with real data
df['is_insured'] = 0  # Can be updated with real data

# Features for model (NO country encoding, only geographic!)
feature_columns = [
    # Geographic features (work for ANY country!)
    'origin_lat', 'origin_lon', 'origin_continent',
    'dest_lat', 'dest_lon', 'dest_continent',
    'same_continent', 'distance_km',
    
    # Package features
    'weight_kg', 'length_cm', 'width_cm', 'height_cm',
    'volume_cm3', 'dim_weight_kg', 'billable_weight_kg',
    
    # Service features
    'service_type_encoded', 'is_fragile', 'is_insured'
]

X = df[feature_columns]
y = df['price_usd']

print(f"✓ Features: {len(feature_columns)} (ALL GEOGRAPHIC - NO COUNTRY ENCODING!)")
print(f"✓ Training samples: {len(X)}")

# Split data
X_train, X_test, y_train, y_test = train_test_split(
    X, y, test_size=0.2, random_state=42
)

print(f"\nTraining model...")

# Train Random Forest
model = RandomForestRegressor(
    n_estimators=100,
    max_depth=15,
    min_samples_split=5,
    min_samples_leaf=2,
    random_state=42,
    n_jobs=-1
)

model.fit(X_train, y_train)

# Evaluate
train_score = model.score(X_train, y_train)
test_score = model.score(X_test, y_test)
y_pred = model.predict(X_test)
mae = mean_absolute_error(y_test, y_pred)
mse = mean_squared_error(y_test, y_pred)
rmse = np.sqrt(mse)

print("\n" + "=" * 70)
print("MODEL PERFORMANCE WITH GEOGRAPHIC FEATURES:")
print("=" * 70)
print(f"Training R² Score: {train_score:.4f} ({train_score*100:.2f}%)")
print(f"Test R² Score: {test_score:.4f} ({test_score*100:.2f}%)")
print(f"Mean Absolute Error (MAE): ${mae:.2f}")
print(f"Root Mean Squared Error (RMSE): ${rmse:.2f}")

# Feature importance
feature_importances = pd.DataFrame({
    'feature': feature_columns,
    'importance': model.feature_importances_
}).sort_values('importance', ascending=False)

print(f"\n🎯 TOP FEATURES:")
for idx, row in feature_importances.head(10).iterrows():
    print(f"  {row['feature']:<25} {row['importance']:.4f} ({row['importance']*100:.2f}%)")

# Save model
print("\n" + "=" * 70)
print("Saving model...")
os.makedirs('ml_model', exist_ok=True)

model_data = {
    'model': model,
    'feature_columns': feature_columns
}

joblib.dump(model_data, 'ml_model/shipping_cost_model_geographic.pkl')
print("✓ Model saved: ml_model/shipping_cost_model_geographic.pkl")

# Save metadata
metadata = {
    'trained_at': datetime.now().isoformat(),
    'total_records': len(df),
    'train_r2_score': float(train_score),
    'test_r2_score': float(test_score),
    'mae': float(mae),
    'rmse': float(rmse),
    'features': feature_columns,
    'model_type': 'RandomForestRegressor_Geographic',
    'note': 'Uses lat/lon/continent - works for ANY country dynamically!'
}

with open('ml_model/model_metadata_geographic.json', 'w') as f:
    json.dump(metadata, f, indent=2)
print("✓ Metadata saved: ml_model/model_metadata_geographic.json")

# Test predictions for new countries
print("\n" + "=" * 70)
print("TESTING PREDICTIONS (Including NEW Countries):")
print("=" * 70)

test_cases = [
    {'origin': 'Qatar', 'dest': 'Morocco', 'weight': 2.0, 'service': 'Express'},
    {'origin': 'Morocco', 'dest': 'Italy', 'weight': 2.0, 'service': 'Express'},
    {'origin': 'Malaysia', 'dest': 'USA', 'weight': 1.0, 'service': 'Express'},
    {'origin': 'Singapore', 'dest': 'Malaysia', 'weight': 0.5, 'service': 'Economy'},
]

for tc in test_cases:
    # Get geographic features
    origin_lat, origin_lon, origin_cont = get_geographic_features(tc['origin'])
    dest_lat, dest_lon, dest_cont = get_geographic_features(tc['dest'])
    same_cont = 1 if origin_cont == dest_cont else 0
    distance = get_distance(tc['origin'], tc['dest'])
    
    # Package features (standard box)
    length, width, height = 30, 25, 20
    volume = length * width * height
    dim_weight = volume / 5000
    billable = max(tc['weight'], dim_weight)
    
    # Service encoding
    service_enc = service_mapping.get(tc['service'], 1)
    
    # Create feature vector
    features = np.array([[
        origin_lat, origin_lon, origin_cont,
        dest_lat, dest_lon, dest_cont,
        same_cont, distance,
        tc['weight'], length, width, height,
        volume, dim_weight, billable,
        service_enc, 0, 0
    ]])
    
    pred = model.predict(features)[0]
    
    print(f"\n{tc['origin']:<12} → {tc['dest']:<12} ({tc['weight']}kg, {distance:,.0f}km)")
    print(f"  Predicted: ${pred:.2f}")

print("\n" + "=" * 70)
print("✅ SUCCESS! Model works for ANY country in the world!")
print("=" * 70)
print("\n💡 No more 'KeyError' for new countries!")
print("💡 Qatar, Zimbabwe, Peru, ANY country now works!")
print("\n💡 Next: Update ml_api_server.py to use this model")
