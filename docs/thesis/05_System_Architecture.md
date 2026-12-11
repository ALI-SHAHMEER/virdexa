# Chapter 4: System Architecture & Design

## Document Map

| # | Document | Role |
|---|----------|------|
| 1 | [01_Introduction.md](01_Introduction.md) | Introduction |
| 2 | [02_Literature_Review.md](02_Literature_Review.md) | Literature Review |
| 3 | [03_SRS.md](03_SRS.md) | Software Requirements Specification |
| 4 | [04_PRD.md](04_PRD.md) | Product Requirements Document |
| **5** | **05_System_Architecture.md** | **← You are here** |
| 6 | [06_Implementation.md](06_Implementation.md) | Implementation & Tech Stack |
| 7 | [07_QA_Testing.md](07_QA_Testing.md) | Quality Assurance & Testing |
| 8 | [08_Conclusion.md](08_Conclusion.md) | Conclusion & Future Work |
| 9 | [09_API_Documentation.md](09_API_Documentation.md) | API Documentation |

---

## 4.1 Design Considerations

### 4.1.1 Assumptions

The following design assumptions were accepted as true at the start of system design. They represent constraints that, if violated, would require design revision.

**Table 13: Design Assumptions**

| ID | Assumption | Basis |
|----|------------|-------|
| DA-01 | Sentinel-2 Level-2A Surface Reflectance imagery via GEE covers all target field locations in Pakistan | GEE global coverage map confirms Sentinel-2 SR availability for South Asia |
| DA-02 | Google Earth Engine Python API authentication via service account JSON key is stable across Cloud Run container restarts | GEE documentation; `ee.Initialize()` with service account is the standard server-side auth pattern |
| DA-03 | Open-Meteo provides reliable 7-day forecast data for Pakistani geographic coordinates (lat 23–37°N, lon 60–77°E) | Open-Meteo coverage map; tested with multiple Pakistani field coordinates |
| DA-04 | PostgreSQL with PostGIS extension supports all spatial queries required (ST_Within, GEOMETRY Point/Polygon, SRID 4326) | PostGIS documentation; tested in development environment |
| DA-05 | NotoNaskhArabic font with arabic_reshaper + python-bidi pipeline produces correctly shaped Urdu text in ReportLab | Tested with 31 Urdu i18n keys; visually verified in generated PDF output |
| DA-06 | The Flutter 3.44 / Dart 3.12 SDK produces working APKs for Android API 21+ without native GIS or ML libraries | Flutter build verified; all ML inference is server-side |
| DA-07 | The 84-sample training dataset is representative of Pakistani crop stress conditions for the five major crop types | Collected from 28 diverse sites across Punjab and Sindh over 3 growing seasons |

### 4.1.2 Design Constraints

**Table 14: Design Constraints**

| ID | Constraint | Implication for Design |
|----|------------|----------------------|
| DC-01 | FastAPI (Python 3.11) is mandatory for the backend | All endpoints implemented as `async def` handlers; Pydantic schemas for all request/response models |
| DC-02 | GEE service account key must never be distributed to clients | All GEE calls made server-side in the `/imagery` router; client receives computed indices, never raw imagery |
| DC-03 | Mobile app must support Android API 21+ (Android 5.0) | No Kotlin-specific features; no modern Android APIs unavailable on API 21; Flutter handles cross-version rendering |
| DC-04 | Urdu PDF must use Naskh script (not Nastaliq) | NotoNaskhArabic selected over NotoNastaliqUrdu; arabic_reshaper produces Naskh presentation forms that ReportLab can render statically |
| DC-05 | ML models must be loadable within 3 seconds for first inference | lru_cache pattern: each .pkl loaded exactly once per process; subsequent calls are in-memory dictionary lookups |
| DC-06 | System must run on Google Cloud Run free tier for pilot scale | Docker image kept minimal (python:3.11-slim base); no GPU required; all inference is CPU-based |
| DC-07 | PostgreSQL Cloud SQL instance must be accessible from Cloud Run | Cloud SQL Auth Proxy used; connection string stored as `DATABASE_URL` environment variable |

### 4.1.3 System Environment

**Development Environment:**
- OS: Ubuntu Linux (kernel 7.0.0-28-generic)
- Python: conda environment `agrosense` (Python 3.11.9)
- Backend run: `conda run -n agrosense uvicorn app.main:app --reload --port 8000`
- Database: PostgreSQL 16 + PostGIS 3 (local instance, `localhost:5432`)
- GEE: Service account at `secrets/gee-key.json`, project `agrosense-495406`
- Flutter: SDK 3.44, Dart 3.12, target emulator Android API 30 + physical devices
- PyQt6: Installed in conda environment; run as `python desktop/main.py`

**Production Environment:**
- Backend: Google Cloud Run (us-central1 region), auto-scaling 0–N instances, min-instances=1
- Database: Cloud SQL PostgreSQL 16 + PostGIS 3 extension enabled
- Container: Docker image built from `python:3.11-slim`, pushed to Google Artifact Registry
- HTTPS: Google-managed TLS certificate on Cloud Run service URL
- GEE auth: Service account key injected as Cloud Run secret
- Weather: Open-Meteo (no API key; zero cost)
- Email: Gmail SMTP with app password injected as Cloud Run secret

### 4.1.4 Design Methodology

Virdexa was designed using the **Layered Architecture** pattern (also known as N-tier architecture): each architectural layer communicates only with the layer immediately adjacent to it, ensuring clean separation of concerns and independent testability.

The three layers are:
1. **Presentation Layer** (Flutter mobile + PyQt6 desktop) — responsible for user interaction, display logic, and API communication via HTTPS/JWT
2. **Business Logic Layer** (FastAPI backend on Cloud Run) — responsible for authentication, ML inference, GEE satellite pipeline, weather intelligence, and PDF generation
3. **Data Layer** (PostgreSQL + PostGIS on Cloud SQL) — responsible for persistence of users, farms, fields, vegetation indices, and predictions

Within the Business Logic Layer, the design follows the **Router-per-Feature** pattern: each domain concern (auth, farms, fields, imagery, ML, weather) is encapsulated in its own FastAPI router module with its own request/response schemas. Routers share the database session via dependency injection (`Depends(get_db)`) and the current user via `Depends(get_current_user)`. ML models are loaded via a shared singleton cache (`lru_cache` in `app/ml/predictor.py`), ensuring they are instantiated once and shared across all router instances.

The design was iteratively refined across 8 development sprints (documented in Chapter 3), with each sprint producing a working increment of the system.

---

## 4.2 System Architecture

Virdexa follows a **three-tier architecture**: data tier (satellite sources + PostgreSQL), logic tier (FastAPI backend on Cloud Run), and presentation tier (Flutter mobile + PyQt6 desktop).

```
┌─────────────────────────────────────────────────────────┐
│                    DATA SOURCES                          │
│  Sentinel-2 (10m, 5-day revisit, ESA Copernicus)         │
│  Landsat-8  (30m, 16-day revisit, USGS)                  │
│  Open-Meteo (7-day forecast, free, no API key)           │
└────────────────────────┬────────────────────────────────┘
                         │  GEE Python API
┌────────────────────────▼────────────────────────────────┐
│              GOOGLE EARTH ENGINE PIPELINE                │
│  • Field boundary polygon query (PostGIS → GEE)         │
│  • Sentinel-2 SR collection filter (12-month window)    │
│  • QA60 cloud masking + temporal compositing            │
│  • Spectral index computation (NDVI, EVI, NDWI,         │
│    NDRE, LAI, BSI)                                      │
└────────────────────────┬────────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────────┐
│          FASTAPI BACKEND — Google Cloud Run              │
│  ┌──────────────┐  ┌──────────────┐  ┌───────────────┐  │
│  │  REST API    │  │  ML Pipeline │  │  Weather      │  │
│  │  7 routers   │  │  5 models    │  │  Rule Engine  │  │
│  │  JWT auth    │  │  lru_cache   │  │  Alert rules  │  │
│  └──────┬───────┘  └──────┬───────┘  └───────┬───────┘  │
│         │                 │                  │           │
│  ┌──────▼─────────────────▼──────────────────▼───────┐  │
│  │          PostgreSQL 16 + PostGIS 3                │  │
│  │  Users • Farms • Fields • VegetationIndex         │  │
│  │  Predictions • (geometry SRID 4326)               │  │
│  └───────────────────────────────────────────────────┘  │
└───────────────┬─────────────────────┬───────────────────┘
                │  HTTPS / JWT        │  HTTPS / JWT
┌───────────────▼──────┐  ┌───────────▼──────────────────┐
│   FLUTTER MOBILE     │  │      PyQt6 DESKTOP           │
│   Android API 21+    │  │      Linux / Windows          │
│   iOS                │  │      English / Urdu           │
│   6 screens          │  │      7 pages                  │
│   PDF share sheet    │  │      PDF export (ReportLab)  │
└──────────────────────┘  └──────────────────────────────┘
```

---

## 4.3 Conceptual Design

The conceptual design of Virdexa describes the high-level data flow and the principal interactions between the system's major components, independent of implementation technology. The system can be conceptualized as a five-stage data pipeline:

**Figure 6: Conceptual Architecture — Data Flow Diagram**

```
┌─────────────────────────────────────────────────────────────────────────┐
│                        CONCEPTUAL DATA FLOW                              │
│                                                                          │
│   [Satellite]          [Weather]           [User Input]                  │
│   ESA Sentinel-2       Open-Meteo          Field GPS coords              │
│       │                    │                    │                        │
│       ▼                    ▼                    ▼                        │
│   ┌─────────────────────────────────────────────────┐                   │
│   │              DATA ACQUISITION LAYER             │                   │
│   │  GEE Pipeline: filter → cloud-mask → index      │                   │
│   │  Open-Meteo: 7-day forecast fetch               │                   │
│   └─────────────────────────┬───────────────────────┘                   │
│                             │                                            │
│                             ▼                                            │
│   ┌─────────────────────────────────────────────────┐                   │
│   │              INTELLIGENCE LAYER                  │                   │
│   │  ML Models: 5 classifiers/regressors             │                   │
│   │  Alert Engine: 7 rule evaluations                │                   │
│   │  Planting Scorer: composite formula              │                   │
│   └─────────────────────────┬───────────────────────┘                   │
│                             │                                            │
│                             ▼                                            │
│   ┌─────────────────────────────────────────────────┐                   │
│   │              PERSISTENCE LAYER                   │                   │
│   │  PostgreSQL + PostGIS: 5 tables, spatial indices │                   │
│   └─────────────────────────┬───────────────────────┘                   │
│                             │                                            │
│                             ▼                                            │
│   ┌─────────────────────────────────────────────────┐                   │
│   │              DELIVERY LAYER                      │                   │
│   │  REST API (21 endpoints) → JSON responses        │                   │
│   │  PDF generator → binary stream                   │                   │
│   │  Email dispatcher → SMTP                         │                   │
│   └─────────────────────────┬───────────────────────┘                   │
│                             │                                            │
│                             ▼                                            │
│   ┌──────────────────┐   ┌──────────────────────────┐                  │
│   │  Flutter Mobile  │   │    PyQt6 Desktop          │                  │
│   │  (Farmer)        │   │    (Agronomist, EN/UR)    │                  │
│   └──────────────────┘   └──────────────────────────┘                  │
└─────────────────────────────────────────────────────────────────────────┘
```

The conceptual design emphasizes three key properties:
- **Data does not flow backwards**: satellite pixels → indices → ML predictions → API response → client display. No client can inject data into the satellite or ML pipeline.
- **Intelligence is centralized**: all ML inference, alert rule evaluation, and planting scoring occur in the backend, not in the client. Clients are thin consumers of JSON.
- **Persistence is decoupled from intelligence**: the ML predictor reads from the VegetationIndex table but does not write to it; the imagery router writes the indices; the predictions router writes ML results. Each component has a single write responsibility.

---

## 4.4 Physical Design

The physical design maps the conceptual components to actual hardware and cloud infrastructure. Virdexa's physical architecture separates concerns across three physical tiers, as shown in the system architecture diagram (Section 4.2):

**Tier 1 — Client Devices:**
- Android smartphones (Android API 21+): run Flutter mobile app, communicate via HTTPS to Cloud Run
- Linux/Windows desktops and laptops: run PyQt6 desktop app, communicate via HTTPS to Cloud Run
- No computation occurs on client devices — all satellite processing, ML inference, and report generation is server-side

**Tier 2 — Google Cloud Run (Backend):**
- Docker container (`python:3.11-slim` base image, ~500MB compressed)
- FastAPI ASGI application served by Uvicorn
- 7 API router modules, ML predictor module, PDF generator, SMTP mailer
- Auto-scaling: scales to 0 on idle, scales to N on load (min-instances=1 for warm start)
- CPU-only inference: all 5 ML models run on Cloud Run's standard CPU (no GPU required)

**Tier 3 — Google Cloud SQL:**
- PostgreSQL 16 with PostGIS 3 extension
- Managed instance in us-central1, same region as Cloud Run (low-latency internal connection)
- Connection via Cloud SQL Auth Proxy; connection string injected as `DATABASE_URL` environment variable
- Automatic backups, point-in-time recovery provided by Cloud SQL managed service

**External APIs (stateless integration):**
- Google Earth Engine: contacted by backend only; returns computed index values, not imagery bytes
- Open-Meteo: contacted by backend only; returns 7-day JSON forecast
- Gmail SMTP: contacted by backend only; user email from JWT payload; no email addresses stored server-side beyond the users table

---

## 4.5 High Level Design

The high-level design decomposes Virdexa into functional modules and their relationships. Each module has a single clear responsibility and communicates with other modules through well-defined interfaces.

**Figure 7: High-Level Design — Virdexa Module Decomposition**

```
┌─────────────────────────────────────────────────────────────────────┐
│                        Virdexa Backend                             │
│                                                                      │
│  ┌───────────────┐  ┌──────────────┐  ┌──────────────────────────┐  │
│  │ AUTH MODULE   │  │ FARM MODULE  │  │ SATELLITE MODULE          │  │
│  │               │  │              │  │                           │  │
│  │ register()    │  │ create_farm()│  │ fetch_imagery()           │  │
│  │ login()       │  │ list_farms() │  │ _authenticate_gee()       │  │
│  │ get_profile() │  │ delete_farm()│  │ _compute_indices()        │  │
│  │ update_profile│  │ create_field()  │ _detect_anomaly()         │  │
│  │ hash_password │  │ list_fields()│  │                           │  │
│  │ verify_password  │ delete_field │  └──────────────────────────┘  │
│  │ create_token()│  └──────────────┘                                │
│  │ decode_token()│                                                   │
│  └───────────────┘                                                   │
│                                                                      │
│  ┌───────────────┐  ┌──────────────┐  ┌──────────────────────────┐  │
│  │ ML MODULE     │  │ WEATHER      │  │ REPORT MODULE             │  │
│  │               │  │ MODULE       │  │                           │  │
│  │ _load(name)   │  │              │  │ export_pdf()              │  │
│  │ predict_crop_ │  │ get_forecast()  │ _render_urdu_text()       │  │
│  │   stress()    │  │ _wmo_to_     │  │ send_alert()              │  │
│  │ predict_irrig.│  │   condition()│  │ _compose_email()          │  │
│  │ predict_yield()  │ _apply_rules()  │                           │  │
│  │ predict_soil()│  │ _planting_   │  └──────────────────────────┘  │
│  │ predict_vra() │  │   recommend()│                                │
│  └───────────────┘  └──────────────┘                                │
│                                                                      │
│  ┌────────────────────────────────────────────────────────────────┐  │
│  │                    DATABASE MODULE                              │  │
│  │  User | Farm | Field | VegetationIndex | Prediction            │  │
│  │  get_db() dependency | SQLAlchemy ORM | Alembic migrations     │  │
│  └────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
```

**Module Interface Summary:**
- Auth Module → Database Module: reads/writes User records; creates/validates JWT tokens
- Farm Module → Database Module: CRUD operations on Farm and Field records (scoped to `user_id`)
- Satellite Module → GEE API: sends field geometry; receives spectral index values
- Satellite Module → Database Module: writes VegetationIndex records; reads Field geometry
- ML Module → Database Module: reads VegetationIndex records for feature vector assembly
- ML Module → Model Files: loads `.pkl` bundles via `lru_cache`-backed `_load()` function
- Weather Module → Open-Meteo API: sends lat/lon; receives 7-day JSON forecast
- Weather Module → ML Module: calls `predict_irrigation()` for planting scorer moisture input
- Report Module → ML Module: reads latest predictions for PDF content
- Report Module → Gmail SMTP: sends composed email with ML alert content

---

## 4.6 Low Level Design

The low-level design specifies the internal design of critical modules, showing function-level decomposition and data structure choices.

**Figure 8: Low-Level Design — FastAPI Router and ML Predictor Interaction**

```
HTTP Request: GET /ml/full-analysis/{field_id}
                    │
                    ▼
          FastAPI Dependency Graph:
          ┌─────────────────────────────┐
          │  token → decode_token()     │
          │  user_id → get_current_user()│
          │  db → get_db()              │
          └─────────┬───────────────────┘
                    │
                    ▼
          ml_router.full_analysis(field_id, user, db):
          │
          ├── 1. db.query(Field).filter(
          │         Field.id == field_id,
          │         Field.farm.has(user_id=user.id)
          │       ).first()
          │       → raises 404 if not found or not owned
          │
          ├── 2. db.query(VegetationIndex)
          │         .filter_by(field_id=field_id)
          │         .order_by(desc(analysis_date))
          │         .first()
          │       → raises 404 if no imagery analyzed yet
          │
          ├── 3. indices = {
          │         "ndvi": vi.ndvi, "evi": vi.evi,
          │         "ndwi": vi.ndwi, "ndre": vi.ndre,
          │         "lai": vi.lai, "bsi": vi.bsi,
          │         "ndvi_std": vi.ndvi_std,
          │         "ndvi_min": vi.ndvi_min,
          │         "ndvi_max": vi.ndvi_max
          │       }
          │
          ├── 4. predictor.predict_crop_stress(indices)
          │       → bundle = _load("crop_stress")  [lru_cache]
          │       → X = np.array([[ndvi, evi, ndwi, ndre, lai, ndvi_std, ndvi_min, ndvi_max]])
          │       → X_scaled = bundle["scaler"].transform(X)
          │       → pred = bundle["model"].predict(X_scaled)[0]
          │       → probs = bundle["model"].predict_proba(X_scaled)[0]
          │       → return {"prediction": class, "confidence": float, "probabilities": dict}
          │
          ├── 5. predictor.predict_irrigation(indices) [XGBoost]
          ├── 6. predictor.predict_yield(indices, crop_type) [RF regressor]
          ├── 7. predictor.predict_soil(indices) [GBR, 3 outputs]
          ├── 8. predictor.predict_vra_zone(indices) [RF, 3 zones]
          │
          └── 9. return JSONResponse({
                    "field_id": ...,
                    "crop_stress": ...,
                    "irrigation": ...,
                    "yield": ...,
                    "soil": ...,
                    "vra_zones": ...
                  })
```

**ML Predictor Internal Design (`app/ml/predictor.py`):**

Each `.pkl` bundle is a Python dict with three keys:
- `"model"`: the trained scikit-learn or XGBoost estimator
- `"scaler"`: the fitted `StandardScaler` used for feature normalization
- `"classes"`: list of class label strings (for classifiers only)

The `_load(name)` function is decorated with `@lru_cache(maxsize=None)`, making it a singleton per model name per process. This means:
- First call to `_load("crop_stress")`: reads `models/crop_stress.pkl` from disk (~200ms for RF with 100 estimators)
- All subsequent calls: returns the cached dict from memory (~1μs)
- Process restart: cache cleared, models reloaded on first request

**Weather Module Internal Design (`app/routers/weather.py`):**

The three module-level functions are designed to be independently unit-testable (no database, no HTTP dependencies):
- `_wmo_to_condition(code: int) → str`: maps WMO weather code to condition string
- `_apply_rules(forecast: list[dict]) → list[dict]`: evaluates 7 alert rules, returns alert list
- `_planting_recommendation(forecast, alerts, irrig_result=None) → dict`: computes composite score

These functions accept plain Python dicts and return plain Python dicts, enabling direct unit testing without mocking (`test_weather.py`, 34 test cases).

---

## 4.7 Database Design

### 5.2.1 Entity-Relationship Overview

```
User ──< Farm ──< Field ──< VegetationIndex
                   │
                   └──< Prediction
```

- One User owns many Farms
- One Farm contains many Fields
- One Field has many VegetationIndex records (one per satellite fetch)
- One Field has many Predictions (one per ML inference run)

### 5.2.2 Table Schemas

**users**

| Column | Type | Constraints |
|--------|------|-------------|
| id | UUID | PK, default gen_random_uuid() |
| name | VARCHAR(100) | NOT NULL |
| email | VARCHAR(255) | NOT NULL, UNIQUE |
| password | VARCHAR(255) | NOT NULL (bcrypt hash) |
| role | VARCHAR(50) | DEFAULT 'farmer' |
| is_active | BOOLEAN | DEFAULT TRUE |
| created_at | TIMESTAMP | DEFAULT now() |

**farms**

| Column | Type | Constraints |
|--------|------|-------------|
| id | UUID | PK |
| user_id | UUID | FK → users.id, ON DELETE CASCADE |
| name | VARCHAR(200) | NOT NULL |
| area_ha | FLOAT | nullable |
| district | VARCHAR(100) | nullable |
| province | VARCHAR(100) | nullable |
| location_geom | GEOMETRY(Point, 4326) | nullable (PostGIS) |
| created_at | TIMESTAMP | DEFAULT now() |

**fields**

| Column | Type | Constraints |
|--------|------|-------------|
| id | UUID | PK |
| farm_id | UUID | FK → farms.id, ON DELETE CASCADE |
| name | VARCHAR(200) | NOT NULL |
| crop_type | VARCHAR(100) | nullable |
| area_ha | FLOAT | nullable |
| boundary_geom | GEOMETRY(Polygon, 4326) | nullable (PostGIS) |
| latitude | FLOAT | nullable |
| longitude | FLOAT | nullable |
| created_at | TIMESTAMP | DEFAULT now() |

**vegetation_indices**

| Column | Type | Constraints |
|--------|------|-------------|
| id | UUID | PK |
| field_id | UUID | FK → fields.id, ON DELETE CASCADE |
| ndvi | FLOAT | |
| evi | FLOAT | |
| ndwi | FLOAT | |
| ndre | FLOAT | |
| lai | FLOAT | |
| bsi | FLOAT | |
| ndvi_std | FLOAT | nullable |
| ndvi_min | FLOAT | nullable |
| ndvi_max | FLOAT | nullable |
| analysis_date | TIMESTAMP | DEFAULT now() |
| season | VARCHAR(50) | nullable |

**predictions**

| Column | Type | Constraints |
|--------|------|-------------|
| id | UUID | PK |
| field_id | UUID | FK → fields.id, ON DELETE CASCADE |
| model_type | VARCHAR(50) | e.g. 'crop_stress', 'irrigation' |
| prediction | VARCHAR(200) | |
| confidence | FLOAT | nullable |
| details | JSONB | nullable (full model output) |
| created_at | TIMESTAMP | DEFAULT now() |

---

## 5.3 Behavioral Models

### 5.3.1 Sequence Diagram — JWT Authentication

```
Client          FastAPI /auth       Database (users)
  │                   │                   │
  │── POST /auth/register ──────────────>│
  │   {name, email, password}            │
  │                   │── hash password  │
  │                   │── INSERT user ──>│
  │                   │<── user row ─────│
  │<── 201 {id, email} ─────────────────│
  │                   │                   │
  │── POST /auth/login ─────────────────>│
  │   {username=email, password}          │
  │                   │── SELECT user ──>│
  │                   │<── user row ─────│
  │                   │── verify bcrypt  │
  │                   │── create JWT     │
  │<── 200 {access_token, token_type} ──│
  │                   │                   │
  │── GET /farms (Bearer token) ────────>│
  │                   │── decode JWT     │
  │                   │── get_current_user
  │<── 200 [farms list] ────────────────│
```

### 5.3.2 Sequence Diagram — Satellite Fetch + ML Inference

```
Flutter App     FastAPI /imagery    GEE Pipeline    ML Predictor    Database
     │                 │                 │               │              │
     │── POST /imagery/{field_id} ──────>│               │              │
     │                 │── get field ──────────────────────────────────>│
     │                 │<── field (lat/lon/boundary) ───────────────────│
     │                 │── authenticate GEE ─────────>│               │
     │                 │── query Sentinel-2 ──────────>│               │
     │                 │── apply QA60 cloud mask ──────>│               │
     │                 │── compute NDVI,EVI,NDWI,       │               │
     │                 │   NDRE,LAI,BSI ───────────────>│               │
     │                 │<── indices dict ────────────────│               │
     │                 │── INSERT VegetationIndex ─────────────────────>│
     │                 │── predict_crop_stress(indices)──>│              │
     │                 │── predict_irrigation(indices) ──>│              │
     │                 │── predict_yield(indices) ────────>│             │
     │                 │── predict_soil(indices) ──────────>│            │
     │                 │── predict_vra_zone(indices) ──────>│            │
     │                 │<── all results ──────────────────────│          │
     │                 │── INSERT Prediction rows ─────────────────────>│
     │<── 200 {indices, ml_results} ────────────────────────────────────│
```

### 5.3.3 Sequence Diagram — Smart Farming Weather Request

```
Client          FastAPI /weather     Open-Meteo      ML Predictor    Database
  │                   │                  │               │              │
  │── GET /weather/smart-farming/{fid} >│               │              │
  │                   │── get field ──────────────────────────────────>│
  │                   │<── field (lat/lon) ────────────────────────────│
  │                   │── GET forecast ──>│               │              │
  │                   │   (7-day, hourly  │               │              │
  │                   │    humidity)      │               │              │
  │                   │<── raw forecast ──│               │              │
  │                   │── _wmo_to_condition() per day                    │
  │                   │── _apply_rules(forecast)                         │
  │                   │── get latest VegetationIndex ─────────────────>│
  │                   │<── indices (or None) ──────────────────────────│
  │                   │── predict_irrigation(indices) ──>│              │
  │                   │<── irrig_result ─────────────────│              │
  │                   │── _planting_recommendation(                      │
  │                   │     forecast, alerts, irrig)                     │
  │<── 200 {forecast, alerts, planting_rec, ml_summary} ────────────────│
```

---

## 5.4 UI/UX Wireframes

### 5.4.1 Flutter — Login Screen

```
┌─────────────────────────────┐
│         Virdexa           │
│   Satellite Crop Intel      │
│                             │
│  ┌───────────────────────┐  │
│  │  Email                │  │
│  └───────────────────────┘  │
│  ┌───────────────────────┐  │
│  │  Password             │  │
│  └───────────────────────┘  │
│                             │
│  ┌───────────────────────┐  │
│  │       LOG IN          │  │
│  └───────────────────────┘  │
│                             │
│    Don't have an account?   │
│         Register            │
└─────────────────────────────┘
```

### 5.4.2 Flutter — ML Results Screen

```
┌─────────────────────────────┐
│  < Field: Wheat Plot A      │
│                             │
│  ┌─────────┐  ┌──────────┐  │
│  │CROP     │  │IRRIGATION│  │
│  │Healthy  │  │Adequate  │  │
│  │94% conf │  │75% conf  │  │
│  └─────────┘  └──────────┘  │
│  ┌─────────┐  ┌──────────┐  │
│  │YIELD    │  │SOIL pH   │  │
│  │3.2 t/ha │  │6.8       │  │
│  │82% ready│  │Sal: 1.2  │  │
│  └─────────┘  └──────────┘  │
│  ┌───────────────────────┐  │
│  │VRA ZONES: Medium      │  │
│  └───────────────────────┘  │
│                             │
│  [ Export PDF Report ]      │
└─────────────────────────────┘
```

### 5.4.3 Flutter — Smart Farming Screen

```
┌─────────────────────────────┐
│  Smart Farming — Wheat A    │
│                             │
│  ALERTS (2)                 │
│  [HIGH] Heatwave — Mon-Tue  │
│  [MED]  Drought risk        │
│                             │
│  7-DAY FORECAST             │
│  Mon  38 / 26  Clear  0mm   │
│  Tue  39 / 27  Clear  0mm   │
│  Wed  35 / 24  Cloud  2mm   │
│  Thu  32 / 22  Cloud  5mm   │
│  Fri  30 / 20  Rain  15mm   │
│                             │
│  PLANTING RECOMMENDATION    │
│  Ideal date: Thursday       │
│  Score: 0.74  [Favorable]   │
│                             │
│  ML SUMMARY                 │
│  Crop: Healthy  Irr: OK     │
└─────────────────────────────┘
```

### 5.4.4 PyQt6 Desktop — Dashboard (EN)

```
┌────────────────────────────────────────────────────┐
│ Virdexa  [Farm v]  [Field v]  [Refresh]  [EN|UR] │
├──────────┬─────────────────────────────────────────┤
│ Dashboard│  VEGETATION INDICES                      │
│ Farms    │  ┌──────┐ ┌──────┐ ┌──────┐ ┌──────┐   │
│ Imagery  │  │NDVI  │ │EVI   │ │NDWI  │ │NDRE  │   │
│ Analytics│  │ 0.65 │ │ 0.48 │ │ 0.12 │ │ 0.38 │   │
│ Map      │  └──────┘ └──────┘ └──────┘ └──────┘   │
│ Bands    │  ┌──────┐ ┌──────┐                      │
│ Smart    │  │LAI   │ │BSI   │                      │
│          │  │ 2.1  │ │-0.15 │                      │
│          │  └──────┘ └──────┘                      │
│          │                                          │
│          │  SOIL HEALTH          IRRIGATION         │
│          │  pH: 6.8              Status: Adequate   │
│          │  Sal: 1.2 dS/m       Water: 12mm         │
│          │  OM: 1.8%                                │
│          │                                          │
│          │  NDVI TREND (90 days)                    │
│          │  0.8 |      .---.                        │
│          │  0.6 |  .--'     '---                    │
│          │  0.4 |--'                                │
│          │      +---------------------------        │
└──────────┴─────────────────────────────────────────┘
```

## 4.8 UML Diagrams

### 4.8.1 Class Diagram — Core Domain Model

**Figure 9: UML Class Diagram — Core Domain Model**

```
┌──────────────────────────────┐
│           User               │
├──────────────────────────────┤
│ + id: UUID                   │
│ + name: str                  │
│ + email: str                 │
│ + password: str (bcrypt)     │
│ + role: str                  │
│ + is_active: bool            │
│ + created_at: datetime       │
├──────────────────────────────┤
│ + get_farms() → List[Farm]   │
└──────────────────────────────┘
                 │ 1
                 │ owns
                 │ *
┌──────────────────────────────┐
│           Farm               │
├──────────────────────────────┤
│ + id: UUID                   │
│ + user_id: UUID (FK)         │
│ + name: str                  │
│ + area_ha: float             │
│ + district: str              │
│ + province: str              │
│ + location_geom: Point(4326) │
│ + created_at: datetime       │
├──────────────────────────────┤
│ + get_fields() → List[Field] │
└──────────────────────────────┘
                 │ 1
                 │ contains
                 │ *
┌──────────────────────────────┐        ┌────────────────────────────┐
│          Field               │        │      VegetationIndex       │
├──────────────────────────────┤        ├────────────────────────────┤
│ + id: UUID                   │1      *│ + id: UUID                 │
│ + farm_id: UUID (FK)         ├────────┤ + field_id: UUID (FK)      │
│ + name: str                  │        │ + ndvi: float              │
│ + crop_type: str             │        │ + evi: float               │
│ + area_ha: float             │        │ + ndwi: float              │
│ + boundary_geom: Polygon     │        │ + ndre: float              │
│ + latitude: float            │        │ + lai: float               │
│ + longitude: float           │        │ + bsi: float               │
│ + created_at: datetime       │        │ + ndvi_std: float          │
├──────────────────────────────┤        │ + ndvi_min: float          │
│ + get_latest_vi()            │        │ + ndvi_max: float          │
│ + get_predictions()          │        │ + analysis_date: datetime  │
└──────────────────────────────┘        │ + season: str              │
                 │ 1                    └────────────────────────────┘
                 │ has
                 │ *
┌──────────────────────────────┐
│        Prediction            │
├──────────────────────────────┤
│ + id: UUID                   │
│ + field_id: UUID (FK)        │
│ + model_type: str            │
│ + prediction: str            │
│ + confidence: float          │
│ + details: JSONB             │
│ + created_at: datetime       │
└──────────────────────────────┘
```

### 4.8.2 Activity Diagram — Satellite Analysis Workflow

**Figure 10: Activity Diagram — Satellite Analysis Workflow**

```
Start
  │
  ▼
[User selects field and taps Analyze]
  │
  ▼
[Flutter POST /imagery/{field_id} with Bearer token]
  │
  ▼
[FastAPI: Validate JWT → get_current_user]
  │
  ├── JWT invalid ──────────────────────────────> [Return 401 Unauthorized] ──> End
  │
  ▼
[FastAPI: Query Field by field_id and user_id]
  │
  ├── Field not found / not owned ─────────────> [Return 404 Not Found] ──> End
  │
  ▼
[FastAPI: Authenticate GEE service account]
  │
  ├── GEE auth failure ────────────────────────> [Return 503 Service Unavailable] ──> End
  │
  ▼
[GEE: Filter Sentinel-2 SR collection by field polygon and 12-month window]
  │
  ▼
[GEE: Apply QA60 cloud mask (Bit 10 + Bit 11)]
  │
  ▼
[GEE: Compute 6 spectral indices (NDVI, EVI, NDWI, NDRE, LAI, BSI)]
  │
  ▼
[GEE: Compute NDVI statistics (std, min, max) via temporal composite]
  │
  ▼
[FastAPI: INSERT VegetationIndex record to PostgreSQL]
  │
  ▼
[FastAPI: Check for historical NDVI baseline (previous VI records)]
  │
  ├── Baseline exists ──> [Compute NDVI deviation % → set anomaly severity]
  │
  ├── No baseline ─────> [anomaly = null]
  │
  ▼
[FastAPI: Return {indices, anomaly} JSON response 200]
  │
  ▼
[Flutter: Display results in ML Results screen]
  │
  ▼
End
```

### 4.8.3 Sequence Diagram — JWT Authentication

```
┌────────────────────────────────────────────────────┐
│ Virdexa  [Farm v]  [Field v]  [Refresh]  [EN|UR] │
├──────────┬─────────────────────────────────────────┤
│ Dashboard│  HEALTH DISTRIBUTION                     │
│ Farms    │                                          │
│ Imagery  │  Healthy  ████████████████  67%          │
│ Analytics│  Stressed ██████           25%           │
│ Map      │  Diseased ██               8%            │
│ Bands    │                                          │
│ Smart    │  INDEX SNAPSHOT                          │
│          │  ┌────────────┐  ┌────────────┐          │
│          │  │ NDVI: 0.65 │  │ EVI: 0.48  │          │
│          │  │ [========] │  │ [=======]  │          │
│          │  └────────────┘  └────────────┘          │
│          │  ┌────────────┐  ┌────────────┐          │
│          │  │ NDWI: 0.12 │  │ NDRE: 0.38 │          │
│          │  │ [===]      │  │ [======]   │          │
│          │  └────────────┘  └────────────┘          │
│          │                                          │
│          │  ANOMALY ALERTS                          │
│          │  [WATCH] NDVI -11.2% below baseline      │
└──────────┴─────────────────────────────────────────┘
```
