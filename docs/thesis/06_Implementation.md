# Chapter 5: Implementation & Tech Stack

## Document Map

| # | Document | Role |
|---|----------|------|
| 1 | [01_Introduction.md](01_Introduction.md) | Introduction |
| 2 | [02_Literature_Review.md](02_Literature_Review.md) | Literature Review |
| 3 | [03_SRS.md](03_SRS.md) | Software Requirements Specification |
| 4 | [04_PRD.md](04_PRD.md) | Product Requirements Document |
| 5 | [05_System_Architecture.md](05_System_Architecture.md) | System Architecture & Design |
| **6** | **06_Implementation.md** | **← You are here** |
| 7 | [07_QA_Testing.md](07_QA_Testing.md) | Quality Assurance & Testing |
| 8 | [08_Conclusion.md](08_Conclusion.md) | Conclusion & Future Work |
| 9 | [09_API_Documentation.md](09_API_Documentation.md) | API Documentation |

---

## 6.1 Technology Stack Justification

### 6.1.1 FastAPI vs Django / Flask

**Chosen: FastAPI 0.111**

| Factor | FastAPI | Django REST | Flask |
|--------|---------|-------------|-------|
| Async support | Native (asyncio) | Limited | No |
| Auto-generated docs | Yes (Swagger + ReDoc) | No | No |
| Type validation | Pydantic (built-in) | Serializers (verbose) | Manual |
| Performance | High (Uvicorn/ASGI) | Medium (WSGI) | Medium |
| ML integration | Lightweight, easy | Heavy ORM overhead | Lightweight |

FastAPI was chosen because: (1) it generates interactive API documentation automatically from Pydantic schemas — essential for a research project where the API must be demonstrable; (2) native async support allows GEE calls and ML inference to run without blocking; (3) Pydantic validation catches malformed requests at the boundary without boilerplate.

### 6.1.2 PostgreSQL + PostGIS vs MongoDB

**Chosen: PostgreSQL 16 + PostGIS 3**

| Factor | PostgreSQL + PostGIS | MongoDB |
|--------|---------------------|---------|
| Spatial queries | Native (ST_Within, ST_Intersects) | Limited (2dsphere index) |
| ACID transactions | Full | Eventual (by default) |
| Schema enforcement | Strong (migrations via Alembic) | None |
| GIS polygon storage | GEOMETRY type (SRID 4326) | GeoJSON in BSON |
| Ecosystem | Rasterio, GeoAlchemy2, QGIS | Limited GIS tooling |

Farm field boundaries are PostGIS Polygon geometries. Spatial queries (e.g., field intersection with satellite imagery footprint) require proper GIS indexing that PostgreSQL + PostGIS provides natively. MongoDB's document model would require storing GeoJSON coordinates in arrays with manual validation — error-prone for agronomic polygon data.

### 6.1.3 Random Forest vs XGBoost for Production Crop Stress Model

**Chosen: Random Forest**

From the comparative evaluation on the Virdexa dataset (84 samples, 5-fold stratified CV):

| Algorithm | Test Accuracy | CV F1 (macro) |
|-----------|-------------|---------------|
| Random Forest | **94.12%** | **0.973** |
| XGBoost | 88.24% | 0.905 |
| Gradient Boosting | 94.12% | 0.928 |
| SVM (RBF) | 94.12% | 0.931 |
| k-NN | 88.24% | 0.973 |

Random Forest and k-NN tie on CV F1 (0.973), but Random Forest has considerably lower per-fold variance and superior robustness to class imbalance — critical when Diseased samples (21/84) are a minority. XGBoost underperforms on this dataset despite its general reputation, likely because its second-order optimization benefits are most pronounced on large datasets; at 84 samples it is outclassed by the simpler bagging approach.

### 6.1.4 Flutter vs React Native

**Chosen: Flutter 3.44 (Dart 3.12)**

| Factor | Flutter | React Native |
|--------|---------|-------------|
| Performance | Near-native (Skia renderer) | JS bridge overhead |
| Single codebase | iOS + Android + Web + Desktop | iOS + Android |
| Widget library | Rich Material / Cupertino | Community-dependent |
| Dart language | Type-safe, fast compile | JavaScript / TypeScript |

Flutter's Skia-based rendering produces pixel-identical UI across Android and iOS without platform-specific widget inconsistencies. The `fl_chart` package provides smooth animated charts for the smart farming and dashboard screens.

### 6.1.5 NotoNaskhArabic vs NotoNastaliqUrdu for PDF Rendering

**Chosen: NotoNaskhArabic**

ReportLab's PDF engine performs glyph-level text layout using static Unicode-to-glyph mapping. Urdu in Nastaliq script requires GSUB/GPOS OpenType shaping — contextual glyph substitution and positioning that changes which glyph is rendered based on a character's position in a word. ReportLab cannot perform this shaping.

NotoNaskhArabic uses static Arabic Presentation Form glyphs (Unicode block FB50–FDFF, FE70–FEFF) that `arabic_reshaper` produces directly from input Unicode text. The full pipeline is:

```
Urdu Unicode string
    → arabic_reshaper.reshape()   # substitutes presentation form glyphs
    → bidi.get_display()          # applies right-to-left reordering
    → ReportLab drawString()      # renders static glyphs correctly
```

Switching to NotoNastaliqUrdu would produce garbled text — this is a hard constraint documented in the codebase (`desktop/utils/pdf_export.py`).

---

## 6.2 Key Code Implementation

### 6.2.1 ML Model Loader — lru_cache Pattern

**File:** `app/ml/predictor.py`

```python
from functools import lru_cache
import joblib
from pathlib import Path

MODELS_DIR = Path("models")

@lru_cache(maxsize=None)
def _load(name: str) -> dict:
    path = MODELS_DIR / f"{name}.pkl"
    if not path.exists():
        raise FileNotFoundError(f"Model '{name}' not found at {path}")
    return joblib.load(path)
```

`lru_cache(maxsize=None)` ensures each `.pkl` file is loaded from disk exactly once per process lifetime. Subsequent calls return the cached dict. This is critical because joblib deserialization of a Random Forest with hundreds of estimators takes ~200ms; without caching, every API request would pay this cost.

### 6.2.2 GEE Spectral Index Computation

**File:** `app/routers/imagery.py` (key excerpt)

```python
def _compute_indices(image):
    ndvi = image.normalizedDifference(['B8', 'B4']).rename('NDVI')
    evi  = image.expression(
        '2.5 * ((NIR - RED) / (NIR + 6 * RED - 7.5 * BLUE + 1))',
        {'NIR': image.select('B8'), 'RED': image.select('B4'),
         'BLUE': image.select('B2')}
    ).rename('EVI')
    ndwi = image.normalizedDifference(['B3', 'B8']).rename('NDWI')
    ndre = image.normalizedDifference(['B8A', 'B5']).rename('NDRE')
    lai  = evi.multiply(3.618).exp().log().rename('LAI')
    bsi  = image.expression(
        '((B11 + B4) - (B8 + B2)) / ((B11 + B4) + (B8 + B2))',
        {'B11': image.select('B11'), 'B4': image.select('B4'),
         'B8': image.select('B8'),  'B2': image.select('B2')}
    ).rename('BSI')
    return image.addBands([ndvi, evi, ndwi, ndre, lai, bsi])
```

### 6.2.3 Weather Alert Rule Engine

**File:** `app/routers/weather.py`

```python
def _apply_rules(forecast: list[dict]) -> list[dict]:
    alerts = []
    for i, day in enumerate(forecast):
        if day['temp_max'] > 38:
            if i + 1 < len(forecast) and forecast[i+1]['temp_max'] > 38:
                alerts.append({'type': 'heatwave', 'severity': 'high',
                                'day': day['date']})
        if day['rain_mm'] > 25:
            alerts.append({'type': 'heavy_rain', 'severity': 'high',
                           'day': day['date']})
        if day['temp_min'] < 4:
            alerts.append({'type': 'frost', 'severity': 'high',
                           'day': day['date']})

    total_rain = sum(d['rain_mm'] for d in forecast)
    avg_temp   = sum(d['temp_avg'] for d in forecast) / len(forecast)
    if total_rain < 5 and avg_temp > 30:
        alerts.append({'type': 'drought', 'severity': 'medium'})

    for day in forecast:
        if day['wind_kmh'] > 40:
            alerts.append({'type': 'strong_wind', 'severity': 'medium',
                           'day': day['date']})
        if day.get('rain_probability', 0) > 60 and forecast.index(day) <= 1:
            alerts.append({'type': 'spray_delay', 'severity': 'low',
                           'day': day['date']})

    humid_streak = 0
    for day in forecast:
        if day['humidity'] > 85:
            humid_streak += 1
            if humid_streak >= 3:
                alerts.append({'type': 'fungal_risk', 'severity': 'low'})
                break
        else:
            humid_streak = 0

    return alerts
```

### 6.2.4 Planting Recommendation Scorer

**File:** `app/routers/weather.py`

```python
def _planting_recommendation(forecast, alerts, irrig_result=None):
    ideal_date = None
    suitability = 0.0
    for day in forecast:
        t = day['temp_avg']
        temp_score = max(0, 1 - abs(t - 25) / 15)

        if irrig_result and irrig_result.get('recommendation') == 'adequate':
            moisture_score = 0.9
        else:
            rain = day['rain_mm']
            moisture_score = min(1.0, rain / 10) if rain < 20 else 0.5

        day_alerts = [a for a in alerts if a.get('day') == day['date']
                      and a.get('severity') == 'high']
        risk_score = 1.0 if not day_alerts else 0.2

        suitability = temp_score * 0.4 + moisture_score * 0.4 + risk_score * 0.2
        if suitability > 0.7 and ideal_date is None:
            ideal_date = day['date']

    return {'ideal_date': ideal_date,
            'suitability_score': round(suitability, 2),
            'is_favorable': ideal_date is not None}
```

### 6.2.5 Crop Stress ML Inference

**File:** `app/ml/predictor.py`

```python
def predict_crop_stress(indices: dict) -> dict:
    bundle  = _load("crop_stress")
    X = np.array([[
        indices.get("ndvi",     0),
        indices.get("evi",      0),
        indices.get("ndwi",     0),
        indices.get("ndre",     0),
        indices.get("lai",      0),
        indices.get("ndvi_std", 0),
        indices.get("ndvi_min", 0),
        indices.get("ndvi_max", 0),
    ]])
    X_scaled = bundle["scaler"].transform(X)
    pred     = bundle["model"].predict(X_scaled)[0]
    probs    = bundle["model"].predict_proba(X_scaled)[0]
    classes  = bundle["classes"]
    return {
        "prediction":    classes[pred],
        "confidence":    round(float(probs[pred]), 4),
        "probabilities": {c: round(float(p), 4)
                          for c, p in zip(classes, probs)},
    }
```

### 6.2.6 JWT Authentication Middleware

**File:** `app/routers/auth.py`

```python
from fastapi.security import OAuth2PasswordBearer
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/auth/login")

def get_current_user(
    token: str = Depends(oauth2_scheme),
    db: Session = Depends(get_db),
) -> User:
    payload = decode_token(token)
    if not payload:
        raise HTTPException(status_code=401, detail="Invalid or expired token")
    user = db.query(User).filter(User.email == payload.get("sub")).first()
    if not user or not user.is_active:
        raise HTTPException(status_code=401, detail="User not found or inactive")
    return user
```

---

## 6.3 Hardware and Environment Specifications

### 6.3.1 Development Environment

| Component | Specification |
|-----------|--------------|
| OS | Ubuntu Linux (kernel 7.0.0-28-generic) |
| Python environment | conda `agrosense` (Python 3.11) |
| Key Python packages | FastAPI 0.111, SQLAlchemy 2.0, scikit-learn 1.4.2, XGBoost 2.0.3, earthengine-api 0.1.403, Rasterio 1.3.10, Shapely 2.0.4, ReportLab 4.2.5 |
| Flutter SDK | 3.44 (Dart 3.12) |
| Database | PostgreSQL 16 + PostGIS 3 (local instance) |
| GEE credentials | Service account at `secrets/gee-key.json`, project `agrosense-495406` |
| Run command | `conda run -n agrosense uvicorn app.main:app --port 8000` |

### 6.2.2 Coding Standards and Practices

The Virdexa codebase adheres to the following coding standards throughout all Python source files:

**Python Style:**
- PEP 8 style guide; maximum line length 120 characters (`flake8 --max-line-length=120`)
- Type annotations on all public functions (enforced by Pydantic on API boundaries)
- Descriptive snake_case names for functions and variables; CapWords for classes
- No magic numbers — constants defined as module-level variables (`MODELS_DIR`, `JWT_EXPIRY_HOURS = 24`, alert thresholds)

**FastAPI / API Design:**
- One router module per domain (`auth.py`, `farms.py`, `fields.py`, `imagery.py`, `ml.py`, `weather.py`, `predictions.py`)
- Pydantic schemas for all request bodies and response models — no raw dict returns
- HTTP status codes strictly observed: 200 OK, 201 Created, 204 No Content, 400 Bad Request, 401 Unauthorized, 404 Not Found, 422 Unprocessable Entity, 503 Service Unavailable
- Dependency injection for database session (`Depends(get_db)`) and current user (`Depends(get_current_user)`) — never passed as function parameters

**ML Code:**
- `@lru_cache(maxsize=None)` on `_load(name)` — no global variables for model state
- All predictor functions accept plain dict, return plain dict — no ORM objects in predictor module
- Feature vector assembly uses `.get()` with default 0 — never raises KeyError on missing indices

**Flutter / Dart:**
- Dart 3.12 null-safety enforced — no `!` operator on nullable values without null check
- Stateful widgets only for screens with user-input forms; StatelessWidget for display-only cards
- API service layer separated from UI widgets — no `http.get()` calls inside `build()` methods

**Comments policy:** Comments are written only where the *why* is non-obvious — algorithmic constraints, framework workarounds, or safety-critical invariants. The Urdu PDF pipeline comments explain why NotoNaskhArabic is mandatory (ReportLab GSUB/GPOS limitation). No inline comments describe what the code does — names do that.

**Version Control:**
- Semantic commit messages: `feat:`, `fix:`, `docs:`, `test:`, `refactor:`
- Each sprint delivered via commit on `main` branch
- No force-push; each commit represents a working, tested increment

### 6.2.3 Testing Strategies

Virdexa employs a four-level test strategy. The complete test case tables are documented in Chapter 6 (Testing). At the implementation level, the strategy was built into the architecture:

- **Unit tests** (`pytest`) — all pure functions testable without mocking; weather rule engine, ML predictors, security helpers are module-level functions with no side effects
- **Integration tests** (`FastAPI TestClient`) — API endpoints tested against a real test database; no mocked database responses
- **System tests** (`pytest + live GEE`) — GEE authentication and satellite fetch tested against real GEE API
- **UAT** — manual testing of Flutter and PyQt6 UIs against the live Cloud Run deployment

Test files are co-located in `tests/` directory: `test_weather.py` (34 tests), `test_ml_unit.py` (12 tests), `test_security.py` (8 tests), `test_anomaly.py` (6 tests), `test_api.py` (12 tests), `test_gee_auth.py` (1 system test).

### 6.3.2 Production Environment

| Component | Specification |
|-----------|--------------|
| Backend hosting | Google Cloud Run (us-central1) |
| Container | Docker (python:3.11-slim base image) |
| Database | Managed PostgreSQL 16 + PostGIS 3 (Cloud SQL) |
| Backend URL | `https://agrosense-api-278864526227.us-central1.run.app` |
| Scaling | Auto-scale 0–N instances; min-instances=1 for low cold-start latency |
| GEE auth | Service account (server-side only — not in client binary) |
| Weather API | Open-Meteo (no API key, free tier, zero cost) |
| Email | Gmail SMTP (app password, server-side only) |
| SSL | Google-managed TLS certificate |

### 6.3.3 Installation Procedures

**Local Development Setup:**

```bash
# 1. Clone repository
git clone https://github.com/alishahmeer/agrosense.git
cd agrosense

# 2. Create conda environment
conda create -n agrosense python=3.11 -y
conda activate agrosense
pip install -r requirements.txt

# 3. Install PostgreSQL 16 + PostGIS 3 (Ubuntu)
sudo apt install postgresql-16 postgresql-16-postgis-3
sudo systemctl start postgresql

# 4. Create database
sudo -u postgres psql -c "CREATE DATABASE agrosense;"
sudo -u postgres psql -d agrosense -c "CREATE EXTENSION postgis;"

# 5. Set environment variables
export DATABASE_URL="postgresql://postgres:password@localhost:5432/agrosense"
export SECRET_KEY="your-jwt-secret-key-32-chars-minimum"
export GEE_PROJECT="agrosense-495406"
export GEE_KEY_FILE="secrets/gee-key.json"
export GMAIL_USER="your@gmail.com"
export GMAIL_PASSWORD="your-app-password"

# 6. Run Alembic migrations
conda run -n agrosense alembic upgrade head

# 7. Start backend
conda run -n agrosense uvicorn app.main:app --reload --port 8000

# 8. Access API docs
# Open: http://localhost:8000/docs
```

**Flutter Mobile App Setup:**

```bash
cd flutter/
flutter pub get
# Configure API base URL in lib/utils/api_client.dart:
# static const String baseUrl = 'http://10.0.2.2:8000';  # Android emulator
# static const String baseUrl = 'http://localhost:8000';  # iOS simulator
flutter run  # or flutter build apk --release
```

**PyQt6 Desktop App Setup:**

```bash
conda activate agrosense
pip install PyQt6 reportlab arabic-reshaper python-bidi requests
python desktop/main.py
# Login screen appears; use same credentials as API
```

**Docker / Production Deployment:**

```bash
# Build Docker image
docker build -t agrosense:latest .

# Test locally
docker run -p 8000:8000 \
  -e DATABASE_URL="..." \
  -e SECRET_KEY="..." \
  agrosense:latest

# Deploy to Cloud Run (requires gcloud CLI authenticated)
gcloud run deploy agrosense-api \
  --image gcr.io/agrosense-495406/agrosense:latest \
  --region us-central1 \
  --platform managed \
  --allow-unauthenticated \
  --min-instances 1
```

### 6.3.4 API Routers Registered in app/main.py

| Prefix | File | Purpose |
|--------|------|---------|
| /auth | `app/routers/auth.py` | Login, register, JWT, profile |
| /farms | `app/routers/farms.py` | Farm CRUD |
| /fields | `app/routers/fields.py` | Field CRUD with PostGIS boundary |
| /predictions | `app/routers/predictions.py` | Legacy prediction history |
| /imagery | `app/routers/imagery.py` | Sentinel-2 GEE fetch |
| /ml | `app/routers/ml.py` | 5 ML model endpoints + PDF + email |
| /weather | `app/routers/weather.py` | Smart Farming: forecast + alerts + planting rec |
