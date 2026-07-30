# 🩺 Pocket Medic

A cross-platform Flutter mobile app for AI-powered medical triage, first-aid guidance, plant hazard detection, and nearby hospital discovery — powered by a local Python AI backend using Ollama (Gemma), ChromaDB RAG, and FastAPI.

---

## 📁 Project Structure

```
Pocket_Medic/
├── lib/                          # Flutter/Dart source code
│   ├── main.dart                 # App entry point + all screens/widgets
│   ├── models/
│   │   ├── hospital.dart         # Hospital data model
│   │   └── triage_result.dart    # Triage result data model
│   ├── services/
│   │   ├── hospital_service.dart # Hospital search & location API
│   │   ├── location_service.dart # GPS location service
│   │   └── geocoding_service.dart# Geocoding utilities
│   ├── storage/
│   │   ├── database_helper.dart  # SQLite database helper
│   │   └── hospital_repository.dart # Hospital data repository
│   └── integration/
│       └── triage_service.dart   # HTTP client → Python AI backend
├── assets/
│   └── data/
│       └── hospitals_seed.json   # Seed hospital data
├── backend/                      # Python AI backend
│   ├── inference.py              # ⭐ Main FastAPI server (run this!)
│   ├── ingest_data.py            # One-time: ingests knowledge base into ChromaDB
│   ├── knowledge.json            # Preprocessed RAG knowledge base (~18MB)
│   └── requirements.txt          # Python dependencies
├── android/                      # Android platform config
├── ios/                          # iOS platform config
├── web/                          # Web platform config
├── windows/ linux/ macos/        # Desktop platform configs
├── test/widget_test.dart         # Flutter widget tests
├── pubspec.yaml                  # Flutter dependencies
└── analysis_options.yaml         # Dart linting config
```

---

## 🚀 Getting Started

### 1. Python AI Backend Setup

> Requires Python 3.9+, [Ollama](https://ollama.ai) installed with `gemma4:e4b` model pulled.

```bash
# Navigate to the backend folder
cd backend

# Install Python dependencies
pip install fastapi uvicorn ollama chromadb sentence-transformers

# (First time only) Ingest the knowledge base into ChromaDB
python ingest_data.py

# Verify the system is working
python verify_system.py

# Start the AI backend server (keep this running)
python inference.py
# → Server runs at http://localhost:8000
```

### 2. Flutter Frontend Setup

```bash
# From the Pocket_Medic/ root
flutter pub get

# Run on Android device/emulator
flutter run

# Or run on iOS
flutter run -d ios
```

> **Important:** The Flutter app connects to the backend at `http://10.0.2.2:8000` (Android emulator) or `http://localhost:8000`. Make sure the Python server is running before launching the app.

---

## 🧠 Architecture

```
Flutter App  ←→  FastAPI Server (inference.py)
                      ↓
              Ollama (Gemma4 model)   +   ChromaDB (RAG knowledge base)
                                              ↑
                                      knowledge.json (18MB plant/medical data)
```

**Key Features:**
- 🌿 **Plant Hazard Detection** — Photo-based identification of toxic plants/berries
- 🩹 **Injury Triage** — AI severity assessment with immediate first-aid steps
- 🏥 **Nearby Hospitals** — GPS-based hospital finder with directions
- 📚 **First-Aid Guides** — Offline survival & medical reference
- 🕐 **History** — SQLite-persisted triage session history

---

## 📦 Flutter Dependencies

| Package | Purpose |
|---|---|
| `sqflite` | Local SQLite database |
| `http` | REST API calls to backend |
| `image_picker` | Camera/gallery access |
| `geolocator` | GPS location |
| `url_launcher` | Open maps/phone dialer |
| `cupertino_icons` | iOS-style icons |

---

## 🔧 Backend Scripts

| Script | Command | Purpose |
|---|---|
| `inference.py` | `python inference.py` | ⭐ Starts the AI API server on port 8000 |
| `ingest_data.py` | `python ingest_data.py` | First-time setup: loads `knowledge.json` into ChromaDB |

---

## 📱 Building the APK

```bash
# 1. Start the backend on your machine first
cd backend
pip install -r requirements.txt
python ingest_data.py   # First time only
python inference.py     # Keep this running

# 2. Set your machine's LAN IP in:
#    lib/integration/triage_service.dart → kBackendBaseUrl

# 3. Build the APK
cd ..   # back to Pocket_Medic/
flutter pub get
flutter build apk --release

# Output: build/app/outputs/flutter-apk/app-release.apk
```

> **Note:** Your Android device and the PC running the backend must be on the **same Wi-Fi network**.
