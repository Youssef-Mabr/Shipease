# 🚀 Deploy Your ML API to the Cloud

## ✅ Files Created for Deployment:
- `requirements.txt` - Python dependencies
- `Procfile` - Tells cloud how to run your app
- Updated `ml_api_server_geographic.py` - Works with cloud PORT environment variable

---

## 📋 **Option 1: Deploy to Render (FREE & EASY)**

### Step 1: Create GitHub Repository
1. Go to https://github.com/new
2. Create a new repository (e.g., "shipease-ml-api")
3. Make it **Public** (required for free tier)

### Step 2: Push Your Code to GitHub
```powershell
cd C:\Users\user\AndroidStudioProjects\shipease

# Initialize git (if not already done)
git init

# Add files
git add requirements.txt Procfile ml_api_server_geographic.py
git add calculate_distances.py pricing_factors.py
git add ml_model/

# Commit
git commit -m "Prepare ML API for cloud deployment"

# Connect to GitHub (replace YOUR_USERNAME and YOUR_REPO)
git remote add origin https://github.com/YOUR_USERNAME/shipease-ml-api.git
git branch -M main
git push -u origin main
```

### Step 3: Deploy on Render
1. Go to https://render.com
2. Sign up with GitHub
3. Click **"New +"** → **"Web Service"**
4. Connect your GitHub repository
5. Configure:
   - **Name**: shipease-ml-api
   - **Environment**: Python 3
   - **Build Command**: `pip install -r requirements.txt`
   - **Start Command**: `gunicorn ml_api_server_geographic:app`
   - **Instance Type**: Free
6. Click **"Create Web Service"**
7. Wait 5-10 minutes for deployment

### Step 4: Get Your API URL
- Render will give you a URL like: `https://shipease-ml-api.onrender.com`
- Test it: `https://shipease-ml-api.onrender.com/health`

---

## 📋 **Option 2: Deploy to Railway (Also Easy)**

### Steps:
1. Go to https://railway.app
2. Sign up with GitHub
3. Click **"New Project"** → **"Deploy from GitHub repo"**
4. Select your repository
5. Railway auto-detects Python and uses your Procfile
6. Get your URL from the **"Settings"** tab

---

## 📋 **Option 3: Google Cloud Run (Pay-per-use)**

### Requirements:
- Google Cloud account (free $300 credit)
- gcloud CLI installed

### Steps:
```powershell
# Install Google Cloud CLI first
# Then:

gcloud run deploy shipease-ml-api \
  --source . \
  --platform managed \
  --region us-central1 \
  --allow-unauthenticated
```

---

## 📱 **Update Flutter App to Use Cloud API**

Once deployed, update your Flutter app:

### File: `lib/services/ai_prediction_service.dart`

Change:
```dart
static const String _baseUrl = 'http://10.0.2.2:5000';  // Old: localhost
```

To:
```dart
static const String _baseUrl = 'https://YOUR-APP-NAME.onrender.com';  // New: Cloud URL
```

---

## ⚡ **Important Notes:**

### Free Tier Limitations:
- **Render Free**: Spins down after 15 min of inactivity (first request takes 30-60s to wake up)
- **Railway**: $5/month free credit
- **Google Cloud Run**: Pay only for requests (very cheap for low traffic)

### Staying Active (Render):
To prevent spin-down, you can:
1. Ping your API every 10 minutes from a cron job
2. Use uptimerobot.com (free monitoring service)
3. Upgrade to paid tier ($7/month for always-on)

### Model File Size:
- Your `ml_model/` folder will be included in deployment
- Make sure it's in your git repository
- If it's too large (>100MB), consider using Git LFS

---

## ✅ **Testing Your Deployed API**

```powershell
# Test health endpoint
curl https://YOUR-APP-NAME.onrender.com/health

# Test prediction
curl -X POST https://YOUR-APP-NAME.onrender.com/predict \
  -H "Content-Type: application/json" \
  -d '{
    "sender_country": "United States",
    "sender_city": "New York",
    "receiver_country": "Malaysia", 
    "receiver_city": "Kuala Lumpur",
    "weight": 2.0,
    "length": 30,
    "width": 20,
    "height": 15
  }'
```

---

## 🎯 **Recommended: Render (Free)**

Why Render:
- ✅ Easiest setup
- ✅ Free tier available
- ✅ Auto-deploys on git push
- ✅ HTTPS included
- ✅ Good for academic projects

Only downside: 30-60 second cold start after inactivity.

---

## 📞 **Need Help?**

If you get stuck:
1. Check Render logs (in dashboard)
2. Verify all files are in GitHub
3. Test locally first: `python ml_api_server_geographic.py`
4. Make sure model file is included

---

Good luck with deployment! 🚀
