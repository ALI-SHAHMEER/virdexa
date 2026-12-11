# Product Requirements Document (PRD)

## Document Map

| # | Document | Role |
|---|----------|------|
| 1 | [01_Introduction.md](01_Introduction.md) | Introduction |
| 2 | [02_Literature_Review.md](02_Literature_Review.md) | Literature Review |
| 3 | [03_SRS.md](03_SRS.md) | Software Requirements Specification |
| **4** | **04_PRD.md** | **← You are here** |
| 5 | [05_System_Architecture.md](05_System_Architecture.md) | System Architecture & Design |
| 6 | [06_Implementation.md](06_Implementation.md) | Implementation & Tech Stack |
| 7 | [07_QA_Testing.md](07_QA_Testing.md) | Quality Assurance & Testing |
| 8 | [08_Conclusion.md](08_Conclusion.md) | Conclusion & Future Work |
| 9 | [09_API_Documentation.md](09_API_Documentation.md) | API Documentation |

---

## 4.1 Executive Summary

Virdexa is a satellite-based agricultural intelligence platform that gives Pakistani farmers and agronomists on-demand crop health analysis, irrigation guidance, yield forecasts, soil assessment, and weather-aware planting recommendations — all from a mobile phone or desktop computer, at zero per-analysis cost.

The system integrates three technology layers: (1) Sentinel-2 satellite imagery processed via Google Earth Engine, (2) five ML models trained on 84 real Pakistan field observations, and (3) real-time weather data from Open-Meteo. The backend runs on Google Cloud Run; clients are a Flutter mobile app (Android/iOS) and a bilingual English/Urdu PyQt6 desktop app.

---

## 4.2 Problem Statement

Pakistani smallholder farmers lose a significant fraction of their annual crop output to three preventable causes:

- **Water stress**: irrigation decisions made by feel rather than data
- **Late disease detection**: field scouting happens infrequently; early symptoms are missed
- **Sub-optimal fertilizer application**: blanket application ignores within-field spatial variation

Existing commercial solutions (Climate FieldView, CropIn) are priced for large-scale North American or enterprise South Asian operations. They lack Urdu language support and are not calibrated against Pakistani yield baselines. No affordable tool exists that covers all five decision points — stress, irrigation, yield, soil, VRA — in one interface.

---

## 4.3 User Personas

### Persona 1: Raza Mahmood — Smallholder Wheat Farmer

- **Location:** Sahiwal, Punjab
- **Farm size:** 6 hectares, wheat and cotton
- **Device:** Android smartphone (mid-range)
- **Language:** Punjabi / Urdu; limited English
- **Goals:** Know if his crop is stressed before it is too late; get a recommendation for when to irrigate next; estimate harvest date
- **Pain points:** Agronomist visits once per season; cannot afford commercial software; does not trust generic weather apps for farming decisions
- **Virdexa touchpoint:** Flutter mobile app — one-tap satellite analysis, weather alerts, PDF report to share with bank for crop insurance

### Persona 2: Dr. Ayesha Tariq — Agricultural Extension Officer

- **Location:** Lahore district office
- **Responsibility:** Advising 40+ farmers across three union councils
- **Device:** Windows laptop + Android phone
- **Language:** Urdu primary, English for reports
- **Goals:** Generate Urdu-language crop health reports for farmers who cannot read English; monitor multiple fields from a single dashboard; send email alerts to farmers automatically
- **Pain points:** Existing tools produce English-only reports; no tool covers soil salinity (critical in Indus basin); PDF reports require manual formatting
- **Virdexa touchpoint:** PyQt6 desktop app — Urdu dashboard, PDF export, email alert dispatch

### Persona 3: Ahmad Bilal — Multi-Field Farm Manager

- **Location:** Rahim Yar Khan, managing 12 fields across 3 farms
- **Device:** iPad + MacBook
- **Language:** English
- **Goals:** Analytics dashboard across all fields; VRA zone maps for precision fertilizer scheduling; yield forecasts for harvest logistics planning
- **Pain points:** Managing multiple fields in different tools; no single view of soil health across all fields
- **Virdexa touchpoint:** Flutter app (mobile) + REST API for custom dashboard integration

---

## 4.4 Goals and Success Metrics

| Goal | Metric | Target |
|------|--------|--------|
| High ML accuracy | Crop stress RF test accuracy | ≥ 90% (achieved: 94.12%) |
| Reliable generalization | 5-fold CV macro F1 | ≥ 0.90 (achieved: 0.973) |
| Fast analysis | Satellite fetch + ML inference latency | < 30 seconds end-to-end |
| Fast reports | PDF generation time | < 10 seconds |
| Full bilingual coverage | Urdu keys in desktop i18n | 100% of visible labels |
| Mobile accessibility | Android version floor | API 21+ (Android 5.0) |
| Secure deployment | API secrets in client binary | 0 (zero) |
| Weather intelligence | Alert rules implemented | 7 of 7 |
| Smart farming coverage | Planting scorer components | 3 (temp, moisture, risk) |

---

## 4.5 Feature List — MoSCoW Priority

### Must Have

- JWT authentication (register, login, token refresh)
- Farm and field CRUD with PostGIS boundary storage
- GEE Sentinel-2 imagery fetch with QA60 cloud masking
- Six spectral index computation (NDVI, EVI, NDWI, NDRE, LAI, BSI)
- Crop stress classification (Random Forest, 3 classes)
- Irrigation recommendation (XGBoost, 4 classes)
- Yield prediction (Random Forest regressor, PBS-calibrated)
- Soil health assessment (GBR, 3 outputs: pH, salinity, OM%)
- VRA zone mapping (Random Forest, 3 zones)
- 7-day weather forecast display
- 7 weather alert rules
- Composite planting recommendation scorer
- Flutter mobile app (Android/iOS)
- PyQt6 desktop app with English/Urdu toggle
- Cloud Run deployment with HTTPS

### Should Have

- PDF crop health report generation (English + Urdu)
- Email alert dispatch via Gmail SMTP
- NDVI temporal anomaly detection (Watch/Warning/Critical)
- Multi-band satellite imagery visualization (RGB, NDVI, NDWI, EVI)
- Time-series analytics charts (NDVI trend, health distribution)
- Dashboard vegetation index tiles with 7-day sparkline

### Could Have

- Field boundary map view
- Satellite imagery band arithmetic custom formula
- Analysis history / prediction log per field
- Weather weekly summary statistics (avg temp, total rain, avg humidity)

### Won't Have (v1.0)

- Drone / UAV imagery integration
- Farm-to-market commodity pricing
- Multi-tenant farm cooperative management
- Offline mode / local ML inference
- Urdu language in Flutter mobile app
- Real-time IoT soil sensor integration

---

## 4.6 User Stories

| ID | Persona | Story | Acceptance Criteria |
|----|---------|-------|-------------------|
| US-01 | Raza | As a farmer, I want to register with my email so I can access my farm data from any device | Registration form accepts name, email, password; duplicate email rejected |
| US-02 | Raza | As a farmer, I want to add my field with GPS coordinates so the system can fetch satellite imagery for my exact plot | Field creation stores PostGIS boundary; coordinates validated |
| US-03 | Raza | As a farmer, I want to trigger a satellite analysis with one tap so I don't need to configure anything | Single button triggers GEE fetch + all 5 ML models; results displayed within 30s |
| US-04 | Raza | As a farmer, I want to see if my wheat is Healthy, Stressed, or Diseased so I know whether to call the agronomist | Crop stress result displayed with confidence score and class label |
| US-05 | Raza | As a farmer, I want to know when to irrigate next so I don't waste water | Irrigation recommendation shows one of: irrigate_now / irrigate_soon / adequate / overwatered |
| US-06 | Raza | As a farmer, I want to know my expected wheat yield in t/ha so I can plan my harvest logistics | Yield prediction displayed in tonnes/hectare with harvest readiness % |
| US-07 | Raza | As a farmer, I want to see weather alerts for my field so I can protect my crop before a heatwave | Alerts displayed with severity (High/Medium/Low) and actionable description |
| US-08 | Raza | As a farmer, I want to know the best day to plant this week so I don't plant during bad weather | Ideal planting date displayed with suitability score > 0.7 |
| US-09 | Raza | As a farmer, I want to export a PDF report to share with my bank for crop insurance | PDF generated within 10s; shareable via system share sheet |
| US-10 | Dr. Ayesha | As an agronomist, I want to switch the interface to Urdu so my farmers can read the screen themselves | All desktop labels, titles, and PDF content render correctly in Urdu |
| US-11 | Dr. Ayesha | As an agronomist, I want to see soil pH, salinity, and organic matter for each field so I can recommend the right fertilizer | Soil health dashboard tile shows all 3 outputs with units |
| US-12 | Dr. Ayesha | As an agronomist, I want to send an email alert when a field shows crop disease so the farmer is notified immediately | Email dispatched via Gmail SMTP with field name, stress class, and recommended action |
| US-13 | Dr. Ayesha | As an agronomist, I want to see the NDVI trend chart so I can identify fields with declining health over time | Line chart shows NDVI history with anomaly markers at Watch/Warning/Critical thresholds |
| US-14 | Ahmad | As a farm manager, I want to see VRA zone maps so I can schedule precision fertilizer application | VRA zones (Low/Medium/High) displayed per field analysis |
| US-15 | Ahmad | As a farm manager, I want to access all field data via API so I can integrate it into my custom management dashboard | All endpoints return structured JSON; JWT authentication documented |

---

## 4.7 Out of Scope

| Item | Reason |
|------|--------|
| Drone / UAV imagery | Requires additional hardware integration; different image resolution pipeline |
| Farm-to-market pricing | Commodity pricing is domain-specific; outside crop intelligence scope |
| Multi-tenant cooperatives | Complex data isolation and billing requirements; v2 roadmap |
| Offline ML inference | Model sizes and GEE dependency preclude offline operation in v1 |
| Urdu mobile app | Flutter i18n groundwork laid; full Urdu mobile deferred to v2 |
| IoT sensor integration | Hardware pairing and real-time telemetry pipeline out of scope |

---

## 4.8 Release Milestones

| Milestone | Deliverable | Status |
|-----------|-------------|--------|
| M1: Backend Foundation | FastAPI + JWT + Farm/Field CRUD + PostGIS | Complete |
| M2: Satellite Pipeline | GEE fetch + 6 indices + VegetationIndex storage | Complete |
| M3: ML Models | 5 models trained, deployed, API endpoints live | Complete |
| M4: Desktop Client | PyQt6 7-page bilingual app + PDF + email alerts | Complete |
| M5: Smart Farming | Weather module + alert engine + planting scorer | Complete |
| M6: Mobile Client | Flutter 6-screen app + API integration + PDF export | Complete |
| M7: Cloud Deployment | Docker + Cloud Run + managed PostgreSQL + PostGIS | Complete |
| M8: QA & Polish | HCI audit, anomaly detection, dashboard charts, Urdu RTL | Complete |
