# 🚚 ShipEase – Shipping Comparison & Tracking System

ShipEase is a cross-platform mobile application designed to simplify the process of comparing shipping prices, tracking shipments, and predicting the most cost-efficient shipping options using Artificial Intelligence.

---

## 📌 Overview

In today’s logistics environment, users often face challenges when choosing the best courier service due to a lack of transparency in pricing, limited comparison tools, and scattered tracking systems.

ShipEase addresses these issues by providing a **unified platform** that integrates:

- 📦 Shipping price comparison
- 📍 Real-time shipment tracking
- 🤖 AI-based price prediction

---

## 🎯 Objectives

- Develop a user-friendly mobile application for shipping comparison
- Provide real-time tracking across multiple courier services
- Implement AI-based prediction for estimating shipping costs
- Help users make cost-effective shipping decisions

---

## 🚀 Key Features

### 📊 Shipping Comparison
- Compare shipping prices based on:
	- Sender & receiver location
	- Package weight
	- Delivery date range

### 📍 Real-Time Tracking
- Track shipments using tracking numbers
- Supports multiple couriers (DHL, FedEx, Aramex, etc.)
- Displays:
	- Current status
	- Location updates
	- Delivery progress

### 🤖 AI Price Prediction
- Predict shipping costs based on:
	- Package details
	- Distance
	- Delivery time
- Suggests the most cost-efficient shipping date

### 👤 User Profile Management
- Register and log in securely
- Manage personal information
- View tracking history

---

## 🏗️ System Architecture

The system follows a **modular architecture**:

- **Frontend:** Flutter (Mobile Application)
- **Backend:** Firebase
- **Database:** Cloud Firestore
- **APIs:** Multi-carrier tracking API (Track123)
- **AI Module:** Python (Machine Learning Models)

---

## 🛠️ Technologies Used

- **Frontend:** Flutter
- **Backend:** Firebase
- **Database:** Cloud Firestore
- **Authentication:** Firebase Authentication
- **AI Models:**
	- Linear Regression
	- XGBoost
- **APIs:**
	- Track123 (Shipment Tracking)

---

## 🔐 Configuration

Store API credentials locally instead of committing them to GitHub.

### Flutter `dart-define` values
- `SHIPPO_API_KEY`
- `FEDEX_API_KEY`
- `FEDEX_SECRET_KEY`
- `FEDEX_ACCOUNT_NUMBER`
- `TRACK123_API_KEY`

Example:
```powershell
flutter run --dart-define=SHIPPO_API_KEY=your_key_here --dart-define=FEDEX_API_KEY=your_key_here
```

### Python environment variables
- `OIL_API_KEY`

Example:
```powershell
$env:OIL_API_KEY="your_key_here"
python pricing_factors.py
```

---

## 🧠 AI Model

The AI module is designed to predict shipping prices based on historical and simulated data.

### Inputs:
- Package weight
- Origin & destination
- Delivery date range

### Outputs:
- Estimated shipping price
- Recommended cheapest shipping date

### Performance:
- R² Score: 93.41%
- MAE: ~$25.17

---

## 🔄 Methodology

The project follows the **Agile development methodology**, allowing:

- Iterative development
- Continuous testing
- Flexibility for changes
- Faster feature integration

---

## 🧪 Testing

The system was tested using multiple testing approaches:

- **Unit Testing:** Individual modules
- **Integration Testing:** API + database + UI
- **System Testing:** Full application workflow
- **User Acceptance Testing:** Real user scenarios

---

## 📷 Screenshots

> Add your screenshots here:

- Home Page
- Tracking Page
- Tracking Results
- AI Prediction Page
- User Profile

---

## ⚠️ Limitations

- Dependency on external APIs
- Limited dataset for AI training
- No real-time pricing APIs (simulated data used)
- No booking/payment integration
- Requires internet connection

---

## 🔮 Future Improvements

- Integrate real-time courier pricing APIs
- Improve AI accuracy with larger datasets
- Add booking and payment system
- Support more couriers and regions
- Enable offline functionality
- Integrate with e-commerce platforms (Shopify, WooCommerce)

---

## 🌍 SDG Contributions

This project supports:

- **SDG 9:** Industry, Innovation, and Infrastructure
- **SDG 12:** Responsible Consumption
- **SDG 8:** Economic Growth
- **SDG 13:** Climate Action (indirectly)

---
