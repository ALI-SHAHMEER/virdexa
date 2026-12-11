# Chapter 3: Requirement Specification

## Document Map

| # | Document | Role |
|---|----------|------|
| 0 | [00_Cover_Page.md](00_Cover_Page.md) | Cover, Preface, Abstract, ToC |
| 1 | [01_Introduction.md](01_Introduction.md) | Introduction |
| 2 | [02_Literature_Review.md](02_Literature_Review.md) | Literature Review |
| **3** | **03_SRS.md** | **← You are here** |
| 4 | [04_PRD.md](04_PRD.md) | Product Requirements Document |
| 5 | [05_System_Architecture.md](05_System_Architecture.md) | System Design |
| 6 | [06_Implementation.md](06_Implementation.md) | System Implementation |
| 7 | [07_QA_Testing.md](07_QA_Testing.md) | System Testing & Evaluation |
| 8 | [08_Conclusion.md](08_Conclusion.md) | Conclusion |
| 9 | [09_API_Documentation.md](09_API_Documentation.md) | API Documentation (Appendix A) |

> Standard: Adapted from IEEE 830-1998 Software Requirements Specification

---

## 3.1 Proposed System

Virdexa is an AI-powered satellite crop intelligence platform that addresses the precise gap identified in the literature review: no existing system simultaneously provides on-demand Google Earth Engine satellite processing, five concurrent ML model inferences, a weather-aware planting recommendation engine, bilingual Urdu support, and an open REST API — all calibrated for Pakistani agricultural conditions and deployable to smallholder farmers via a mobile phone.

### 3.1.1 What Virdexa Proposes to Solve

Pakistan's 6.8 million smallholder farm households currently receive agronomic guidance infrequently and at high cost. A farmer managing wheat in rural Punjab cannot afford Climate FieldView's $600/year subscription, cannot read the English-only interface even if subsidized, and has no way to trigger satellite analysis on demand for their specific field. Virdexa solves each of these barriers:

- **Cost barrier:** The platform is free-to-use. Sentinel-2 imagery via Google Earth Engine is zero-cost. Weather data from Open-Meteo requires no API key. Google Cloud Run operates on a free tier sufficient for pilot-scale usage.
- **Language barrier:** All desktop UI labels, ML result displays, and PDF reports are available in both English and Urdu with correct Naskh Arabic script rendering.
- **Accessibility barrier:** The Flutter mobile app runs on any Android phone with API 21+ (Android 5.0, 2014 and above) — covering the vast majority of smartphones in rural Pakistan.
- **Data barrier:** ML models are trained on 84 real Sentinel-2 observations from 28 Pakistani field sites across three growing seasons, with yield calibration against Pakistan Bureau of Statistics 2024 provincial averages for the five major crops.

### 3.1.2 What is Novel in Virdexa

The novelty of Virdexa relative to existing systems lies in three specific technical contributions:

**1. Five-model simultaneous inference pipeline.** A single call to `/ml/full-analysis/{field_id}` runs all five ML models (crop stress, irrigation, yield, soil health, VRA zones) in under 1 second using a `lru_cache`-backed model loader that loads each `.pkl` file exactly once per process. No existing open platform provides simultaneous multi-model inference from a single satellite observation.

**2. Composite planting suitability scorer.** The `/weather/smart-farming/{field_id}` endpoint combines a 7-day Open-Meteo forecast with 7 domain-specific alert rules and a three-factor composite scoring function (temperature fitness × 0.4 + soil moisture fitness × 0.4 + alert risk × 0.2) to return an ideal planting date and suitability score. This closes the full sensing-to-recommendation loop in a single API call.

**3. Urdu PDF generation with Naskh shaping.** Virdexa generates bilingual PDF crop health reports with correctly shaped Urdu Naskh text using the `arabic_reshaper` + `python-bidi` + `ReportLab` pipeline — a non-trivial engineering challenge that required solving ReportLab's inability to perform OpenType GSUB/GPOS shaping. This is, to our knowledge, the first open-source implementation of Urdu-language agronomic PDF reports.

---

## 3.2 Team Structure

Virdexa was developed as a solo Final Year Project by Ali Shahmeer (BSE-22F-010, Batch 22 Fall, SMIU) under the supervision of Basit Hassan Qureshi. The project follows a **Chief Programmer Team** structure adapted for a single-developer project: the developer is responsible for all technical decisions, implementation, and testing, while the supervisor provides architectural guidance, milestone reviews, and evaluation.

### 3.2.1 Team Roles and Responsibilities

**Table 5: Team Structure and Roles**

| Role | Name | Responsibilities |
|------|------|-----------------|
| Project Lead / Chief Programmer | Ali Shahmeer (BSE-22F-010) | Full-stack development: FastAPI backend, GEE pipeline, ML training, Flutter mobile, PyQt6 desktop, Docker deployment, testing |
| Project Supervisor | Basit Hassan Qureshi | Technical guidance, sprint review, evaluation, thesis feedback |

### 3.2.2 Development Approach

Since this is a solo project, the Chief Programmer model was adapted: all architectural decisions were made by the developer and reviewed with the supervisor at sprint boundaries. Sprint reviews were held at the completion of each major feature sprint (approximately bi-weekly) and corresponded to the submission deadlines specified in the FYP guideline:

| FYP Submission Week | Sprint Completed | Deliverable Reviewed |
|--------------------|-----------------|---------------------|
| Week 2 | Sprint 1 | Backend skeleton, JWT auth, Farm/Field CRUD |
| Week 3 | Sprint 2 | GEE satellite pipeline |
| Week 5 | Sprint 3 | 5 ML models trained and deployed |
| Week 5 | Sprint 4 | PyQt6 desktop application |
| Week 8 | Sprint 5 | Smart Farming weather module |
| Week 8 | Sprint 6 | Flutter mobile application |
| Week 8 | Sprint 7 | Cloud Run deployment |
| Week 8 | Sprint 8 | HCI audit, bilingual fixes, anomaly detection |

---

## 3.3 Work Breakdown Structure

The Work Breakdown Structure (WBS) decomposes the Virdexa project into hierarchical levels of deliverables. Level 1 represents the major phases; Level 2 represents the deliverables within each phase; Level 3 represents the specific implementation tasks.

**Figure 16: Virdexa Work Breakdown Structure**

```
Virdexa Final Year Project
│
├── 1. Requirements & Design
│   ├── 1.1 Requirements Gathering
│   │   ├── 1.1.1 Stakeholder interviews (farmer/agronomist needs)
│   │   ├── 1.1.2 Literature review of existing platforms
│   │   └── 1.1.3 Functional & non-functional requirements specification
│   ├── 1.2 System Architecture Design
│   │   ├── 1.2.1 Three-tier architecture definition
│   │   ├── 1.2.2 Database schema design (ERD)
│   │   └── 1.2.3 API endpoint design
│   └── 1.3 ML Dataset Planning
│       ├── 1.3.1 Field site selection (28 sites, Punjab/Sindh)
│       ├── 1.3.2 Season schedule (Kharif 2023, Rabi 2023-24, Kharif 2024)
│       └── 1.3.3 Feature vector definition
│
├── 2. Backend Development
│   ├── 2.1 FastAPI Application
│   │   ├── 2.1.1 Project structure, dependencies, Conda environment
│   │   ├── 2.1.2 JWT authentication router (/auth)
│   │   ├── 2.1.3 Farm and Field CRUD routers (/farms, /fields)
│   │   └── 2.1.4 Predictions history router (/predictions)
│   ├── 2.2 GEE Satellite Pipeline
│   │   ├── 2.2.1 GEE service account authentication
│   │   ├── 2.2.2 Sentinel-2 SR collection filter + QA60 cloud mask
│   │   └── 2.2.3 Spectral index computation (NDVI, EVI, NDWI, NDRE, LAI, BSI)
│   └── 2.3 Database
│       ├── 2.3.1 PostgreSQL + PostGIS installation and configuration
│       ├── 2.3.2 SQLAlchemy models (User, Farm, Field, VegetationIndex, Prediction)
│       └── 2.3.3 Alembic migrations
│
├── 3. Machine Learning
│   ├── 3.1 Data Collection & Preprocessing
│   │   ├── 3.1.1 84-sample dataset assembly (28 sites, 3 seasons)
│   │   ├── 3.1.2 Feature engineering (NDVI_std, NDVI_min, NDVI_max)
│   │   └── 3.1.3 Stratified 80/20 train/test split
│   ├── 3.2 Model Training
│   │   ├── 3.2.1 Crop stress classifier (RF, XGBoost, GBR, SVM, k-NN grid search)
│   │   ├── 3.2.2 Irrigation recommendation (XGBoost, 4 classes)
│   │   ├── 3.2.3 Yield prediction (RF regressor, PBS 2024 calibration)
│   │   ├── 3.2.4 Soil health assessment (GBR, 3 outputs)
│   │   └── 3.2.5 VRA zone classification (RF, 3 zones)
│   └── 3.3 Model Deployment
│       ├── 3.3.1 joblib serialization → .pkl files
│       ├── 3.3.2 lru_cache loader (app/ml/predictor.py)
│       └── 3.3.3 ML inference API endpoints (/ml/*)
│
├── 4. Desktop Application (PyQt6)
│   ├── 4.1 Application Architecture
│   │   ├── 4.1.1 MainWindow, sidebar navigation, 7 pages
│   │   └── 4.1.2 JWT-authenticated API client
│   ├── 4.2 Bilingual Support
│   │   ├── 4.2.1 EN/UR i18n dictionary (31 keys)
│   │   ├── 4.2.2 Language switcher (runtime toggle)
│   │   └── 4.2.3 RTL layout for Urdu
│   └── 4.3 PDF Export
│       ├── 4.3.1 ReportLab PDF generation
│       ├── 4.3.2 arabic_reshaper + python-bidi Urdu pipeline
│       └── 4.3.3 NotoNaskhArabic font embedding
│
├── 5. Mobile Application (Flutter)
│   ├── 5.1 Screen Implementation (6 screens)
│   │   ├── 5.1.1 Login / Register screens
│   │   ├── 5.1.2 Dashboard screen (NDVI trend, stat cards)
│   │   ├── 5.1.3 Farms/Fields management screens
│   │   ├── 5.1.4 ML results / imagery screen
│   │   ├── 5.1.5 Smart Farming screen (weather + planting)
│   │   └── 5.1.6 Profile screen
│   └── 5.2 API Integration
│       ├── 5.2.1 JWT token management
│       ├── 5.2.2 API service layer (Dart HTTP client)
│       └── 5.2.3 PDF export via share sheet
│
├── 6. Smart Farming Module
│   ├── 6.1 Open-Meteo Integration
│   │   ├── 6.1.1 7-day forecast fetch (lat/lon coordinates)
│   │   └── 6.1.2 WMO code → condition mapping
│   ├── 6.2 Alert Rule Engine
│   │   └── 6.2.1 7 alert rules (heatwave, rain, frost, drought, wind, spray, fungal)
│   └── 6.3 Planting Scorer
│       └── 6.3.1 Composite score: temp×0.4 + moisture×0.4 + risk×0.2
│
├── 7. Deployment
│   ├── 7.1 Docker
│   │   ├── 7.1.1 Dockerfile (python:3.11-slim)
│   │   └── 7.1.2 docker-compose for local dev
│   ├── 7.2 Google Cloud
│   │   ├── 7.2.1 Cloud SQL (PostgreSQL + PostGIS)
│   │   ├── 7.2.2 Cloud Run service deployment
│   │   └── 7.2.3 GCP service account and secrets management
│   └── 7.3 CI/CD
│       └── 7.3.1 Manual deployment via gcloud CLI
│
└── 8. Testing & Documentation
    ├── 8.1 Unit Tests
    │   └── 8.1.1 pytest suites (weather, ML, security, anomaly, i18n)
    ├── 8.2 Integration Tests
    │   └── 8.2.1 FastAPI TestClient API tests
    ├── 8.3 System Tests
    │   └── 8.3.1 GEE authentication test
    └── 8.4 Documentation
        ├── 8.4.1 IEEE paper (docs/agrosense_ieee.tex)
        └── 8.4.2 FYP thesis report (docs/thesis/)
```

---

## 3.4 Gantt Chart

The following table maps each sprint to its calendar weeks and key deliverables. The project ran from September 2023 (Sprint 1) through May 2026 (Sprint 8 + documentation).

**Figure 17: Virdexa Gantt Chart — 8-Sprint Development Schedule**

```
Sprint / Task                     | W1 | W2 | W3 | W4 | W5 | W6 | W7 | W8 | W9 |W10 |W11 |W12 |
──────────────────────────────────┼────┼────┼────┼────┼────┼────┼────┼────┼────┼────┼────┼────┤
Sprint 1: Backend + Auth          | ██ | ██ |    |    |    |    |    |    |    |    |    |    |
  FastAPI project setup           | ██ |    |    |    |    |    |    |    |    |    |    |    |
  JWT auth router                 | ██ | ██ |    |    |    |    |    |    |    |    |    |    |
  Farm/Field CRUD + PostGIS       |    | ██ |    |    |    |    |    |    |    |    |    |    |
Sprint 2: GEE Pipeline            |    |    | ██ | ██ |    |    |    |    |    |    |    |    |
  Sentinel-2 SR collection        |    |    | ██ |    |    |    |    |    |    |    |    |    |
  QA60 cloud masking              |    |    | ██ | ██ |    |    |    |    |    |    |    |    |
  6 spectral index computation    |    |    |    | ██ |    |    |    |    |    |    |    |    |
Sprint 3: ML Models               |    |    |    |    | ██ | ██ |    |    |    |    |    |    |
  Dataset collection (84 samples) |    |    |    |    | ██ |    |    |    |    |    |    |    |
  Train 5 models + grid search    |    |    |    |    | ██ | ██ |    |    |    |    |    |    |
  Deploy .pkl files + endpoints   |    |    |    |    |    | ██ |    |    |    |    |    |    |
Sprint 4: PyQt6 Desktop           |    |    |    |    |    |    | ██ | ██ |    |    |    |    |
  7-page desktop UI               |    |    |    |    |    |    | ██ |    |    |    |    |    |
  EN/UR bilingual + RTL           |    |    |    |    |    |    | ██ | ██ |    |    |    |    |
  ReportLab Urdu PDF              |    |    |    |    |    |    |    | ██ |    |    |    |    |
Sprint 5: Smart Farming           |    |    |    |    |    |    |    |    | ██ |    |    |    |
  Open-Meteo 7-day forecast       |    |    |    |    |    |    |    |    | ██ |    |    |    |
  Alert rule engine               |    |    |    |    |    |    |    |    | ██ |    |    |    |
  Planting scorer                 |    |    |    |    |    |    |    |    | ██ |    |    |    |
Sprint 6: Flutter Mobile          |    |    |    |    |    |    |    |    |    | ██ | ██ |    |
  6 screens implementation        |    |    |    |    |    |    |    |    |    | ██ |    |    |
  JWT + API integration           |    |    |    |    |    |    |    |    |    | ██ | ██ |    |
  Charts (fl_chart)               |    |    |    |    |    |    |    |    |    |    | ██ |    |
Sprint 7: Cloud Deployment        |    |    |    |    |    |    |    |    |    |    | ██ | ██ |
  Docker containerization         |    |    |    |    |    |    |    |    |    |    | ██ |    |
  Cloud Run + Cloud SQL           |    |    |    |    |    |    |    |    |    |    | ██ | ██ |
Sprint 8: QA + HCI Audit          |    |    |    |    |    |    |    |    |    |    |    | ██ |
  pytest suites (60 test cases)   |    |    |    |    |    |    |    |    |    |    |    | ██ |
  Temporal anomaly detection      |    |    |    |    |    |    |    |    |    |    |    | ██ |
  Dashboard charts + HCI fixes    |    |    |    |    |    |    |    |    |    |    |    | ██ |
Documentation (FYP Thesis)        |    |    |    |    |    |    |    |    |    |    |    | ██ |
```

---

## 3.5 Requirement Specifications

### 3.5.1 Purpose

This Requirement Specification defines the complete set of functional and non-functional requirements for Virdexa — an AI-powered satellite crop intelligence platform for precision agriculture in Pakistan. The document is intended for the following audiences:

- **Development team (Ali Shahmeer):** Provides the authoritative specification against which implementation is verified
- **Supervisor (Basit Hassan Qureshi):** Provides the baseline for sprint review and evaluation
- **External examiner:** Documents the system's intended behavior against which the running software and test results can be assessed
- **Future contributors:** Provides the documented contract for any extension or modification of the platform

The requirements in this document are organized as: (a) an overall system description including assumptions and constraints, (b) functional requirements categorized by user role, (c) non-functional quality requirements, (d) interface requirements specifying UI elements and external API contracts, and (e) use case diagrams.

### 3.5.2 Overall Description

#### Product Vision

Virdexa shall be a production-deployed, full-stack software platform that delivers satellite-derived crop intelligence and weather-aware agronomic recommendations to two primary user segments: smallholder farmers using the Flutter mobile app in the field, and agronomists/extension officers using the PyQt6 desktop application in offices or on laptops.

#### Assumptions

The following assumptions underlie all requirements in this document:

| ID | Assumption |
|----|------------|
| A1 | Users have internet connectivity sufficient to make HTTPS requests to the Cloud Run backend |
| A2 | Fields are registered with valid GPS coordinates (latitude, longitude) before satellite analysis is triggered |
| A3 | Google Earth Engine service account credentials are stored server-side and never distributed to clients |
| A4 | The Sentinel-2 Level-2A imagery available via GEE covers the registered field locations in Pakistan |
| A5 | Open-Meteo provides 7-day forecasts with no API key requirement at the query volumes required by Virdexa |
| A6 | The trained ML models in the `models/` directory remain valid for the crops and seasons they were trained on |
| A7 | The Gmail SMTP app password for email alert dispatch is stored as a server-side environment variable |

#### Business Rules

- Only authenticated users (valid JWT) may access farm, field, imagery, ML, and weather endpoints
- A user may only access farms and fields they own (enforced by `user_id` foreign key checks)
- ML inference requires at least one VegetationIndex record to exist for the field (created by `/imagery/{field_id}`)
- Smart Farming weather is available for any field with valid GPS coordinates, regardless of whether imagery has been analyzed
- PDF reports and email alerts are generated on demand, not stored server-side

#### Constraints

| ID | Constraint |
|----|------------|
| C1 | The system must use FastAPI as the API framework (chosen for native async and auto-generated Swagger docs) |
| C2 | The system must use PostgreSQL 16 + PostGIS 3 for spatial geometry storage |
| C3 | All ML models must be trained with scikit-learn or XGBoost and serialized as `.pkl` files via joblib |
| C4 | The Flutter mobile app must support Android API 21+ (Android 5.0) and iOS |
| C5 | Urdu PDF must use NotoNaskhArabic font with arabic_reshaper + python-bidi shaping pipeline |
| C6 | No third-party API keys may be embedded in any client binary (Flutter APK or PyQt6 distribution) |
| C7 | The backend must be containerizable via Docker and deployable on Google Cloud Run |

### 3.5.3 System Attributes

| Attribute | Description |
|-----------|-------------|
| **Availability** | System deployed on Google Cloud Run with min-instances=1 to minimize cold-start latency; auto-scaling to N instances under load |
| **Scalability** | Stateless REST API allows horizontal scaling; lru_cache model loader ensures no per-instance model reload cost |
| **Security** | JWT Bearer authentication on all protected endpoints; bcrypt password hashing; no API keys in client binaries |
| **Maintainability** | Modular router-per-feature structure; separate ML predictor module; environment-variable configuration |
| **Portability** | Backend: Docker container deployable on any OCI-compliant runtime; Mobile: Flutter cross-platform (Android/iOS); Desktop: PyQt6 cross-platform (Linux/Windows) |
| **Usability** | Desktop: bilingual EN/UR with runtime language switch; Mobile: Material Design with responsive layout; PDF: professional Urdu report with Naskh typography |
| **Testability** | All pure functions (weather rules, ML predictors, security helpers) are module-level, dependency-free, and unit-testable without mocking |

### 3.5.4 Database Requirements

The Virdexa system requires a relational database with spatial extension support. The full schema is documented in Chapter 4 (Section 4.7). At the requirement level, the database must:

| ID | Database Requirement |
|----|---------------------|
| DB-01 | Store user accounts with bcrypt-hashed passwords and role information |
| DB-02 | Store farm records with optional PostGIS Point geometry for location (SRID 4326) |
| DB-03 | Store field records with optional PostGIS Polygon geometry for boundary (SRID 4326) |
| DB-04 | Store all six spectral indices per satellite analysis, timestamped per field |
| DB-05 | Store ML prediction results in JSONB format to accommodate varying output schemas per model type |
| DB-06 | Cascade-delete: deleting a Farm must cascade to Fields; deleting a Field must cascade to VegetationIndex and Prediction records |
| DB-07 | All primary keys shall be UUID type generated server-side via `gen_random_uuid()` |
| DB-08 | All timestamp columns shall default to `now()` at INSERT time |
| DB-09 | The database shall be accessible from the Cloud Run container via connection string environment variable |
| DB-10 | The database schema shall be managed via Alembic migrations (no manual DDL in production) |

### 3.5.5 Functional Requirements

Requirements are categorized by user role. IDs are referenced in test cases in Chapter 6.

#### Farmer Role — Flutter Mobile App

**Table 7: Functional Requirements — Farmer Role**

| ID | Requirement |
|----|-------------|
| FR-01 | The system shall allow a Farmer to register with name, email, password, and optional role |
| FR-02 | The system shall allow a Farmer to log in with email and password, receiving a JWT Bearer token |
| FR-03 | The system shall allow a Farmer to create a farm with name, area (ha), district, province, and GPS coordinates |
| FR-04 | The system shall allow a Farmer to list all farms they own |
| FR-05 | The system shall allow a Farmer to add fields to a farm with crop type, area, and GPS coordinates |
| FR-06 | The system shall allow a Farmer to trigger on-demand Sentinel-2 satellite analysis for a registered field |
| FR-07 | The system shall display all 5 ML model results (crop stress, irrigation, yield, soil pH/salinity/OM, VRA zones) |
| FR-08 | The system shall display a 7-day weather forecast with condition label, temperature range, and precipitation probability |
| FR-09 | The system shall display active weather alerts with severity levels (High / Medium / Low) and descriptions |
| FR-10 | The system shall display a planting recommendation with ideal date and composite suitability score |
| FR-11 | The system shall allow a Farmer to export an ML analysis report as PDF via the device share sheet |
| FR-12 | The system shall allow a Farmer to update their profile name and password |
| FR-13 | The system shall allow a Farmer to delete a field (and all associated data) |
| FR-14 | The system shall display an NDVI trend chart for the field's last 90 days of analysis history |

#### Agronomist Role — PyQt6 Desktop

**Table 8: Functional Requirements — Agronomist Role**

| ID | Requirement |
|----|-------------|
| FR-15 | The system shall provide a bilingual interface switchable between English and Urdu at runtime without restart |
| FR-16 | The system shall display a dashboard with vegetation index tiles (NDVI, EVI, NDWI, NDRE, LAI, BSI) |
| FR-17 | The system shall display soil health metrics (pH, salinity dS/m, organic matter %) on the dashboard |
| FR-18 | The system shall display an irrigation status gauge on the dashboard |
| FR-19 | The system shall display an NDVI 90-day trend line chart on the dashboard |
| FR-20 | The system shall display multi-band satellite imagery with band selection (RGB, NDVI, NDWI, EVI false-colour) |
| FR-21 | The system shall display time-series analytics with health distribution bar charts and index snapshot cards |
| FR-22 | The system shall display an interactive field boundary map |
| FR-23 | The system shall display Smart Farming data: 7-day temperature bar chart, planting condition bars, ML summary |
| FR-24 | The system shall generate a bilingual PDF crop health report with correct Urdu Naskh text rendering |
| FR-25 | The system shall send an email crop health alert to the registered user's email address |
| FR-26 | The system shall display NDVI temporal anomaly alerts at Watch (−10%), Warning (−20%), Critical (−30%) |

#### System-Level Requirements

**Table 9: Functional Requirements — System Level**

| ID | Requirement |
|----|-------------|
| FR-27 | The system shall authenticate all API requests via JWT Bearer token (except /auth/register and /auth/login) |
| FR-28 | The system shall store field boundaries as PostGIS Polygon geometry (SRID 4326) |
| FR-29 | The system shall fetch Sentinel-2 Level-2A imagery via GEE for a rolling 12-month window with QA60 cloud masking |
| FR-30 | The system shall persist all six computed spectral indices to the VegetationIndex database table |
| FR-31 | The system shall run all 5 ML models using the most recent VegetationIndex record for the field |
| FR-32 | The system shall evaluate 7 alert rules against each 7-day Open-Meteo forecast |
| FR-33 | The system shall compute a composite planting suitability score: `temp×0.4 + moisture×0.4 + risk×0.2` |
| FR-34 | The system shall return `ml_summary=null` (not raise an error) if no VegetationIndex exists for a field |
| FR-35 | The system shall detect NDVI temporal anomalies by comparing current NDVI to field-specific seasonal baseline |

### 3.5.6 Non-Functional Requirements

**Table 10: Non-Functional Requirements**

| ID | Category | Requirement |
|----|----------|-------------|
| NFR-01 | Performance | GEE satellite fetch and index computation shall complete within 30 seconds for a standard field polygon |
| NFR-02 | Performance | ML inference (all 5 models simultaneously) shall complete within 3 seconds for a single field |
| NFR-03 | Performance | PDF report generation (English or Urdu) shall complete within 10 seconds |
| NFR-04 | Performance | Weather smart farming endpoint shall respond within 5 seconds under normal Open-Meteo latency |
| NFR-05 | Security | No third-party API keys (GEE, Open-Meteo, Gmail SMTP) shall be embedded in any client binary |
| NFR-06 | Security | All passwords shall be stored as bcrypt hashes — never plaintext |
| NFR-07 | Security | JWT tokens shall expire after 24 hours; token renewal requires re-authentication |
| NFR-08 | Security | All API communication shall use HTTPS (TLS 1.2 minimum) — HTTP requests rejected |
| NFR-09 | Reliability | The backend shall return HTTP 503 with structured error body (not crash) if GEE or Open-Meteo is unavailable |
| NFR-10 | Reliability | The backend shall be deployed with min-instances=1 on Cloud Run to prevent cold-start latency spikes |
| NFR-11 | Usability (Desktop) | The PyQt6 application shall support full Urdu text rendering in all UI labels and PDF exports |
| NFR-12 | Usability (Mobile) | The Flutter application shall support Android API 21+ (Android 5.0 Lollipop and above) |
| NFR-13 | Portability | The backend shall run in a Docker container deployable on any OCI-compliant container runtime |
| NFR-14 | Maintainability | All ML models shall be loadable via a single `lru_cache`-backed loader function in `app/ml/predictor.py` |
| NFR-15 | Maintainability | The codebase shall follow PEP 8 Python style and pass `flake8` linting with max line length 120 |

#### 3.5.6.1 Performance and Scalability

The system must return GEE satellite analysis results within 30 seconds — a constraint driven by the GEE API's processing latency for a standard 5–10 hectare field polygon at Sentinel-2 10-metre resolution. ML inference (all five models) completes within 1 second under normal load due to the `lru_cache` pattern eliminating repeated model deserialization. The Cloud Run auto-scaling policy (min-instances=1, max-instances=N) provides horizontal scalability without configuration changes.

#### 3.5.6.2 Portability and Compatibility

The FastAPI backend runs on Python 3.11 in a Docker container based on `python:3.11-slim`, ensuring reproducibility across development (Ubuntu Linux 7.0.0-28) and production (Google Cloud Run / Linux x86_64). The Flutter mobile app targets Android API 21+ (Android 5.0, covering 99%+ of Pakistani smartphone market) and iOS 12+. The PyQt6 desktop app runs on Python 3.11 on both Linux (primary development) and Windows (supported).

#### 3.5.6.3 Reliability, Availability, Maintainability

The backend is designed for crash-free operation under external API failures: GEE and Open-Meteo timeouts return HTTP 503 with structured JSON error bodies, not Python exceptions. The `try/except` pattern wraps all external API calls. Cloud Run's managed infrastructure provides automatic container restart on crash.

#### 3.5.6.4 Security

Security is enforced at four levels: (1) HTTPS for all traffic (Google-managed TLS on Cloud Run), (2) JWT Bearer tokens on all protected endpoints with 24-hour expiry, (3) bcrypt password hashing (cost factor 12), (4) zero API secrets in client binaries — all GEE, SMTP, and database credentials are environment variables on the server.

#### 3.5.6.5 Localization

The PyQt6 desktop application supports full Urdu localization via a runtime-switchable language dictionary with 31 translated keys. Urdu text is rendered using the NotoNaskhArabic font with `arabic_reshaper` and `python-bidi` preprocessing. RTL layout is applied via Qt's `setLayoutDirection(Qt.RightToLeft)` API. Urdu PDF reports use the same shaping pipeline.

#### 3.5.6.6 Usability

The Flutter mobile interface follows Material Design 3 guidelines with bottom navigation, card-based result display, and progress indicators during satellite fetch operations. The PyQt6 desktop interface uses a sidebar navigation pattern with icons and labels in the active language. All ML results are presented with confidence percentages and human-readable class labels — not raw probability vectors.

### 3.5.7 Interface Requirements

Interface requirements specify how users interact with the system through UI elements, and how the system integrates with external APIs.

**Table 12: Interface Requirements**

| ID | Interface | Requirement |
|----|-----------|-------------|
| IR-01 | Flutter — Login Screen | Email text field, password field with toggle visibility, Login button, Register navigation link |
| IR-02 | Flutter — Dashboard Screen | Stat cards for NDVI/EVI/NDWI/NDRE, NDVI 90-day line chart, Refresh button, Farm/Field selector |
| IR-03 | Flutter — Farms Screen | Scrollable list of farm cards with name, area, district; FAB to add farm; swipe to delete |
| IR-04 | Flutter — ML Results Screen | 2-column grid of result cards (crop stress, irrigation, yield, soil, VRA); confidence percentage; Export PDF button |
| IR-05 | Flutter — Smart Farming Screen | Alert severity chips (High/Medium/Low color-coded); 7-day forecast horizontal list with icons; planting recommendation card; 7-day temperature bar chart |
| IR-06 | Flutter — Profile Screen | Name and email display; Change Password form; Logout button |
| IR-07 | PyQt6 — Main Window | Left sidebar with 7 navigation items (Dashboard, Farms, Imagery, Analytics, Map, Bands, Smart Farming); EN/UR toggle in header |
| IR-08 | PyQt6 — Dashboard | 6 vegetation index tiles (2×3 grid); soil health card (pH, salinity, OM); irrigation gauge; NDVI 90-day line chart |
| IR-09 | PyQt6 — Analytics | Health distribution horizontal bar chart (color-coded Healthy/Stressed/Diseased); 4-tile index snapshot with progress bars; anomaly alert card |
| IR-10 | PyQt6 — Smart Farming | 7-day temperature bar chart; planting condition progress bars (temp, moisture, risk); ML summary labels |
| IR-11 | PyQt6 — Export PDF | Language selection (EN/UR); field selection; Generate button; progress indicator |
| IR-12 | REST API | All endpoints return `Content-Type: application/json`; errors return `{"detail": "..."}` |
| IR-13 | GEE API | Backend authenticates with service account JSON key; uses Python `earthengine-api` library; field coordinates sent as GEE Point geometry |
| IR-14 | Open-Meteo API | Backend requests `temperature_2m_max`, `temperature_2m_min`, `precipitation_sum`, `windspeed_10m_max`, `weathercode`, `precipitation_probability_max`; field lat/lon sent as query parameters |
| IR-15 | Gmail SMTP | Backend connects to `smtp.gmail.com:587` (STARTTLS) using server-side Gmail app password; recipient email taken from authenticated user's profile |

---

## 3.6 Use Cases

### 3.6.1 Use Case Definitions

| UC ID | Use Case Name | Primary Actor | Secondary Actors |
|-------|--------------|---------------|-----------------|
| UC-01 | Register and Login | Farmer / Agronomist | FastAPI /auth router, PostgreSQL |
| UC-02 | Add Farm and Field | Farmer / Agronomist | FastAPI /farms, /fields routers |
| UC-03 | Trigger Satellite Analysis | Farmer | FastAPI /imagery, GEE Pipeline, ML Predictor |
| UC-04 | View Smart Farming | Farmer / Agronomist | FastAPI /weather, Open-Meteo API |
| UC-05 | Export PDF Report | Agronomist | FastAPI /ml/export-pdf, ReportLab |
| UC-06 | Send Email Alert | Agronomist | FastAPI /ml/send-alert, Gmail SMTP |
| UC-07 | Switch Language (Desktop) | Agronomist | PyQt6 Language Switcher |

### UC-1: Satellite Field Analysis (Farmer)

**Figure 18: Use Case Diagram — Satellite Field Analysis**

```
Actor: Farmer
┌─────────────────────────────────────────────────────────┐
│                   Virdexa System                       │
│                                                          │
│  Farmer ──── [Login with JWT]                            │
│         ──── [Select Farm → Select Field]                │
│         ──── [Trigger Satellite Analysis]                 │
│                    │                                     │
│                    ├── [Authenticate GEE Service Account]│
│                    ├── [Fetch Sentinel-2 SR Collection]  │
│                    ├── [Apply QA60 Cloud Mask]           │
│                    ├── [Compute 6 Spectral Indices]      │
│                    ├── [Store VegetationIndex in DB]     │
│                    ├── [Run Crop Stress Model (RF)]      │
│                    ├── [Run Irrigation Model (XGBoost)]  │
│                    ├── [Run Yield Model (RF Regressor)]  │
│                    ├── [Run Soil Health Model (GBR)]     │
│                    └── [Run VRA Zones Model (RF)]        │
│         ──── [View ML Results (confidence + class)]      │
│         ──── [Export PDF Report]                         │
│                                                          │
│  «include» JWT validation on every request               │
│  «extend»  Anomaly detection if baseline NDVI exists     │
└─────────────────────────────────────────────────────────┘
```

**Precondition:** User is registered and logged in; field exists with valid GPS coordinates.
**Postcondition:** VegetationIndex record created; ML prediction results returned and displayed.
**Main Flow:** User selects field → taps Analyze → system fetches GEE imagery → computes indices → runs 5 ML models → returns JSON results → app displays in result cards.
**Alternative Flow:** GEE unavailable → system returns HTTP 503 → app displays "Satellite service temporarily unavailable."

---

### UC-2: Smart Farming Weather Check (Farmer / Agronomist)

**Figure 19: Use Case Diagram — Smart Farming Weather Check**

```
Actor: Farmer / Agronomist
┌─────────────────────────────────────────────────────────┐
│                   Virdexa System                       │
│                                                          │
│  User ──── [Select Field]                                │
│       ──── [Open Smart Farming Screen]                   │
│                    │                                     │
│                    ├── [Fetch 7-day Forecast (Open-Meteo)]
│                    │     (lat/lon from Field record)      │
│                    ├── [Map WMO Codes → Conditions]      │
│                    ├── [Evaluate 7 Alert Rules]          │
│                    │     heatwave / heavy_rain / frost    │
│                    │     drought / wind / spray / fungal  │
│                    ├── [Retrieve Latest VegetationIndex] │
│                    ├── [Run Irrigation Model → score]    │
│                    └── [Compute Planting Suitability]    │
│                          temp×0.4 + moisture×0.4 +       │
│                          risk×0.2                        │
│       ──── [Display Forecast + Alerts + Planting Rec]    │
│                                                          │
│  «extend»  ML summary included if VegetationIndex exists │
└─────────────────────────────────────────────────────────┘
```

**Precondition:** Field has GPS coordinates (latitude, longitude) registered.
**Postcondition:** 7-day forecast, evaluated alerts, planting recommendation, and optional ML summary returned.

---

### UC-3: Authentication Flow

**Figure 20: Use Case Diagram — Authentication Flow**

```
Actor: User (Farmer or Agronomist)
┌─────────────────────────────────────────────────────────┐
│                   Virdexa System                       │
│                                                          │
│  User ──── [Register]                                    │
│            {name, email, password, role}                 │
│                    │── [Hash password (bcrypt, cost=12)] │
│                    │── [INSERT into users table]         │
│                    │── [Return 201 + user object]        │
│                                                          │
│  User ──── [Login]                                       │
│            {username=email, password}  (form-encoded)    │
│                    │── [SELECT user by email]            │
│                    │── [verify_password(pwd, hash)]      │
│                    │── [Create JWT (exp = now + 24h)]    │
│                    │── [Return 200 + access_token]       │
│                                                          │
│  User ──── [API Call with Bearer token]                  │
│                    │── [decode_token(token)]             │
│                    │── [get_current_user(payload.sub)]   │
│                    │── [Authorize or return 401]         │
└─────────────────────────────────────────────────────────┘
```

---

### UC-4: Bilingual PDF Report Generation (Agronomist)

**Figure 21: Use Case Diagram — Bilingual PDF Report Generation**

```
Actor: Agronomist
┌─────────────────────────────────────────────────────────┐
│                   Virdexa System                       │
│                                                          │
│  Agronomist ── [Select Field]                            │
│             ── [Run Full ML Analysis]                    │
│             ── [Select Language: EN or UR]               │
│             ── [Click Export PDF]                        │
│                    │                                     │
│                    ├── [Fetch ML Results from DB]        │
│                    ├── [Load NotoNaskhArabic font]       │
│                    ├── [If UR: reshape(text)]            │
│                    │     arabic_reshaper.reshape()       │
│                    ├── [If UR: bidi.get_display(text)]   │
│                    │     python-bidi RTL reordering       │
│                    ├── [Render PDF (ReportLab)]          │
│                    │     drawString() with shaped glyphs │
│                    └── [Return PDF binary stream]        │
│             ── [Download / Share PDF]                    │
│             ── [OR: POST /ml/send-alert → Gmail SMTP]   │
└─────────────────────────────────────────────────────────┘
```

---

## 3.7 Definitions and Acronyms

**Table 11: Definitions and Acronyms**

| Term | Definition |
|------|-----------|
| NDVI | Normalized Difference Vegetation Index — (NIR−RED)/(NIR+RED); measure of live green vegetation |
| EVI | Enhanced Vegetation Index — 2.5×(NIR−RED)/(NIR+6×RED−7.5×BLUE+1); atmospheric-corrected NDVI |
| NDWI | Normalized Difference Water Index — (GREEN−NIR)/(GREEN+NIR); canopy water content indicator |
| NDRE | Normalized Difference Red-Edge — (NIR_narrow−RedEdge)/(NIR_narrow+RedEdge); early stress/chlorophyll |
| LAI | Leaf Area Index — estimated from EVI; indicates canopy density |
| BSI | Bare Soil Index — ((SWIR+RED)−(NIR+BLUE))/((SWIR+RED)+(NIR+BLUE)); bare soil exposure |
| GEE | Google Earth Engine — cloud geospatial analysis platform |
| VRA | Variable-Rate Application — spatially differentiated fertilizer dosing |
| JWT | JSON Web Token — stateless authentication credential |
| PostGIS | PostgreSQL extension for spatial/geographic objects and queries |
| PBS | Pakistan Bureau of Statistics |
| RF | Random Forest |
| GBR | Gradient Boosting Regressor |
| WMO | World Meteorological Organization (weather code standard used by Open-Meteo) |
| FR | Functional Requirement |
| NFR | Non-Functional Requirement |
| SRID | Spatial Reference Identifier (4326 = WGS 84 geographic coordinate system) |
| QA60 | Quality Assessment band in Sentinel-2 used for cloud masking |
| lru_cache | Python `functools.lru_cache` — memoizes function results; used to load ML models once per process |
