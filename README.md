# 💸 SmartSpend AI

**An AI-powered expense tracker built for Pakistan.**
Scan receipts, auto-categorise spending with a custom ML model, forecast your month, and chat with a Gemini-powered money coach in English or Roman Urdu.

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?logo=firebase&logoColor=black)
![FastAPI](https://img.shields.io/badge/FastAPI-009688?logo=fastapi&logoColor=white)
![scikit-learn](https://img.shields.io/badge/scikit--learn-F7931E?logo=scikitlearn&logoColor=white)
![Gemini](https://img.shields.io/badge/Gemini-8E75B2?logo=googlegemini&logoColor=white)

---

## 📱 Screenshots

| Dashboard | Add Expense | Receipt Scanner | AI Coach | History |
|:---:|:---:|:---:|:---:|:---:|
| ![Dashboard](docs/screenshots/dashboard.png) | ![Add](docs/screenshots/add.png) | ![Scan](docs/screenshots/scan.png) | ![Coach](docs/screenshots/coach.png) | ![History](docs/screenshots/history.png) |
---

## ✨ Features

- 🔐 **Email login & sign-up** with Firebase Authentication
- ➕ **Add, edit and delete expenses**, stored per user in Cloud Firestore
- 📊 **Live dashboard**: monthly total, average per day and a category donut chart
- 📸 **Receipt scanner**: on-device text recognition with Google ML Kit
- ✨ **Smart receipt parsing**: Gemini reads messy OCR text and returns merchant, total, date and category, with a rule-based fallback
- 🧠 **Auto-category**: a custom ML model suggests the category as you type
- 📈 **Month-end forecast**: predicts how much you will spend by the end of the month
- 🤖 **AI Money Coach**: ask questions about your spending in English or Roman Urdu

---

## 🧠 Three Kinds of AI in One App

| Type | Where | What it does |
|---|---|---|
| **On-device ML** | Google ML Kit (in the app) | Reads text from receipt photos, offline |
| **Custom ML** | scikit-learn (backend) | Predicts the expense category and forecasts monthly spend |
| **Generative AI** | Gemini (backend) | Understands receipts and powers the money coach |

### Category classifier
- **Model:** TF-IDF (character n-grams, 2 to 4) + Logistic Regression (`C=10`)
- **Data:** a curated dataset of 480 examples covering 160 local merchants across 8 categories
- **Result:** 97% accuracy on a held-out test set
- **Tuning:** raising `C` from 1 to 10 lifted average confidence from about 35% to about 83% with no loss in accuracy
- **Note:** the dataset is small and curated, so accuracy on unseen merchants will be lower. The app lets the user override any suggestion.

### Month-end forecast (hybrid)
- With fewer than 5 spending days: **run-rate** (average per day × days in month)
- With more data: **Linear Regression** on cumulative daily spend
- The forecast never drops below what has already been spent

### Reliable Gemini calls
- **Structured output:** receipt parsing returns a strict JSON schema
- **Retry and fallback:** if a model is busy, the backend retries and falls back to lighter Gemini models
- **Timeouts:** each call is limited to 20 seconds
- **Validate and retry:** if a Roman Urdu reply contains non-Latin script, it is rewritten automatically

---

## 🏗️ Architecture

```
┌──────────────────────────────┐
│  📱 Flutter App              │
│  Dashboard · Add · Scan ·    │
│  History · AI Coach          │
│  [ML Kit OCR on-device]      │
└───────┬──────────────┬───────┘
        │              │ HTTP (JSON)
        ▼              ▼
┌──────────────┐  ┌─────────────────────────────────┐
│ 🔥 Firebase  │  │ 🐍 FastAPI backend               │
│ Auth         │  │ /categorize    → ML model        │
│ Firestore    │  │ /forecast      → ML model        │
└──────────────┘  │ /parse-receipt → Gemini          │
                  │ /coach         → Gemini          │
                  └─────────────────────────────────┘
```

---

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| Mobile app | Flutter, Dart |
| Auth & database | Firebase Authentication, Cloud Firestore |
| On-device ML | Google ML Kit Text Recognition |
| Charts | fl_chart |
| Backend | Python, FastAPI, Uvicorn |
| Custom ML | scikit-learn, NumPy, pandas |
| Generative AI | Google Gemini API (`google-genai`) |
| Deployment-ready | Dockerfile included |

---

## 📁 Project Structure

```
smartspend/
├── app/                      # Flutter app
│   └── lib/
│       ├── core/             # theme, constants, formatters
│       ├── models/           # Expense model
│       ├── services/         # auth, expenses, OCR, API client
│       ├── screens/          # auth, dashboard, add, scan, history, coach, profile
│       └── widgets/          # reusable UI pieces
└── backend/                  # FastAPI backend
    ├── main.py               # API endpoints + Gemini
    ├── ml/
    │   ├── generate_data.py  # builds the training dataset
    │   ├── train.py          # trains the category model
    │   ├── forecast.py       # month-end forecast
    │   └── category_model.pkl
    ├── requirements.txt
    └── Dockerfile
```

---

## 🚀 Run It Locally

### 1. Backend
```bash
cd backend
python -m venv .venv
.venv\Scripts\activate          # Windows (use source .venv/bin/activate on Mac/Linux)
pip install -r requirements.txt
```
Create `backend/.env`:
```
GEMINI_API_KEY=your_key_from_google_ai_studio
```
Start the server:
```bash
uvicorn main:app --reload
```
API docs: `http://127.0.0.1:8000/docs`

### 2. Flutter app
```bash
cd app
flutter pub get
flutterfire configure            # connect your own Firebase project
flutter run
```
The app talks to `http://10.0.2.2:8000` (the host machine, as seen from the Android emulator). Change `apiBaseUrl` in `lib/core/constants.dart` to use a deployed backend.

---

## 🔌 API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| GET | `/` | Health check |
| POST | `/categorize` | Text → category + confidence (ML) |
| POST | `/forecast` | Daily totals → month-end forecast (ML) |
| POST | `/parse-receipt` | OCR text → merchant, total, date, category (Gemini) |
| POST | `/coach` | Question + spending summary → advice (Gemini) |

---

## 🔒 Security

- The Gemini API key lives only in `backend/.env` (git-ignored) and is never shipped in the app
- Firestore security rules allow each user to read and write only their own data
- Firebase client keys are restricted to Firebase APIs only

---

## 🗺️ Roadmap

- [ ] Deploy the backend to Google Cloud Run
- [ ] Easypaisa / JazzCash SMS import
- [ ] Learn from user corrections to retrain the category model
- [ ] Category budgets with alerts
- [ ] Unusual-spending detection (Isolation Forest)
- [ ] Google Sign-In

---

Built as a hands-on practice project to learn Flutter, Firebase, machine learning and generative AI.