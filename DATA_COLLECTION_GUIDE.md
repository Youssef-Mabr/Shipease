# 🎯 Real Shipping Data Collection Guide

## Overview

Your ML model needs REAL shipping price data to make accurate predictions. You have **3 easy options**:

### Option 1: 🚀 Shippo API (RECOMMENDED - Easiest!)
- Uses your existing Shippo API key
- Gets REAL rates from actual carriers (USPS, FedEx, DHL, UPS, etc.)
- **No web scraping** - just API calls
- Can collect 100+ records in minutes
- **Free in test mode**

### Option 2: 🌐 Web Scraping
- Scrapes comparison websites (Searates, ParcelMonkey, etc.)
- Gets multiple carrier quotes per query
- Takes longer (1-2 hours for 500 records)
- May need adjustments if websites change

### Option 3: ✍️ Manual Entry
- Copy/paste prices from shipping calculators
- Good for specific routes you care about
- Mix with other methods for best results

---

## 🚀 OPTION 1: Shippo API (EASIEST)

### Step 1: Run the collection script
```powershell
.venv\Scripts\activate
python collect_shippo_rates.py
```

### What it does:
- Tests 18 common routes (Malaysia→USA, USA→UK, etc.)
- Uses 5 different weights (0.5kg, 1kg, 2kg, 3kg, 5kg)
- Gets rates from ALL available carriers
- **Expected result**: 200-400 real shipping quotes in 5-10 minutes

### Output:
- `dataset/shippo_real_rates.csv` - Real carrier rates
- Includes: courier name, service type, price, delivery days

### Example records you'll get:
```
Malaysia → USA (1.0kg):
  • USPS - Priority Mail International: $45.50 (6-10 days)
  • FedEx - International Economy: $85.00 (5 days)
  • DHL - Express Worldwide: $92.00 (3 days)
```

---

## 🌐 OPTION 2: Web Scraping

### Searates.com Scraper (Ready to use)

```powershell
.venv\Scripts\activate
python scrape_searates.py
```

**What it does:**
- Opens Chrome browser (you'll see it working)
- Fills shipping calculator forms automatically
- Extracts courier prices from results
- Test batch: 5 routes → 15-25 quotes

**First run tips:**
1. Watch the browser - make sure it's filling forms correctly
2. If it fails, the site may have changed - we can fix the code
3. Start with small batch (5 routes) to test

### Customize for more data:

Edit `scrape_searates.py`, change the combinations:

```python
combinations = [
    {'origin': 'Malaysia', 'destination': 'USA', 'weight': 1.0},
    {'origin': 'Malaysia', 'destination': 'USA', 'weight': 2.0},
    {'origin': 'Malaysia', 'destination': 'UK', 'weight': 1.0},
    # Add more routes here...
]
```

**Tips:**
- Add 30-50 combinations max per run
- Takes about 30 seconds per combination
- Run multiple times if you want 500+ records

---

## ✍️ OPTION 3: Manual Data Entry

### Step 1: Open the template CSV
```
dataset/manual_shipping_data_template.csv
```

### Step 2: Add your own shipping prices

Visit any shipping calculator:
- https://www.parcelmonkey.com/
- https://www.easyship.com/
- https://www.shippo.com/

Fill in the calculator and copy prices to CSV:

```csv
origin_country,destination_country,weight_kg,courier,service_type,delivery_days,price_usd
Malaysia,USA,1.0,DHL,Express,3,85.50
Malaysia,USA,1.0,FedEx,Express,4,92.00
Malaysia,USA,2.0,DHL,Express,3,145.00
```

### Step 3: Save as `dataset/manual_shipping_data.csv`

**Tips:**
- Focus on routes YOUR users care about most
- Test different weights (0.5kg, 1kg, 2kg, 5kg)
- Get at least 50-100 entries for decent accuracy

---

## 🎯 How Much Data Do You Need?

| Records | Model Quality | Use Case |
|---------|--------------|-----------|
| 50-100  | Basic | Testing, prototype |
| 200-500 | Good | Early users, beta |
| 500-1000 | Great | Production ready |
| 1000+ | Excellent | High accuracy |

**Recommendation for ShipEase:**
- Start with **Option 1 (Shippo API)** → 15 minutes → 200-400 records ✅
- Add **Option 3 (Manual)** for your most important routes → 30 minutes → 50 records
- **Total: 250-450 records in under 1 hour** = Production ready!

---

## 🚀 Quick Start (Best Approach)

### 1️⃣ Collect Shippo data (15 minutes)
```powershell
.venv\Scripts\activate
python collect_shippo_rates.py
```
Press ENTER when prompted → wait 10-15 minutes → Done! ✅

### 2️⃣ Train model with real data (1 minute)
```powershell
python train_model_with_real_data.py
```

### 3️⃣ Start your ML API server (immediate)
```powershell
python ml_api_server.py
```

### 4️⃣ Test it!
```powershell
# In a new terminal
python test_ml_api.py
```

---

## 📊 Combining Multiple Data Sources

The training script automatically combines ALL available data:

```python
# It will load and merge:
- dataset/shippo_real_rates.csv          (Shippo API)
- dataset/searates_data.csv              (Web scraping)
- dataset/manual_shipping_data.csv       (Your manual entries)
- dataset/manual_shipping_data_template.csv (If you added more data)
```

**More data sources = Better accuracy!** 🎯

---

## ⚠️ Troubleshooting

### "No real data found" error
**Solution:** You haven't collected any data yet. Run ONE of:
```powershell
python collect_shippo_rates.py    # Easiest
python scrape_searates.py         # Alternative
# OR edit: dataset/manual_shipping_data_template.csv
```

### Shippo API rate limiting
**Solution:** Add bigger delays between requests in `collect_shippo_rates.py`:
```python
time.sleep(1.0)  # Change from 0.5 to 1.0
```

### Web scraper fails
**Reasons:**
1. Website changed - we need to update CSS selectors
2. Anti-bot detection - try `headless=False` to see browser
3. Slow internet - increase wait times

**Fix:** Let me know which error you see, I'll help adjust the code

### Model accuracy still low
**Solutions:**
1. Collect more data (aim for 500+ records)
2. Focus on routes your users actually ship
3. Make sure you have variety in weights (0.5kg to 20kg)
4. Include different service types (Economy, Standard, Express)

---

## 🎓 Understanding the Training Output

When you run `train_model_with_real_data.py`, you'll see:

```
📊 Combined dataset: 387 total records from 2 sources
  • Shippo API (345 records)
  • Manual (42 records)

📈 Model Performance:
  • Test R² Score: 0.8542 (85.42%)  ← How well model predicts
  • Mean Absolute Error: $8.32      ← Average prediction error
  
🎯 Top Feature Importances:
  • billable_weight_kg: 54.23%      ← Weight matters most
  • service_type_encoded: 18.45%    ← Express vs Standard
  • dest_encoded: 12.78%            ← Destination country
```

**Good model:** R² Score > 80%, MAE < $10
**Excellent model:** R² Score > 90%, MAE < $5

---

## 💡 Pro Tips

1. **Start with Shippo API** - It's the fastest way to get 200+ real records
2. **Add manual data for your key routes** - Malaysia routes especially
3. **Retrain monthly** - Shipping prices change, update your model
4. **Test predictions** - Compare with actual quotes to verify accuracy
5. **More data = better** - Can't have too much data!

---

## 📞 Need Help?

If you get stuck:
1. Check the error message carefully
2. Make sure virtual environment is activated: `.venv\Scripts\activate`
3. Verify files exist: `ls dataset/`
4. Let me know which step failed - I'll help debug!

---

## 🎉 Success Checklist

- [ ] Virtual environment activated
- [ ] Collected data (Option 1, 2, or 3)
- [ ] CSV file exists in `dataset/` folder
- [ ] Ran `train_model_with_real_data.py` successfully
- [ ] See "SUCCESS! Model trained" message
- [ ] Model file created: `ml_model/shipping_cost_model.pkl`
- [ ] Started API server: `python ml_api_server.py`
- [ ] Tested with `test_ml_api.py` - predictions look reasonable
- [ ] Flutter app can now predict REAL shipping costs! 🚀
