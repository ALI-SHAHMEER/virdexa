# GCP Deployment Design

**Date:** 2026-05-26
**Status:** Approved

## Goal

Deploy the Virdexa FastAPI backend to Google Cloud Platform (Cloud Run + Cloud SQL) so the Flutter iPad app — and any browser — can reach the API over a public HTTPS URL. Use the existing GCP project `agrosense-495406` and the $300 free credit.

## Architecture

```
iPad / Browser (Flutter)
        │  HTTPS
        ▼
   Cloud Run
   agrosense-api
   (FastAPI container, port 8080)
        │                        │
        ▼                        ▼
  Cloud SQL                Secret Manager
  PostgreSQL 15             5 secrets (env vars + GEE JSON)
  db-f1-micro
        ▲
   Cloud SQL Auth Proxy
   (built into Cloud Run — no public DB IP)

   GEE ◄── service account credentials from Secret Manager
```

## GCP Services

| Service | Config | Est. cost/month |
|---|---|---|
| Cloud Run | us-central1, 1Gi RAM, 1 CPU, min 0 / max 3 instances | ~$0 (free tier) |
| Cloud SQL | PostgreSQL 15, db-f1-micro, us-central1, private IP | ~$10 |
| Artifact Registry | Docker repo `agrosense` in us-central1 | ~$0.10 |
| Secret Manager | 5 secrets, ~few KB each | ~$0.06 |
| Cloud Build | Build Docker image on push | ~$0 (free tier) |

**Total: ~$10–11/month** against the $300 credit.

## Secrets (stored in Secret Manager)

| Secret name | Value |
|---|---|
| `GMAIL_USER` | areo5459@gmail.com |
| `GMAIL_APP_PASSWORD` | Gmail app password from .env |
| `ADMIN_EMAIL` | Admin email from .env |
| `DATABASE_URL` | `postgresql://agrosense:PASSWORD@/agrosense_db?host=/cloudsql/agrosense-495406:us-central1:agrosense-db` |
| `GEE_SERVICE_ACCOUNT_JSON` | Full contents of GEE service account JSON key file |
| `SECRET_KEY` | JWT secret key from .env |

## Files Created / Modified

| File | Change |
|---|---|
| `Dockerfile` | New — build and run FastAPI on port 8080 |
| `.dockerignore` | New — exclude .env, __pycache__, venv, secrets/, models/ |
| `requirements.txt` | New — pip deps extracted from environment.yml |
| `app/services/gee_auth.py` | Update — load from JSON env var when `GEE_SERVICE_ACCOUNT_JSON` is set |
| `app/core/config.py` | Add `GEE_SERVICE_ACCOUNT_JSON: str = ""` setting |
| `app/main.py` | Update CORS to `allow_origins=["*"]` for Flutter |

## Dockerfile

```dockerfile
FROM python:3.11-slim

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    libpq-dev gcc && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

ENV PORT=8080
EXPOSE 8080

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8080"]
```

## GEE Auth Change

`app/services/gee_auth.py` updated to detect Cloud Run environment:

```python
import json, os
import ee
from google.oauth2 import service_account
from app.core.config import settings

_initialized = False

def init_gee():
    global _initialized
    if _initialized:
        return
    try:
        json_str = settings.GEE_SERVICE_ACCOUNT_JSON
        if json_str:
            info = json.loads(json_str)
            credentials = service_account.Credentials.from_service_account_info(
                info, scopes=["https://www.googleapis.com/auth/earthengine"]
            )
        else:
            credentials = service_account.Credentials.from_service_account_file(
                settings.GEE_KEY_FILE,
                scopes=["https://www.googleapis.com/auth/earthengine"],
            )
        ee.Initialize(credentials, project="agrosense-495406")
        _initialized = True
        print("✅ GEE initialized successfully")
    except Exception as e:
        print(f"⚠️  GEE initialization skipped: {e}")
```

## GEE Service Account Setup (manual, one-time)

1. Go to GCP Console → IAM → Service Accounts → Create
2. Name: `agrosense-gee`
3. Download JSON key → store in Secret Manager as `GEE_SERVICE_ACCOUNT_JSON`
4. Go to `code.earthengine.google.com` → Settings → Service Accounts → Register the service account email

## Cloud SQL Setup (manual, one-time)

```bash
gcloud sql instances create agrosense-db \
  --database-version=POSTGRES_15 \
  --tier=db-f1-micro \
  --region=us-central1 \
  --no-assign-ip \
  --network=default

gcloud sql databases create agrosense_db --instance=agrosense-db
gcloud sql users create agrosense --instance=agrosense-db --password=CHOOSE_PASSWORD
```

Then run Alembic migrations via Cloud Run Jobs or locally via Cloud SQL Auth Proxy.

## Cloud Run Deploy Command

```bash
gcloud run deploy agrosense-api \
  --image us-central1-docker.pkg.dev/agrosense-495406/agrosense/api:latest \
  --region us-central1 \
  --memory 1Gi \
  --cpu 1 \
  --min-instances 0 \
  --max-instances 3 \
  --add-cloudsql-instances agrosense-495406:us-central1:agrosense-db \
  --set-secrets="DATABASE_URL=DATABASE_URL:latest,GMAIL_USER=GMAIL_USER:latest,GMAIL_APP_PASSWORD=GMAIL_APP_PASSWORD:latest,ADMIN_EMAIL=ADMIN_EMAIL:latest,GEE_SERVICE_ACCOUNT_JSON=GEE_SERVICE_ACCOUNT_JSON:latest,SECRET_KEY=SECRET_KEY:latest" \
  --allow-unauthenticated
```

## Data Flow

```
Developer pushes to GitHub
  → docker build -t ...agrosense/api:latest .
  → docker push to Artifact Registry
  → gcloud run deploy (or manual trigger)
  → Cloud Run pulls new image, zero-downtime rollout
  → Flutter app hits https://agrosense-api-xyz.run.app
```

## Out of Scope

- CI/CD pipeline (manual deploy is fine for demo)
- Custom domain
- Database backups (demo scale, fresh DB is fine)
- Flutter app (separate sub-project)
