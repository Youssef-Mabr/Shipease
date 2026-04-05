# 🚀 Deploy to Google Cloud Run - Step by Step

## ✅ Files Created:
- `Dockerfile` - Container configuration for your ML API
- `.dockerignore` - Files to exclude from container
- `requirements.txt` - Python dependencies (already exists)

---

## 📋 **Step 1: Install Google Cloud SDK**

### Download and Install:
1. Go to: https://cloud.google.com/sdk/docs/install
2. Download **Google Cloud SDK** for Windows
3. Run the installer
4. When prompted, check **"Run gcloud init"**

### Or install via PowerShell:
```powershell
# Download installer
(New-Object Net.WebClient).DownloadFile("https://dl.google.com/dl/cloudsdk/channels/rapid/GoogleCloudSDKInstaller.exe", "$env:Temp\GoogleCloudSDKInstaller.exe")

# Run installer
& $env:Temp\GoogleCloudSDKInstaller.exe
```

---

## 📋 **Step 2: Set Up Google Cloud Account**

### Create Google Cloud Account:
1. Go to: https://console.cloud.google.com
2. Sign in with your Gmail/Google account
3. **Add credit card** (for verification - won't be charged)
4. Get **$300 free credit** for 90 days

### Accept Terms:
- Agree to terms and conditions
- You're in the **free tier** automatically

---

## 📋 **Step 3: Initialize gcloud CLI**

Open **new PowerShell window** (to load gcloud):

```powershell
# Login to Google Cloud
gcloud auth login

# This will open browser - sign in with your Google account

# Set your project ID (create a new project)
gcloud projects create shipease-ml-api --name="ShipEase ML API"

# Set as active project
gcloud config set project shipease-ml-api

# Enable required APIs
gcloud services enable cloudbuild.googleapis.com
gcloud services enable run.googleapis.com
gcloud services enable containerregistry.googleapis.com
```

**Note:** If project ID is taken, try: `shipease-ml-api-2026` or `shipease-ml-[your-name]`

---

## 📋 **Step 4: Deploy to Cloud Run**

Navigate to your project folder:
```powershell
cd C:\Users\user\AndroidStudioProjects\shipease
```

### Deploy with one command:
```powershell
gcloud run deploy shipease-ml-api `
  --source . `
  --platform managed `
  --region us-central1 `
  --allow-unauthenticated `
  --memory 1Gi `
  --timeout 300
```

**What this does:**
- `--source .` → Builds from current directory (uses Dockerfile)
- `--region us-central1` → Deploy to US Central (you can change region)
- `--allow-unauthenticated` → Anyone can access (needed for your Flutter app)
- `--memory 1Gi` → 1GB RAM (enough for your model)
- `--timeout 300` → 5 minute timeout

### During deployment:
- It will build your Docker container
- Upload to Google Container Registry
- Deploy to Cloud Run
- Takes 3-5 minutes

**Output will show:**
```
Service [shipease-ml-api] revision [shipease-ml-api-00001-abc] has been deployed
Service URL: https://shipease-ml-api-abc123-uc.a.run.app
```

**Copy this URL!** You'll need it for your Flutter app.

---

## 📋 **Step 5: Test Your Deployed API**

### Test health endpoint:
```powershell
curl https://YOUR-SERVICE-URL.run.app/health
```

### Test prediction:
```powershell
$body = @{
    sender_country = "United States"
    sender_city = "New York"
    receiver_country = "Malaysia"
    receiver_city = "Kuala Lumpur"
    weight = 2.0
    length = 30
    width = 20
    height = 15
} | ConvertTo-Json

Invoke-RestMethod -Uri "https://YOUR-SERVICE-URL.run.app/predict" `
    -Method Post `
    -Body $body `
    -ContentType "application/json"
```

---

## 📋 **Step 6: Update Flutter App**

Now update your Flutter app to use the Cloud Run URL:

### File: `lib/services/ai_prediction_service.dart`

Change line 7:
```dart
// OLD (localhost):
static const String _baseUrl = 'http://192.168.17.85:5000';

// NEW (Cloud Run):
static const String _baseUrl = 'https://shipease-ml-api-abc123-uc.a.run.app';
```

**Replace with YOUR actual Cloud Run URL!**

### Rebuild your Flutter app:
```powershell
flutter clean
flutter pub get
flutter run
```

---

## 🎯 **Your App is Now Live!**

✅ **Works from anywhere** - no laptop needed!
✅ **Fast** - no cold starts like Render
✅ **Free** - stays in free tier for academic use
✅ **Professional** - production-grade deployment
✅ **Scalable** - handles traffic automatically

---

## 📊 **Verify It's Working:**

### Check Cloud Run Console:
1. Go to: https://console.cloud.google.com/run
2. Click on `shipease-ml-api`
3. See metrics, logs, and health status

### View Logs:
```powershell
gcloud run services logs read shipease-ml-api --region us-central1
```

---

## 💰 **Cost Monitoring:**

### Check your usage:
```powershell
gcloud run services describe shipease-ml-api --region us-central1
```

### Free tier includes:
- ✅ 2 million requests/month
- ✅ 360,000 GB-seconds memory
- ✅ 180,000 vCPU-seconds

**Your academic project will stay FREE!** 🎉

---

## 🔄 **Update Your API (Future Changes):**

When you update your code:
```powershell
# Just run deploy again - it will update
gcloud run deploy shipease-ml-api `
  --source . `
  --platform managed `
  --region us-central1 `
  --allow-unauthenticated
```

---

## 🆘 **Troubleshooting:**

### If deployment fails:

**Error: "gcloud not found"**
```powershell
# Restart PowerShell after installing gcloud
# Or run: 
& 'C:\Program Files (x86)\Google\Cloud SDK\google-cloud-sdk\bin\gcloud.cmd' init
```

**Error: "Docker not installed"**
- Cloud Build will build it for you - you don't need Docker locally!
- Just make sure you have the Dockerfile in your project

**Error: "API not enabled"**
```powershell
gcloud services enable cloudbuild.googleapis.com run.googleapis.com
```

**Error: "Billing not enabled"**
- Go to: https://console.cloud.google.com/billing
- Add your credit card (won't be charged in free tier)

---

## 📱 **Test From Your Phone:**

Once deployed and Flutter app updated:
1. Build APK: `flutter build apk`
2. Install on your phone
3. Test predictions - works from anywhere!
4. No laptop needed! 🎉

---

## ✅ **What You've Achieved:**

- 🚀 Professional cloud deployment
- 💰 Free hosting (Google Cloud free tier)
- 🌍 Works globally
- ⚡ Fast response times
- 📊 Production-grade monitoring
- 🎓 Great for portfolio/resume!

---

**Good luck with deployment! Let me know if you hit any issues!** 🚀
