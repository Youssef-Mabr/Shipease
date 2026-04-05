# ML Model Integration Guide

## ✅ Setup Complete!

### What's Installed:
- **Python 3.11.9** (with virtual environment)
- **NumPy 2.4.2** - Numerical computations
- **Pandas 3.0.1** - Data manipulation
- **Scikit-learn 1.8.0** - Machine learning
- **Matplotlib 3.10.8** - Visualization
- **Seaborn 0.13.2** - Statistical plots
- **Joblib 1.5.3** - Model persistence
- **Flask 3.1.3** - API server
- **Flask-CORS 6.0.2** - Cross-origin support

### Model Performance:
- **Training Accuracy**: 93.71%
- **Test Accuracy**: 75.98%
- **Samples Used**: 1000

### Files Created:
1. `train_model.py` - Model training script
2. `ml_api_server.py` - Flask API server
3. `ml_model/shipping_cost_model.pkl` - Trained model
4. `ml_model/model_metadata.json` - Model info

---

## 🚀 How to Use

### 1. Start the ML API Server

```bash
.venv\Scripts\python.exe ml_api_server.py
```

Server will run on: `http://localhost:5000`

### 2. Test the API

**Health Check:**
```bash
curl http://localhost:5000/health
```

**Predict Shipping Cost:**
```bash
curl -X POST http://localhost:5000/predict \
  -H "Content-Type: application/json" \
  -d '{
    "origin_country": "Malaysia",
    "destination_country": "USA",
    "weight_kg": 2.5,
    "length_cm": 30,
    "width_cm": 20,
    "height_cm": 15,
    "service_type": "express",
    "is_fragile": false,
    "is_insured": true
  }'
```

### 3. Flutter Integration

Your Flutter app already has prediction service at:
`lib/services/ai_prediction_service.dart`

Update the API endpoint to use your local ML server:

```dart
static const String _baseUrl = 'http://localhost:5000';  // Local ML server
// Or for Android emulator:
// static const String _baseUrl = 'http://10.0.2.2:5000';
```

---

## 📊 Retrain with Real Data

When you have real shipping data, update `train_model.py`:

```python
# Replace create_sample_data() with:
def load_real_data():
    df = pd.read_csv('your_shipping_data.csv')
    return df
```

Then retrain:
```bash
.venv\Scripts\python.exe train_model.py
```

---

## 🔧 Model Features

The model uses these features:
- Origin & destination countries
- Package weight (kg)
- Dimensions (length × width × height in cm)
- Volume & dimensional weight
- Service type (economy/standard/express)
- Fragile flag
- Insurance flag

**Most Important Features:**
1. Billable weight (55.91%)
2. Service type (16.86%)
3. Volume (7.27%)

---

## 🌐 Deploy to Production (Later)

### Option 1: Deploy Flask API
- **Heroku**: Free tier available
- **Railway**: $5/month
- **DigitalOcean**: $5/month

### Option 2: Use Firebase ML
- Convert model to TensorFlow Lite
- Run predictions on-device (no server needed)

### Option 3: AWS Lambda
- Serverless deployment
- Pay per request

---

## 📱 Flutter App Integration

Your app's AI prediction screen is already set up!

**Current flow:**
1. User enters package details
2. App calls `/predict` endpoint
3. ML model returns cost prediction
4. App displays result with confidence range

**API Response:**
```json
{
  "predicted_cost": 45.23,
  "currency": "USD",
  "confidence_range": {
    "min": 38.50,
    "max": 52.00
  },
  "billable_weight_kg": 2.8,
  "dimensional_weight_kg": 1.8,
  "volume_cm3": 9000
}
```

---

## 🎯 Next Steps

1. **Test locally**: Run API server and test predictions
2. **Add real data**: Replace sample data with actual shipping records
3. **Improve model**: Add more features (distance, holidays, etc.)
4. **Deploy**: Choose hosting option
5. **Monitor**: Track prediction accuracy

---

## 💡 Tips

- Always activate virtual environment: `.venv\Scripts\activate`
- Retrain model when you get more data
- Keep model file (<100MB) for easy deployment
- Use HTTPS in production
- Add API authentication for security

---

**Need help?** Check the files:
- Questions about training → `train_model.py`
- Questions about API → `ml_api_server.py`
- Questions about Flutter → `lib/services/ai_prediction_service.dart`
