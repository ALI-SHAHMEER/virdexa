# Virdexa — Replication Package

Satellite crop intelligence system using Sentinel-2/Landsat imagery and machine learning
to predict crop stress, yield, irrigation need, soil health, and variable-rate application zones.

---

## Prerequisites

- Python 3.10+
- PostgreSQL 14+
- Google Earth Engine service account (for live satellite pulls)
- Conda (recommended) or pip

---

## Installation

### Option A — Conda (recommended)

```bash
conda env create -f environment.yml
conda activate agrosense
```

### Option B — pip

```bash
pip install -r requirements.txt
```

---

## Configuration

```bash
cp .env.example .env
# Edit .env — fill in your database URL, secret key, and GEE credentials path
```

Required `.env` variables:

| Variable | Description |
|----------|-------------|
| `DATABASE_URL` | PostgreSQL connection string |
| `SECRET_KEY` | JWT signing secret |
| `GEE_SERVICE_ACCOUNT` | Google Earth Engine service account email |
| `GEE_KEY_FILE` | Path to GEE service account JSON key |

---

## Database Setup

```bash
# Create tables
psql -U postgres -f setup_db.sql

# Run Alembic migrations
alembic upgrade head
```

---

## Running the API

```bash
uvicorn app.main:app --reload --port 8000
```

API docs available at: `http://localhost:8000/docs`

---

## ML Models

Pre-trained models are in `models/`. To retrain from scratch:

```bash
# Train all 5 models
python app/ml/training/train_all.py

# Train classifiers on real Sentinel-2 data
python app/ml/training/train_classifiers_real.py
```

### Model inventory

| Model | File | Task |
|-------|------|------|
| Crop Stress | `models/crop_stress_model.pkl` | Classification |
| Yield Prediction | `models/yield_model.pkl` | Regression |
| Irrigation Need | `models/irrigation_model.pkl` | Classification |
| Soil Assessment | `models/soil.pkl` | Multi-output regression |
| VRA Zones | `models/vra_model.pkl` | Clustering |

---

## Reproducing Paper Results

```bash
python paper_benchmark.py
```

Outputs figures and tables to `paper_results/`:
- `fig3_confusion_matrices.png`
- `fig4_feature_importance.png`
- `fig5_accuracy_f1_comparison.png`
- `fig6_perclass_f1_heatmap.png`
- `table1_overall_comparison.csv`
- `table2_perclass_best_model.csv`
- `table3_feature_importance.csv`

---

## Running Tests

```bash
pytest tests/ -v
```

---

## Project Structure

```
├── app/
│   ├── core/          # Config & security
│   ├── ml/            # Training scripts & datasets
│   ├── routers/       # API endpoints
│   ├── schemas/       # Pydantic models
│   └── services/      # GEE auth, NDVI/NDWI pipeline
├── services/
│   ├── gee_pipeline/  # Sentinel-2 & Landsat preprocessing
│   └── ml_models/     # Per-model predict modules
├── models/            # Serialized .pkl model files
├── paper_results/     # Figures & tables for the paper
├── tests/             # Test suite
└── paper_benchmark.py # Reproduces all paper metrics
```

---

## Training Datasets

| Dataset | Location | Description |
|---------|----------|-------------|
| Crop Stress | `app/ml/data/crop_stress.csv` | Labelled stress samples |
| Yield | `app/ml/data/yield.csv` | Historical yield records |
| Irrigation | `app/ml/data/irrigation.csv` | Irrigation need labels |
| Soil | `app/ml/data/soil.csv` | Soil property measurements |
| VRA Zones | `app/ml/data/vra_zones.csv` | Zone delineation samples |
| Pakistan Sentinel-2 | `app/ml/data/real_pakistan_sentinel2.csv` | Real satellite indices |
| Historical Pakistan | `app/ml/data/historical_pakistan_2000_2024.csv` | 24-year climate records |
