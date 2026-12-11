# Virdexa: A Satellite-Based AI Crop Monitoring and Smart Farming Intelligence System

---

## Abstract

Virdexa is a full-stack agricultural intelligence platform designed for crop monitoring in Pakistan. The system integrates satellite remote sensing data from Sentinel-2 and Landsat-8 via Google Earth Engine (GEE), five machine learning models trained on real Pakistan field data, and real-time weather intelligence from Open-Meteo to provide farmers and agronomists with actionable crop health insights. The platform delivers crop stress classification, irrigation recommendations, yield forecasting, soil health assessment, and variable-rate application (VRA) zone mapping — all accessible via a cross-platform mobile application (Android/iOS), a bilingual desktop application (English/Urdu), and a RESTful web API. The system is deployed on Google Cloud Run and has been validated against 84 real Sentinel-2 samples collected from 28 sites across three growing seasons in Pakistan.

---

## 1. Introduction

Pakistan's agricultural sector accounts for approximately 24% of GDP and employs over 37% of the national workforce, yet crop losses from preventable causes — water stress, disease, sub-optimal fertilizer application — remain persistently high. Traditional field scouting is labor-intensive, infrequent, and dependent on expert availability. Satellite remote sensing combined with machine learning offers a scalable alternative: field conditions can be assessed at 10-meter resolution every 5 days (Sentinel-2 revisit cycle) without physical site visits.

Virdexa addresses this gap by building an end-to-end pipeline from raw satellite imagery to actionable farm management recommendations. The system targets five critical decision points in crop management:

1. **Crop health monitoring** — early detection of stress and disease
2. **Irrigation management** — optimal timing and water volume
3. **Yield forecasting** — harvest readiness and expected output
4. **Soil health** — pH, salinity, and organic matter status
5. **Variable-rate application** — spatial fertilizer zoning

---

## 2. System Architecture

The system follows a three-tier architecture:

```
Satellite Data Sources
  Sentinel-2 (10m, 5-day revisit) + Landsat-8 (30m, 16-day revisit)
           │
           ▼
Google Earth Engine Pipeline
  - Field boundary polygon query via GPS coordinates
  - Spectral index computation (NDVI, EVI, NDWI, NDRE, LAI, BSI)
  - Cloud masking and temporal compositing
           │
           ▼
FastAPI Backend (Google Cloud Run)
  - RESTful API with JWT authentication
  - PostgreSQL + PostGIS spatial database
  - 5 ML model inference pipeline
  - Open-Meteo weather integration
  - Email alert dispatch (Gmail SMTP)
           │
     ┌─────┴──────┐
     ▼            ▼
Flutter Mobile   PyQt6 Desktop
Android / iOS    EN / UR bilingual
                 PDF export (ReportLab)
```

### 2.1 Backend Technology Stack

| Component | Technology |
|-----------|-----------|
| API Framework | FastAPI 0.111, Uvicorn |
| Database | PostgreSQL 16 + PostGIS 3 |
| ORM / Migrations | SQLAlchemy 2.0, Alembic |
| Satellite Pipeline | Google Earth Engine API (earthengine-api 0.1.403) |
| ML Runtime | scikit-learn 1.4.2, XGBoost 2.0.3 |
| Geospatial | Rasterio 1.3.10, Shapely 2.0.4, GeoAlchemy2 |
| Weather | Open-Meteo (free, no API key) |
| Authentication | JWT (python-jose), bcrypt (passlib) |
| PDF Generation | ReportLab 4.2.5, arabic-reshaper, python-bidi |
| Deployment | Docker, Google Cloud Run |

### 2.2 Mobile Application

The mobile application is built with Flutter 3.44 (Dart 3.12), targeting Android (API 21+) and iOS. It communicates exclusively with the Cloud Run backend, meaning no third-party API keys are embedded in the client binary. Key screens include: field selection, one-tap satellite analysis trigger, real-time ML results display, weather smart farming dashboard, and PDF export via the system share sheet.

### 2.3 Desktop Application

The desktop application (PyQt6) is a bilingual (English / Urdu) interface targeted at agronomists and extension workers. It includes satellite imagery visualization with multi-band selection (RGB, NDVI false-colour, band arithmetic), time-series analytics with interactive charts, and ReportLab-based PDF report generation with proper Urdu text shaping via arabic-reshaper and python-bidi.

---

## 3. Satellite Data Pipeline

Field boundaries are stored as PostGIS polygons (GPS coordinates). On analysis trigger, the pipeline:

1. Authenticates with GEE using a service account (`secrets/gee-key.json`, project `agrosense-495406`)
2. Queries Sentinel-2 SR imagery for the field polygon over a rolling 12-month window
3. Applies QA60 cloud masking
4. Computes six spectral indices:

| Index | Formula | Interpretation |
|-------|---------|---------------|
| NDVI | (B8 − B4) / (B8 + B4) | Overall vegetation vigor |
| EVI | 2.5 × (B8 − B4) / (B8 + 6×B4 − 7.5×B2 + 1) | Enhanced vigor (canopy correction) |
| NDWI | (B3 − B8) / (B3 + B8) | Water content / irrigation stress |
| NDRE | (B8A − B5) / (B8A + B5) | Chlorophyll / early stress |
| LAI | Derived from NDVI | Leaf area index |
| BSI | (B11 + B4 − B8 − B2) / (B11 + B4 + B8 + B2) | Bare soil exposure |

Computed indices are persisted to the PostgreSQL database (`VegetationIndex` table) and used as input features for all five ML models.

---

## 4. Machine Learning Models

All models were trained on 84 real Sentinel-2 samples collected from 28 sites across three growing seasons in Pakistan, augmented with Pakistan Bureau of Statistics (PBS 2024) yield calibration data.

### 4.1 Crop Stress Classification (crop_stress.pkl)

- **Algorithm**: Random Forest Classifier
- **Input features**: NDVI, EVI, NDWI, NDRE, LAI, NDVI_std, NDVI_min, NDVI_max
- **Output classes**: Healthy, Stressed, Diseased
- **Application**: Early disease detection, targeted scouting prioritization

### 4.2 Irrigation Recommendation (irrigation.pkl)

- **Algorithm**: XGBoost Classifier
- **Input features**: NDWI, NDVI, LAI, soil_moisture_pct, temp_celsius, rainfall_mm
- **Output classes**: irrigate_now, irrigate_soon, adequate, overwatered
- **Application**: Water use optimization, drought mitigation

### 4.3 Yield Prediction (yield.pkl)

- **Algorithm**: Random Forest Regressor
- **Input features**: NDVI, NDVI_max, EVI, NDRE, LAI, growing_days, rainfall_mm, temp_celsius, crop_enc
- **Output**: Predicted yield (tonnes/hectare) + harvest readiness percentage
- **Calibration baselines** (PBS 2024): wheat 3.1, rice 4.1, cotton 1.6, sugarcane 58.0, mango 8.5 t/ha
- **Supported crops**: wheat, rice, cotton, sugarcane, mango

### 4.4 Soil Health Assessment (soil.pkl)

- **Algorithm**: Gradient Boosting Regressors (3 independent models)
- **Input features**: NDVI, NDWI, BSI, Sentinel-2 bands B2, B3, B4, B8, B11
- **Outputs**: soil_pH, salinity (dS/m), organic_matter_pct
- **Application**: Fertilizer planning, salinity management (critical in Indus basin)

### 4.5 Variable-Rate Application Zones (vra_zones.pkl)

- **Algorithm**: Random Forest Classifier
- **Input features**: NDVI, NDRE, NDWI, EVI, LAI, NDVI_std
- **Output classes**: Low, Medium, High (fertilizer application zones)
- **Application**: Precision agriculture, input cost reduction

---

## 5. Smart Farming Weather Intelligence

The Smart Farming module integrates real-time weather forecasts with ML insights through a rule-based alert engine.

### 5.1 Data Source

Open-Meteo API provides free 7-day forecasts at 1-hour resolution. Daily aggregates include maximum/minimum temperature, precipitation sum, precipitation probability, wind speed, and humidity (averaged from hourly `relative_humidity_2m`).

### 5.2 Alert Rule Engine

Seven alert types are automatically detected:

| Alert | Condition | Severity |
|-------|-----------|---------|
| Heatwave | >38°C for 2+ consecutive days | High |
| Heavy Rain | >25mm precipitation | High |
| Frost Risk | <4°C temperature | High |
| Drought | <5mm total + avg >30°C | Medium |
| Strong Wind | >40 km/h wind speed | Medium |
| Spray Delay | Rain probability >60% on day 0 or 1 | Low |
| Fungal Risk | Humidity >85% for 3+ consecutive days | Low |

### 5.3 Planting Recommendation Scorer

A composite suitability score is computed per day:

```
suitability = temp_score × 0.4 + moisture_score × 0.4 + risk_score × 0.2
```

The first day with suitability > 0.7 is returned as the `ideal_planting_date`. The ML irrigation result is integrated as part of the moisture component when satellite indices are available.

---

## 6. API Design

The backend exposes a RESTful API with JWT bearer authentication:

| Endpoint | Method | Purpose |
|----------|--------|---------|
| /auth/login | POST | User authentication, JWT issuance |
| /auth/register | POST | New user registration |
| /farms | GET/POST | Farm CRUD |
| /fields | GET/POST/DELETE | Field CRUD with PostGIS boundary |
| /imagery/{field_id} | POST | Trigger GEE satellite fetch |
| /ml/full-analysis/{field_id} | GET | Run all 5 ML models |
| /ml/crop-stress/{field_id} | GET | Crop stress only |
| /ml/irrigation/{field_id} | GET | Irrigation recommendation only |
| /ml/yield/{field_id} | GET | Yield prediction only |
| /ml/soil/{field_id} | GET | Soil health only |
| /ml/vra-zones/{field_id} | GET | VRA zone mapping only |
| /ml/export-pdf/{field_id} | GET | Generate analysis PDF report |
| /ml/send-alert/{field_id} | POST | Send email crop health alert |
| /weather/smart-farming/{field_id} | GET | 7-day forecast + alerts + planting rec |

---

## 7. Deployment

The backend is containerized via Docker and deployed to Google Cloud Run (us-central1), providing:
- Auto-scaling to zero (cost-efficient)
- HTTPS endpoint: `https://agrosense-api-278864526227.us-central1.run.app`
- No server management overhead
- Cold-start latency mitigated by minimum instance configuration

The database is hosted on a managed PostgreSQL instance with PostGIS extension enabled.

---

## 8. Key Design Decisions

### 8.1 No API Keys in Mobile Client
All third-party integrations (GEE, Open-Meteo, Gmail SMTP) are handled server-side. The mobile client only holds the Cloud Run URL and a user JWT token, which is short-lived and revocable.

### 8.2 Urdu Localization
The desktop application supports full Urdu text rendering using NotoNaskhArabic (not NotoNastaliqUrdu) — NotoNaskhArabic uses static Presentation Form glyphs compatible with ReportLab's PDF engine, while NotoNastaliqUrdu requires GSUB/GPOS OpenType shaping that ReportLab cannot perform. Text is pre-processed through arabic-reshaper and python-bidi before rendering.

### 8.3 Temporal Anomaly Detection
The system maintains a historical NDVI index for each field. Incoming NDVI values are compared against the seasonal baseline; deviations trigger anomaly alerts with severity levels: Watch (−10%), Warning (−20%), Critical (−30%).

---

## 9. Training Data

- **Source**: Real Sentinel-2 Level-2A imagery
- **Coverage**: 28 field sites across Punjab and Sindh, Pakistan
- **Samples**: 84 observations across 3 growing seasons (Kharif 2023, Rabi 2023-24, Kharif 2024)
- **Crops**: Wheat, rice, cotton, sugarcane, mango
- **Augmentation**: Pakistan-calibrated statistical augmentation to expand to training-size requirements
- **Validation**: Yield outputs calibrated against Pakistan Bureau of Statistics 2024 provincial averages

---

## 10. Conclusion

Virdexa demonstrates that satellite remote sensing combined with machine learning can be made accessible to smallholder farmers through a simple mobile interface. By processing Sentinel-2 imagery through Google Earth Engine, running five specialized ML models, and integrating real-time weather intelligence, the system provides a comprehensive crop management decision support platform. The cloud-native deployment on Google Cloud Run ensures scalability without infrastructure overhead, while the bilingual (English/Urdu) interfaces make the system accessible to the target user population in Pakistan.

---

## References / Technologies

- Sentinel-2 MSI: ESA Copernicus Programme
- Google Earth Engine: Gorelick et al. (2017), Remote Sensing of Environment
- XGBoost: Chen & Guestrin (2016), KDD
- FastAPI: Ramírez (2018), Sebastián Ramírez
- Open-Meteo: Zippenfenig (2023), open-meteo.com
- Flutter: Google (2018), flutter.dev
- Pakistan Bureau of Statistics: Crop Area Production 2023-24

---

*Project: Virdexa | Version: 1.0 | Date: May 2026 | Platform: Google Cloud Run (us-central1)*
