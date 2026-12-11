# Front Matter — Virdexa FYP Report

---

## COVER PAGE

```
╔══════════════════════════════════════════════════════════════════════╗
║         SINDH MADRESSATUL ISLAM UNIVERSITY (SMIU)                   ║
║                    KARACHI, PAKISTAN                                 ║
╚══════════════════════════════════════════════════════════════════════╝

                    ┌─────────────────────────────┐
                    │         Virdexa            │
                    │    [Satellite Icon]  [🛰]    │
                    │    [Crop Field Icon] [🌾]    │
                    └─────────────────────────────┘

         AI-POWERED SATELLITE CROP INTELLIGENCE AND PREDICTIVE
              ANALYTICS FOR PRECISION AGRICULTURE


       A Final Year Project Report submitted in partial fulfillment
       of the requirements for the award of the degree of

          BACHELOR OF SCIENCE IN SOFTWARE ENGINEERING


   ┌────────────────────────────┬───────────────────────────────┐
   │ SUBMITTED BY               │ SUPERVISED BY                  │
   │ Ali Shahmeer               │ Basit Hassan Qureshi           │
   │ Roll No: BSE-22F-010       │                                │
   │ Session: 2022–2026         │                                │
   └────────────────────────────┴───────────────────────────────┘


   ┌──────────────────┬──────────────────┬──────────────────┬──────────────────┐
   │  SATELLITE       │  PREDICTIVE      │  CROP HEALTH     │  SMART           │
   │  MONITORING      │  ANALYTICS       │  ASSESSMENT      │  DECISIONS       │
   └──────────────────┴──────────────────┴──────────────────┴──────────────────┘


          DEPARTMENT OF SOFTWARE ENGINEERING — BATCH 22 FALL

          SINDH MADRESSATUL ISLAM UNIVERSITY (SMIU)
                       KARACHI, PAKISTAN
                            2026
```

---

## PREFACE

This report documents the complete design, development, testing, and deployment of **Virdexa** — an AI-powered satellite crop intelligence platform developed as a Final Year Project at the Department of Software Engineering, Sindh Madressatul Islam University (SMIU), Karachi, during the academic session 2022–2026.

The motivation for this project grew from a clear real-world problem: Pakistan's smallholder farmers manage over 80% of the country's cultivated land yet receive agronomic guidance only a few times per growing season, long after early crop stress signals have progressed to irreversible damage. Satellite remote sensing technology — specifically the freely available Sentinel-2 constellation — provides 10-metre resolution imagery with a 5-day revisit cycle, creating an unprecedented opportunity to deliver field-scale crop health intelligence at near-zero cost. Bridging the gap between raw satellite data and actionable farmer guidance, however, requires a complete computational pipeline that did not previously exist for Pakistan's specific agronomic conditions.

Virdexa addresses this gap by combining Google Earth Engine satellite processing, five machine learning models trained on real Pakistani field data, a real-time weather intelligence module, a Flutter mobile application, and a bilingual English/Urdu PyQt6 desktop application into a single production-deployed platform. This report presents the full lifecycle of the project — from requirements gathering and system architecture through implementation, testing, and cloud deployment — and is submitted in partial fulfillment of the requirements for the Bachelor of Science in Software Engineering degree at SMIU.

The work presented in this report is original. All third-party libraries, datasets, and satellite imagery sources are cited in the References section. The ML models were trained on field observations collected from 28 real agricultural sites across Punjab and Sindh, Pakistan, across three growing seasons (Kharif 2023, Rabi 2023–24, Kharif 2024). The production system is deployed at `https://agrosense-api-278864526227.us-central1.run.app`.

---

## ABSTRACT

Pakistan's agricultural sector contributes approximately 24% of national GDP while employing 37% of the workforce, yet persistent crop losses from preventable causes — water stress, disease outbreaks, and sub-optimal fertilizer application — continue to reduce farmer incomes and national food security. Virdexa is a full-stack satellite crop intelligence platform designed specifically for Pakistan's smallholder farming conditions.

The system integrates Google Earth Engine (GEE) for on-demand Sentinel-2 satellite imagery processing, computing six spectral vegetation indices — NDVI, EVI, NDWI, NDRE, LAI, and BSI — per field analysis. Five machine learning models provide comprehensive agronomic intelligence: crop stress classification (Random Forest, 94.12% test accuracy, CV F1 = 0.973), irrigation recommendation (XGBoost, 4 classes), yield prediction (Random Forest regressor, calibrated against Pakistan Bureau of Statistics 2024 baselines for 5 crops), soil health assessment (Gradient Boosting Regressor, 3 outputs), and variable-rate application zone mapping (Random Forest, 3 zones). A Smart Farming module delivers 7-day weather forecasts via Open-Meteo, evaluates seven domain-specific alert rules, and computes a composite planting suitability score.

Two client applications serve distinct user segments: a Flutter mobile app (Android API 21+ / iOS, 6 screens) for on-field use, and a PyQt6 desktop application with full English/Urdu bilingual support and Urdu PDF report generation for agronomists. The FastAPI backend is deployed on Google Cloud Run with HTTPS, JWT authentication, PostGIS spatial queries, and zero embedded API secrets in client binaries.

Experimental evaluation demonstrates that Random Forest achieves 94.12% test accuracy and a 5-fold cross-validated macro F1 of 0.973 on the Pakistan-specific dataset, outperforming XGBoost, Gradient Boosting, SVM (RBF), and k-NN baselines. Virdexa represents a novel end-to-end contribution to precision agriculture in developing-world contexts.

**Keywords:** Precision Agriculture, Sentinel-2, Google Earth Engine, Machine Learning, Random Forest, NDVI, Smart Farming, Pakistan, Flutter, PyQt6, Urdu NLP

---

## TABLE OF CONTENTS

| Chapter | Title | Page |
|---------|-------|------|
| — | Preface | i |
| — | Abstract | ii |
| — | Table of Contents | iii |
| — | List of Abbreviations | iv |
| — | List of Figures | v |
| — | List of Tables | vi |
| **1** | **Introduction** | **1** |
| 1.1 | Introduction | 1 |
| 1.2 | Project Overview | 2 |
| 1.2.1 | Problem Description | 2 |
| 1.3 | Project Scope | 4 |
| 1.4 | Objectives | 5 |
| 1.5 | Limitations | 6 |
| — | Chapter-wise Summary | 7 |
| **2** | **Literature Review** | **8** |
| 2.1 | Books | 8 |
| 2.2 | Articles | 12 |
| 2.3 | Applications / Software | 17 |
| 2.4 | Websites | 22 |
| 2.5 | Research Papers | 24 |
| — | Conclusion | 28 |
| **3** | **Requirement Specification** | **29** |
| 3.1 | Proposed System | 29 |
| 3.2 | Team Structure | 31 |
| 3.3 | Work Breakdown Structure | 32 |
| 3.4 | Gantt Chart | 34 |
| 3.5 | Requirement Specifications | 35 |
| 3.5.1 | Purpose | 35 |
| 3.5.2 | Overall Description | 36 |
| 3.5.3 | System Attributes | 37 |
| 3.5.4 | Database Requirements | 38 |
| 3.5.5 | Functional Requirements | 39 |
| 3.5.6 | Non-Functional Requirements | 42 |
| 3.5.7 | Interface Requirements | 44 |
| 3.6 | Use Cases | 46 |
| **4** | **System Design** | **50** |
| 4.1 | Design Considerations | 50 |
| 4.2 | System Architecture | 53 |
| 4.3 | Conceptual Design | 57 |
| 4.4 | Physical Design | 58 |
| 4.5 | High Level Design | 59 |
| 4.6 | Low Level Design | 61 |
| 4.7 | Database Schema | 63 |
| 4.8 | UML Diagrams | 67 |
| **5** | **System Implementation** | **72** |
| 5.1 | Technology Stack Justification | 72 |
| 5.2 | Key Code Implementation | 78 |
| 5.3 | Hardware and Environment Specifications | 87 |
| **6** | **System Testing and Evaluation** | **91** |
| 6.1 | Testing Strategy | 91 |
| 6.2 | Testing Procedures | 93 |
| 6.3 | ML Model Validation | 100 |
| 6.4 | Performance Testing | 104 |
| 6.5 | Summary of Testing Efforts | 105 |
| **7** | **Conclusion** | **107** |
| 7.1 | Project Summary | 107 |
| 7.2 | Project Significance and Impact | 109 |
| 7.3 | Critical Reflection | 110 |
| 7.4 | Limitations | 111 |
| 7.5 | Future Enhancements | 112 |
| 7.6 | Summary of Learning Outcomes | 115 |
| 7.7 | Acknowledgement | 116 |
| — | References | 117 |
| **Appendix A** | **API Documentation** | **121** |

---

## LIST OF ABBREVIATIONS

| Abbreviation | Full Form |
|--------------|-----------|
| API | Application Programming Interface |
| BSI | Bare Soil Index |
| CLI | Command Line Interface |
| CNN | Convolutional Neural Network |
| CV | Cross-Validation |
| DB | Database |
| EVI | Enhanced Vegetation Index |
| FR | Functional Requirement |
| FYP | Final Year Project |
| GBR | Gradient Boosting Regressor |
| GCP | Google Cloud Platform |
| GEE | Google Earth Engine |
| GIS | Geographic Information System |
| GPS | Global Positioning System |
| GSUB | Glyph Substitution (OpenType feature) |
| HCI | Human-Computer Interaction |
| HTTPS | Hypertext Transfer Protocol Secure |
| IoT | Internet of Things |
| JWT | JSON Web Token |
| k-NN | k-Nearest Neighbors |
| LAI | Leaf Area Index |
| LSTM | Long Short-Term Memory |
| ML | Machine Learning |
| NARC | National Agricultural Research Centre |
| NDRE | Normalized Difference Red-Edge Index |
| NDVI | Normalized Difference Vegetation Index |
| NDWI | Normalized Difference Water Index |
| NFR | Non-Functional Requirement |
| OCI | Open Container Initiative |
| ORM | Object-Relational Mapper |
| PBS | Pakistan Bureau of Statistics |
| PDF | Portable Document Format |
| PostGIS | PostgreSQL Geographic Information System Extension |
| REST | Representational State Transfer |
| RF | Random Forest |
| RTL | Right-to-Left (text direction) |
| SMIU | Sindh Madressatul Islam University |
| SMTP | Simple Mail Transfer Protocol |
| SRID | Spatial Reference Identifier |
| SRS | Software Requirements Specification |
| SVM | Support Vector Machine |
| TLS | Transport Layer Security |
| UAT | User Acceptance Testing |
| UUID | Universally Unique Identifier |
| VRA | Variable-Rate Application |
| WBS | Work Breakdown Structure |
| WMO | World Meteorological Organization |
| XGBoost | Extreme Gradient Boosting |

---

## LIST OF FIGURES

| Figure | Caption | Chapter |
|--------|---------|---------|
| Figure 1 | Virdexa Three-Tier System Architecture | 4 |
| Figure 2 | Entity-Relationship Diagram — Users, Farms, Fields, VegetationIndex, Predictions | 4 |
| Figure 3 | Sequence Diagram — JWT Authentication Flow | 4 |
| Figure 4 | Sequence Diagram — Satellite Fetch and ML Inference Pipeline | 4 |
| Figure 5 | Sequence Diagram — Smart Farming Weather Request | 4 |
| Figure 6 | Conceptual Architecture — Data Flow Diagram | 4 |
| Figure 7 | High-Level Design — Virdexa Module Decomposition | 4 |
| Figure 8 | Low-Level Design — FastAPI Router and ML Predictor Interaction | 4 |
| Figure 9 | UML Class Diagram — Core Domain Model | 4 |
| Figure 10 | Activity Diagram — Satellite Analysis Workflow | 4 |
| Figure 11 | Flutter Login Screen Wireframe | 4 |
| Figure 12 | Flutter ML Results Screen Wireframe | 4 |
| Figure 13 | Flutter Smart Farming Screen Wireframe | 4 |
| Figure 14 | PyQt6 Desktop Dashboard Wireframe | 4 |
| Figure 15 | PyQt6 Desktop Analytics Screen Wireframe | 4 |
| Figure 16 | Virdexa Work Breakdown Structure (WBS) | 3 |
| Figure 17 | Virdexa Gantt Chart — 8-Sprint Development Schedule | 3 |
| Figure 18 | Use Case Diagram — Satellite Field Analysis | 3 |
| Figure 19 | Use Case Diagram — Smart Farming Weather Check | 3 |
| Figure 20 | Use Case Diagram — Authentication Flow | 3 |
| Figure 21 | Use Case Diagram — Bilingual PDF Report Generation | 3 |
| Figure 22 | Urdu PDF Rendering Pipeline (arabic_reshaper + python-bidi + ReportLab) | 5 |

---

## LIST OF TABLES

| Table | Caption | Chapter |
|-------|---------|---------|
| Table 1 | SMART Objectives | 1 |
| Table 2 | Project Scope — In Scope vs Out of Scope | 1 |
| Table 3 | Project Limitations | 1 |
| Table 4 | Comparative Analysis of Existing Systems | 2 |
| Table 5 | Team Structure and Roles | 3 |
| Table 6 | Sprint Breakdown and Deliverables | 3 |
| Table 7 | Functional Requirements — Farmer Role | 3 |
| Table 8 | Functional Requirements — Agronomist Role | 3 |
| Table 9 | Functional Requirements — System Level | 3 |
| Table 10 | Non-Functional Requirements | 3 |
| Table 11 | Definitions and Acronyms | 3 |
| Table 12 | Interface Requirements | 3 |
| Table 13 | Design Assumptions | 4 |
| Table 14 | Design Constraints | 4 |
| Table 15 | Database Table — users | 4 |
| Table 16 | Database Table — farms | 4 |
| Table 17 | Database Table — fields | 4 |
| Table 18 | Database Table — vegetation_indices | 4 |
| Table 19 | Database Table — predictions | 4 |
| Table 20 | Technology Comparison — FastAPI vs Django vs Flask | 5 |
| Table 21 | Technology Comparison — PostgreSQL+PostGIS vs MongoDB | 5 |
| Table 22 | Technology Comparison — Random Forest vs XGBoost | 5 |
| Table 23 | Technology Comparison — Flutter vs React Native | 5 |
| Table 24 | Technology Comparison — NotoNaskhArabic vs NotoNastaliqUrdu | 5 |
| Table 25 | Development Environment Specifications | 5 |
| Table 26 | Production Environment Specifications | 5 |
| Table 27 | Test Cases — Weather Rule Engine (TW-01 to TW-22) | 6 |
| Table 28 | Test Cases — ML Predictor Unit Tests (TML-01 to TML-12) | 6 |
| Table 29 | Test Cases — Security Tests (TS-01 to TS-08) | 6 |
| Table 30 | Test Cases — Anomaly Detection Tests (TA-01 to TA-06) | 6 |
| Table 31 | Test Cases — API Integration Tests (TAP-01 to TAP-12) | 6 |
| Table 32 | ML Classifier Comparison Results | 6 |
| Table 33 | Per-Class Results — Random Forest Production Model | 6 |
| Table 34 | Feature Importance Rankings | 6 |
| Table 35 | Performance Testing Results | 6 |
| Table 36 | Project Objectives vs Outcomes | 7 |
| Table 37 | Project Limitations | 7 |
| Table 38 | API Endpoint Summary | Appendix A |
| Table 39 | Alert Types and Trigger Conditions | Appendix A |
| Table 40 | HTTP Error Reference | Appendix A |
