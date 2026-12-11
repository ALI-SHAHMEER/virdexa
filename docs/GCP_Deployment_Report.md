# Virdexa — Cloud Deployment Documentation

**Project:** Virdexa — Satellite-Based AI Crop Monitoring System  
**Institution:** Sindh Madressatul Islam University (SMIU)  
**Deployment Platform:** Google Cloud Platform (GCP)  
**Live API URL:** https://agrosense-api-278864526227.us-central1.run.app  
**Date:** May 2026  

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Local Project Preparation](#2-local-project-preparation)
3. [Setting Up Google Cloud Platform](#3-setting-up-google-cloud-platform)
4. [Installing Required Tools](#4-installing-required-tools)
5. [Authentication and Configuration](#5-authentication-and-configuration)
6. [Preparing the Application for Deployment](#6-preparing-the-application-for-deployment)
7. [Building the Docker Image](#7-building-the-docker-image)
8. [Uploading the Image to Google Cloud](#8-uploading-the-image-to-google-cloud)
9. [Deploying the Application](#9-deploying-the-application)
10. [Domain and HTTPS Configuration](#10-domain-and-https-configuration)
11. [Testing and Verification](#11-testing-and-verification)
12. [Monitoring and Maintenance](#12-monitoring-and-maintenance)
13. [Challenges and Solutions](#13-challenges-and-solutions)
14. [Final Deployment Outcome](#14-final-deployment-outcome)
15. [Deployment Architecture Overview](#15-deployment-architecture-overview)
16. [Security Recommendations](#16-security-recommendations)
17. [Best Practices Applied](#17-best-practices-applied)

---

## 1. Project Overview

Virdexa is a satellite-based AI crop monitoring system built for Pakistani farmers. It uses Google Earth Engine (GEE) to fetch real Sentinel-2 satellite imagery and applies machine learning models to predict crop stress, irrigation needs, yield forecasts, soil health, and variable rate application (VRA) zones.

**Technology Stack:**

| Layer | Technology |
|---|---|
| Backend API | FastAPI (Python 3.11) |
| Database | PostgreSQL 15 with PostGIS extension |
| Machine Learning | scikit-learn, XGBoost, NumPy, Pandas |
| Remote Sensing | Google Earth Engine Python SDK |
| Authentication | JWT tokens via python-jose and passlib |
| Cloud Platform | Google Cloud Platform |
| Containerisation | Docker |

**Project Folder Structure:**

```
agrosense/
├── app/
│   ├── core/           # Config, security, settings
│   ├── ml/             # ML models and predictor logic
│   ├── routers/        # API route handlers (auth, farms, fields, ml, etc.)
│   ├── services/       # GEE authentication, pipeline, Sentinel-2
│   ├── database.py     # SQLAlchemy engine and session
│   ├── models.py       # Database ORM models
│   └── main.py         # FastAPI app entry point
├── alembic/            # Database migration scripts
├── desktop/            # PyQt6 desktop application
├── tests/              # Automated test suite (227 tests)
├── secrets/            # GEE service account key (not committed to git)
├── docs/               # Project documentation and specs
├── Dockerfile          # Container build instructions
├── .dockerignore       # Files excluded from Docker build
├── requirements.txt    # Python dependencies for production
├── environment.yml     # Conda environment for local development
└── .env                # Local environment variables (not committed)
```

---

## 2. Local Project Preparation

### 2.1 How the Application Was Developed and Tested Locally

Virdexa was developed using a local FastAPI server connected to a local PostgreSQL database (with PostGIS extension). The development environment used Conda to manage Python packages because the project has complex geospatial dependencies (rasterio, geoalchemy2, shapely) that install more reliably through Conda than pip alone.

The application was run locally with:

```bash
# Activate the Conda environment
conda activate agrosense

# Start the FastAPI server on port 8000
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

The API was accessible at `http://localhost:8000` and the interactive Swagger documentation at `http://localhost:8000/docs`.

An automated test suite of **227 tests** covered all API endpoints, ML model predictions, email alerts, boundary painting, i18n, weather rules, and security:

```bash
conda run -n agrosense python -m pytest tests/ -v
# Result: 227 passed
```

### 2.2 Installing Dependencies

For local development, dependencies were managed using a Conda environment file (`environment.yml`):

```bash
# Create the environment from the file
conda env create -f environment.yml

# Activate it
conda activate agrosense
```

For the Docker container (production), a separate `requirements.txt` was created containing only the pip-installable packages the backend needs at runtime (the desktop PyQt6 app and development tools were excluded):

```
fastapi==0.111.0
uvicorn[standard]==0.29.0
sqlalchemy==2.0.30
alembic==1.13.1
psycopg2-binary==2.9.9
geoalchemy2==0.15.1
python-jose[cryptography]==3.3.0
passlib[bcrypt]==1.7.4
bcrypt==3.2.2
numpy==1.26.4
scikit-learn==1.4.2
xgboost==2.0.3
earthengine-api==0.1.403
shapely==2.0.4
... (full list in requirements.txt)
```

### 2.3 Managing Environment Variables

All sensitive configuration (database credentials, email passwords, GEE key path, JWT secret) was stored in a `.env` file that was never committed to git (listed in `.gitignore`):

```
# .env (local development — never committed to git)
DATABASE_URL=postgresql://agrosense_user:password@localhost:5432/agrosense_db
SECRET_KEY=your-jwt-secret-key
GMAIL_USER=areo5459@gmail.com
GMAIL_APP_PASSWORD=xxxx xxxx xxxx xxxx
GEE_KEY_FILE=secrets/gee-key.json
```

The application used `pydantic-settings` to load these values automatically:

```python
# app/core/config.py
from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env")
    DATABASE_URL: str = "postgresql://..."
    SECRET_KEY: str = "change-me"
    GEE_SERVICE_ACCOUNT_JSON: str = ""  # populated from Secret Manager on Cloud Run
    ...

settings = Settings()
```

### 2.4 Running the Project Locally Before Deployment

Before attempting cloud deployment, all systems were verified locally:

```bash
# Run all tests
conda run -n agrosense python -m pytest tests/ -v
# Expected: 227 passed

# Start the server
conda run -n agrosense uvicorn app.main:app --reload

# Manually test health endpoint
curl http://localhost:8000/health
# Returns: {"status":"ok","app":"Virdexa","version":"1.0.0"}
```

---

## 3. Setting Up Google Cloud Platform

### 3.1 Creating a Google Cloud Account

A Google Cloud account was created at https://cloud.google.com. New accounts receive **$300 USD in free credits** valid for 90 days, which is sufficient to run a demo-scale deployment for several months.

### 3.2 Creating a GCP Project

A project named **agrosense** was created through the GCP Console (https://console.cloud.google.com). The project was automatically assigned the ID `agrosense-495406`. This project ID is globally unique and used in all deployment commands.

### 3.3 Enabling Billing

Billing was linked to the project through the GCP Console under **Billing → Link a billing account**. Without billing enabled, most GCP services (Cloud Run, Cloud SQL, Artifact Registry) cannot be used, even with free credits.

### 3.4 Enabling Required APIs and Services

GCP services must be explicitly enabled before use. The following APIs were enabled in a single command:

```bash
gcloud services enable \
  run.googleapis.com \
  sqladmin.googleapis.com \
  artifactregistry.googleapis.com \
  secretmanager.googleapis.com \
  cloudbuild.googleapis.com \
  --project=agrosense-495406
```

| API | Purpose |
|---|---|
| `run.googleapis.com` | Cloud Run (serverless container hosting) |
| `sqladmin.googleapis.com` | Cloud SQL (managed PostgreSQL database) |
| `artifactregistry.googleapis.com` | Store Docker images |
| `secretmanager.googleapis.com` | Securely store environment variables |
| `cloudbuild.googleapis.com` | Build Docker images in the cloud |

---

## 4. Installing Required Tools

### 4.1 Installing Google Cloud SDK (gcloud CLI)

The Google Cloud SDK provides the `gcloud` command-line tool for interacting with all GCP services.

```bash
# Download and run the installer
curl https://sdk.cloud.google.com | bash

# Restart the shell to apply PATH changes
exec -l $SHELL

# Initialise and log in
gcloud init
```

**Verify installation:**

```bash
gcloud --version
# Google Cloud SDK 569.0.0
```

### 4.2 Installing Docker

Docker was already installed on the development machine. Docker is used to build the container image that runs on Cloud Run.

```bash
# Verify Docker installation
docker --version
# Docker version 24.x.x

# Verify Docker is running
docker ps
```

### 4.3 Installing Git

Git was used to version-control the codebase and push to GitHub.

```bash
git --version
# git version 2.x.x
```

### 4.4 Verifying All Tools

```bash
gcloud --version   # Google Cloud SDK installed
docker --version   # Docker installed
git --version      # Git installed
python --version   # Python 3.11 (via Conda)
```

---

## 5. Authentication and Configuration

### 5.1 Logging into Google Cloud

```bash
gcloud auth login
```

This opens a browser window where you log in with your Google account. After authentication, `gcloud` commands run with your account's permissions.

### 5.2 Setting the Active Project

```bash
gcloud config set project agrosense-495406
```

This tells `gcloud` which GCP project to target for all subsequent commands.

### 5.3 Configuring Docker for Google Cloud

Docker must be configured to authenticate with Google's Artifact Registry before images can be pushed:

```bash
gcloud auth configure-docker us-central1-docker.pkg.dev
# Output: Docker configuration file updated.
```

This writes authentication credentials into Docker's config file so that `docker push` to Artifact Registry works without a separate login step.

---

## 6. Preparing the Application for Deployment

### 6.1 Creating the Dockerfile

A `Dockerfile` was created at the project root. It tells Docker how to build a container image of the FastAPI application:

```dockerfile
FROM python:3.11-slim

WORKDIR /app

# Install system libraries required by psycopg2 and rasterio
RUN apt-get update && apt-get install -y --no-install-recommends \
    libpq-dev gcc libgdal-dev && \
    rm -rf /var/lib/apt/lists/*

# Install Python dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy the application code
COPY . .

# Cloud Run expects the app to listen on port 8080
ENV PORT=8080
EXPOSE 8080

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8080"]
```

**Key decisions explained:**

- `python:3.11-slim` — lightweight base image that matches the development Python version
- `libpq-dev` — required by psycopg2 to connect to PostgreSQL
- `libgdal-dev` — required by rasterio and geoalchemy2 for geospatial operations
- Port `8080` — Cloud Run routes traffic to this port by default

### 6.2 Creating requirements.txt

A production `requirements.txt` was generated from the Conda environment, containing only the packages the backend API needs at runtime. Desktop application packages (PyQt6) and development tools were excluded to keep the container image small.

### 6.3 Updating GEE Authentication for Cloud Run

**The key challenge:** Locally, Google Earth Engine (GEE) authenticates using a JSON key file stored on disk. On Cloud Run, there is no persistent filesystem — credentials must come from environment variables.

The `gee_auth.py` module was updated to detect which environment it is running in:

```python
# app/services/gee_auth.py
def init_gee():
    json_str = settings.GEE_SERVICE_ACCOUNT_JSON
    if json_str:
        # Cloud Run path: load credentials from JSON string in env var
        info = json.loads(json_str)
        credentials = service_account.Credentials.from_service_account_info(
            info, scopes=["https://www.googleapis.com/auth/earthengine"]
        )
    else:
        # Local development path: load from key file on disk
        credentials = service_account.Credentials.from_service_account_file(
            settings.GEE_KEY_FILE,
            scopes=["https://www.googleapis.com/auth/earthengine"]
        )
    ee.Initialize(credentials, project="agrosense-495406")
```

This means local development continues to work unchanged, while Cloud Run automatically uses the env var path.

### 6.4 Updating CORS Configuration

The API originally only allowed requests from `localhost:3000` and `localhost:5173`. For the Flutter iPad app to call the live API from any network, CORS was opened:

```python
# app/main.py
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],       # Allow requests from any origin (Flutter app)
    allow_credentials=False,   # Must be False when allow_origins=["*"]
    allow_methods=["*"],
    allow_headers=["*"],
)
```

### 6.5 Creating .dockerignore

A `.dockerignore` file prevents sensitive and unnecessary files from being copied into the container image:

```
.env
.env.*
secrets/
__pycache__/
*.pyc
tests/
desktop/
docs/
*.pdf
.git/
venv/
```

This is critical for security — it ensures the `.env` file and `secrets/` folder (containing the GEE key) never end up inside the Docker image.

---

## 7. Building the Docker Image

### 7.1 The Docker Build Process

Docker builds an image by executing each instruction in the Dockerfile sequentially. Each instruction creates a new layer in the image.

```bash
# Build the image and tag it with the Artifact Registry path
docker build -t us-central1-docker.pkg.dev/agrosense-495406/agrosense/api:latest .
```

**What happens during the build:**

1. `FROM python:3.11-slim` — downloads the base image (~150MB)
2. `RUN apt-get install ...` — installs system libraries
3. `COPY requirements.txt .` — copies the dependency list
4. `RUN pip install ...` — downloads and installs all Python packages (~800MB total)
5. `COPY . .` — copies the application source code
6. The final image is ready

**Build output (truncated):**
```
#11 exporting to image
#11 naming to ...agrosense/api:latest done
#11 DONE 50.8s
```

Docker caches each layer. On subsequent builds, layers that have not changed are reused, making rebuilds much faster. Only the `COPY . .` layer (application code) needs to rebuild on most deployments.

---

## 8. Uploading the Image to Google Cloud

### 8.1 Creating the Artifact Registry Repository

Before pushing an image, a repository must exist in Artifact Registry:

```bash
gcloud artifacts repositories create agrosense \
  --repository-format=docker \
  --location=us-central1 \
  --project=agrosense-495406
# Output: Created repository [agrosense].
```

### 8.2 Tagging the Docker Image

The image was tagged with the full Artifact Registry path during the build step:

```
us-central1-docker.pkg.dev/agrosense-495406/agrosense/api:latest
│                           │                │         │    │
│                           │                │         │    └── tag
│                           │                │         └── image name
│                           │                └── repository name
│                           └── GCP project ID
└── Artifact Registry region
```

### 8.3 Pushing the Image

```bash
docker push us-central1-docker.pkg.dev/agrosense-495406/agrosense/api:latest
```

Docker uploads each layer to Artifact Registry. Layers already present in the registry are skipped, making subsequent pushes fast.

**Output:**
```
5b4d6ff92fc4: Pushed
9d7287a17135: Pushed
latest: digest: sha256:4dd17aab2ed3...
```

---

## 9. Deploying the Application

### 9.1 Creating Cloud SQL (Managed PostgreSQL)

Instead of running PostgreSQL inside the container (which would lose data on restarts), a dedicated managed database was created:

```bash
gcloud sql instances create agrosense-db \
  --database-version=POSTGRES_15 \
  --tier=db-f1-micro \
  --region=us-central1 \
  --project=agrosense-495406
```

**Configuration explained:**

| Parameter | Value | Reason |
|---|---|---|
| `--database-version` | POSTGRES_15 | Latest stable PostgreSQL |
| `--tier` | db-f1-micro | Smallest tier — 1 shared vCPU, 614MB RAM. Sufficient for demo. |
| `--region` | us-central1 | Same region as Cloud Run to minimise latency |

Then the database and user were created:

```bash
gcloud sql databases create agrosense_db --instance=agrosense-db
gcloud sql users create agrosense --instance=agrosense-db --password=<DB_PASSWORD>
```

**Enabling PostGIS:** Virdexa stores farm locations and field boundaries as geographic data (latitude/longitude polygons). This requires the PostGIS extension for PostgreSQL. It was enabled by connecting directly to the database:

```python
import psycopg2
conn = psycopg2.connect("postgresql://agrosense:<DB_PASSWORD>@<DB_HOST>/agrosense_db")
conn.autocommit = True
cur = conn.cursor()
cur.execute("CREATE EXTENSION IF NOT EXISTS postgis")
```

### 9.2 Running Database Migrations

Alembic (a database migration tool) was used to create all the tables in the Cloud SQL database. The machine's public IP was temporarily authorised to connect directly:

```bash
# Temporarily allow current machine's IP to connect
gcloud sql instances patch agrosense-db --authorized-networks=223.123.106.98/32

# Run migrations
DATABASE_URL="postgresql://agrosense:<DB_PASSWORD>@<DB_HOST>/agrosense_db" \
  alembic upgrade head
# Output: Running upgrade -> c8461bc78170, initial schema

# Remove the IP authorisation (security cleanup)
gcloud sql instances patch agrosense-db --clear-authorized-networks
```

### 9.3 Storing Secrets in Secret Manager

All sensitive configuration values were stored in Google Cloud Secret Manager instead of hardcoding them or passing them as plain environment variables:

```bash
# Database connection string (Cloud SQL socket format)
echo -n "postgresql://agrosense:<DB_PASSWORD>@/agrosense_db?host=/cloudsql/agrosense-495406:us-central1:agrosense-db" | \
  gcloud secrets create DATABASE_URL --data-file=-

# Gmail credentials for email alerts
echo -n "areo5459@gmail.com" | gcloud secrets create GMAIL_USER --data-file=-
echo -n "kype dsvg yzst ljyw" | gcloud secrets create GMAIL_APP_PASSWORD --data-file=-

# GEE service account JSON key (full file contents)
gcloud secrets create GEE_SERVICE_ACCOUNT_JSON --data-file=secrets/gee-key-cloud.json

# JWT signing secret
echo -n "<SECRET_KEY>" | gcloud secrets create SECRET_KEY --data-file=-
```

### 9.4 Granting IAM Permissions

The Cloud Run service runs as the project's default compute service account. It was granted permission to read secrets and connect to Cloud SQL:

```bash
PROJECT_NUMBER=$(gcloud projects describe agrosense-495406 --format="value(projectNumber)")
SA_EMAIL="${PROJECT_NUMBER}-compute@developer.gserviceaccount.com"

# Allow Cloud Run to read secrets
gcloud projects add-iam-policy-binding agrosense-495406 \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/secretmanager.secretAccessor"

# Allow Cloud Run to connect to Cloud SQL
gcloud projects add-iam-policy-binding agrosense-495406 \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/cloudsql.client"
```

### 9.5 Deploying to Cloud Run

Cloud Run is Google's serverless container platform. It runs the Docker container on demand, scales to zero when idle, and scales up automatically under load:

```bash
gcloud run deploy agrosense-api \
  --image=us-central1-docker.pkg.dev/agrosense-495406/agrosense/api:latest \
  --region=us-central1 \
  --memory=1Gi \
  --cpu=1 \
  --min-instances=0 \
  --max-instances=3 \
  --add-cloudsql-instances=agrosense-495406:us-central1:agrosense-db \
  --set-secrets="DATABASE_URL=DATABASE_URL:latest,GMAIL_USER=GMAIL_USER:latest,GMAIL_APP_PASSWORD=GMAIL_APP_PASSWORD:latest,SECRET_KEY=SECRET_KEY:latest,GEE_SERVICE_ACCOUNT_JSON=GEE_SERVICE_ACCOUNT_JSON:latest" \
  --allow-unauthenticated \
  --project=agrosense-495406
```

**Configuration explained:**

| Parameter | Value | Reason |
|---|---|---|
| `--memory` | 1Gi | ML models (RandomForest, XGBoost) and GEE need headroom |
| `--cpu` | 1 | One vCPU is sufficient for demo load |
| `--min-instances` | 0 | Scales to zero when idle — saves credits |
| `--max-instances` | 3 | Caps concurrent instances to control costs |
| `--add-cloudsql-instances` | connection name | Activates the built-in Cloud SQL Auth Proxy — no public DB IP needed |
| `--set-secrets` | all 5 secrets | Injects Secret Manager values as environment variables at startup |
| `--allow-unauthenticated` | — | Makes the API publicly accessible (required for Flutter app) |

**Deployment output:**
```
Service [agrosense-api] has been deployed and is serving 100 percent of traffic.
Service URL: https://agrosense-api-278864526227.us-central1.run.app
```

---

## 10. Domain and HTTPS Configuration

### 10.1 Automatic HTTPS via Cloud Run

One of Cloud Run's major advantages is that **HTTPS is configured automatically**. Cloud Run provisions and manages a TLS/SSL certificate for every deployed service. The auto-generated URL (`https://agrosense-api-278864526227.us-central1.run.app`) is immediately accessible over HTTPS with a valid certificate — no manual SSL configuration required.

### 10.2 Custom Domain (Optional)

For a custom domain (e.g., `api.agrosense.com`), Cloud Run supports domain mapping:

```bash
gcloud run domain-mappings create \
  --service=agrosense-api \
  --domain=api.agrosense.com \
  --region=us-central1
```

After running this command, GCP provides DNS records to add to your domain registrar. Once the DNS propagates, the custom domain automatically gets an SSL certificate via Google-managed Let's Encrypt certificates.

For this deployment, the auto-generated URL was sufficient for the demonstration.

---

## 11. Testing and Verification

### 11.1 Testing the Health Endpoint

Immediately after deployment, the health endpoint was tested:

```bash
curl https://agrosense-api-278864526227.us-central1.run.app/health
# Returns: {"status":"ok","app":"Virdexa","version":"1.0.0"}
```

### 11.2 Testing the API Documentation

FastAPI automatically generates interactive API documentation. This was verified by opening the docs URL in a browser:

```
https://agrosense-api-278864526227.us-central1.run.app/docs
```

The Swagger UI loaded successfully, confirming all 7 routers (auth, farms, fields, predictions, imagery, ml, weather) were accessible.

### 11.3 Testing Authentication

User registration and login were tested end-to-end:

```bash
# Register a new user
curl -X POST https://agrosense-api-278864526227.us-central1.run.app/auth/register \
  -H "Content-Type: application/json" \
  -d '{"email":"areo5459@gmail.com","password":"12345678","name":"Ali Shahmeer"}'
# Returns: {"id":"285d9ba9-...","name":"Ali Shahmeer","email":"areo5459@gmail.com",...}

# Log in and receive a JWT token
curl -X POST https://agrosense-api-278864526227.us-central1.run.app/auth/login \
  -F "username=areo5459@gmail.com" -F "password=12345678"
# Returns: {"access_token":"eyJhbGci...","token_type":"bearer"}
```

### 11.4 Checking Application Logs

Cloud Run logs were checked for errors:

```bash
gcloud logging read \
  "resource.type=cloud_run_revision AND resource.labels.service_name=agrosense-api" \
  --limit=20 \
  --format="value(textPayload)" \
  --project=agrosense-495406
```

Logs confirmed GEE was initialised successfully:
```
✅ GEE initialized successfully
Application startup complete.
```

---

## 12. Monitoring and Maintenance

### 12.1 Using Google Cloud Monitoring

Cloud Run automatically integrates with Google Cloud Monitoring. The following metrics are available at no extra cost in the GCP Console under **Cloud Run → agrosense-api → Metrics**:

- **Request count** — number of API calls per minute
- **Request latency** — response time percentiles (p50, p95, p99)
- **Container instance count** — how many instances are running
- **CPU utilisation** — processor load per instance
- **Memory utilisation** — RAM usage per instance

### 12.2 Updating the Deployment

When application code changes, the deployment is updated with three commands:

```bash
# 1. Rebuild the Docker image
IMAGE="us-central1-docker.pkg.dev/agrosense-495406/agrosense/api:latest"
docker build -t $IMAGE .

# 2. Push the updated image
docker push $IMAGE

# 3. Deploy the new revision
gcloud run deploy agrosense-api --image=$IMAGE --region=us-central1 --project=agrosense-495406
```

Cloud Run performs a **zero-downtime rollout** — the new revision serves traffic only after it passes health checks. The previous revision continues serving requests until the new one is ready.

### 12.3 Scaling

Cloud Run scales automatically based on incoming requests:

- **Scales to zero** when no requests arrive — the service costs nothing when idle
- **Scales up** within ~2 seconds when a request arrives
- **Maximum 3 instances** configured to control costs during the free credit period

To adjust scaling limits:

```bash
gcloud run services update agrosense-api \
  --min-instances=1 \
  --max-instances=10 \
  --region=us-central1
```

Setting `--min-instances=1` eliminates cold starts (the 2-second delay when scaling from zero) at the cost of a small always-on charge.

### 12.4 Managing Secrets

To update a secret (e.g., rotating the Gmail password):

```bash
echo -n "new-app-password" | \
  gcloud secrets versions add GMAIL_APP_PASSWORD --data-file=-
```

Cloud Run automatically picks up the new version on the next container restart.

---

## 13. Challenges and Solutions

### Challenge 1: GEE Service Account Already Existed

**Error:**
```
ERROR: Service account agrosense-gee already exists within project agrosense-495406.
```

**Cause:** The service account had been created previously in a prior setup attempt.

**Solution:** Skip the creation step and go directly to generating a new key:
```bash
gcloud iam service-accounts keys create secrets/gee-key-cloud.json \
  --iam-account=agrosense-gee@agrosense-495406.iam.gserviceaccount.com
```

---

### Challenge 2: GEE Key File Not Found

**Error:**
```
FileNotFoundError: [Errno 2] No such file or directory: 'secrets/gee-key-cloud.json'
```

**Cause:** The `gcloud` key creation command had been run from a different terminal directory (Google Cloud Shell), so the file was saved in Cloud Shell's home directory rather than the local project directory.

**Solution:** Re-run the key creation command with the **full absolute path**:
```bash
gcloud iam service-accounts keys create /home/ali/Agrosense/agrosense/secrets/gee-key-cloud.json \
  --iam-account=agrosense-gee@agrosense-495406.iam.gserviceaccount.com
```

**Lesson learned:** Always use absolute paths with `gcloud` commands that write files locally, especially when switching between terminals.

---

### Challenge 3: Cloud SQL Auth Proxy Failed (No Default Credentials)

**Error:**
```
Error starting proxy: failed to create default credentials: google: could not find default credentials
```

**Cause:** The Cloud SQL Auth Proxy requires Application Default Credentials (ADC) to authenticate. Although `gcloud auth login` was run, the ADC were not configured separately.

**Solution:** Instead of the proxy, the Cloud SQL instance's public IP was temporarily authorised for the migration:
```bash
gcloud sql instances patch agrosense-db --authorized-networks=223.123.106.98/32
DATABASE_URL="postgresql://agrosense:<DB_PASSWORD>@<DB_HOST>/agrosense_db" alembic upgrade head
gcloud sql instances patch agrosense-db --clear-authorized-networks
```

---

### Challenge 4: PostGIS Extension Not Installed

**Error:**
```
psycopg2.errors.UndefinedObject: type "geometry" does not exist
```

**Cause:** The Alembic migration tried to create tables with `geometry` columns (used for storing GPS coordinates), but the PostGIS extension was not installed in the fresh Cloud SQL database.

**Solution:** Manually enable PostGIS before running migrations:
```python
conn = psycopg2.connect("postgresql://agrosense:...@<DB_HOST>/agrosense_db")
conn.autocommit = True
cur = conn.cursor()
cur.execute("CREATE EXTENSION IF NOT EXISTS postgis")
```

---

### Challenge 5: passlib + bcrypt Version Incompatibility

**Error (from Cloud Run logs):**
```
ValueError: password cannot be longer than 72 bytes, truncate manually if necessary
```

**Cause:** `passlib 1.7.4` runs an internal compatibility test using a 74-byte password during startup. `bcrypt 4.x` (installed by pip as the latest version) added a strict validation that raises `ValueError` for passwords exceeding 72 bytes. This broke passlib's startup check.

**Solution:** Pin `bcrypt` to version `3.2.2` in `requirements.txt`, which allows passwords longer than 72 bytes (with silent truncation) and is fully compatible with passlib 1.7.4:

```
# requirements.txt
passlib[bcrypt]==1.7.4
bcrypt==3.2.2          ← added this line
```

Rebuild and redeploy after this fix:
```bash
docker build -t .../api:latest . && docker push .../api:latest
gcloud run deploy agrosense-api --image=.../api:latest --region=us-central1
```

---

### Challenge 6: Register API Returned 422 (Missing Field)

**Error:**
```json
{"detail":[{"type":"missing","loc":["body","name"],"msg":"Field required"}]}
```

**Cause:** The registration endpoint expects a `name` field, but the test command used `full_name` instead.

**Solution:** Use the correct field name:
```bash
curl -X POST .../auth/register \
  -H "Content-Type: application/json" \
  -d '{"email":"...","password":"...","name":"Ali Shahmeer"}'
```

---

## 14. Final Deployment Outcome

The Virdexa backend API is now fully deployed on Google Cloud Platform and publicly accessible at:

**Live API:** `https://agrosense-api-278864526227.us-central1.run.app`  
**API Documentation:** `https://agrosense-api-278864526227.us-central1.run.app/docs`

**What is live:**

| Endpoint Group | Routes | Status |
|---|---|---|
| Authentication | `/auth/register`, `/auth/login`, `/auth/me` | ✅ Live |
| Farms | `/farms/` CRUD | ✅ Live |
| Fields | `/fields/` CRUD | ✅ Live |
| Satellite Imagery | `/imagery/analyze`, `/imagery/field/{id}/bands/{type}` | ✅ Live |
| ML Analysis | `/ml/field/{id}/crop-stress`, `/irrigation`, `/vra-zones`, `/yield`, `/soil`, `/full-analysis` | ✅ Live |
| Weather | `/weather/field/{id}` | ✅ Live |
| Predictions History | `/predictions/field/{id}/ml` | ✅ Live |

**Infrastructure summary:**

| GCP Service | Resource | Monthly Cost |
|---|---|---|
| Cloud Run | agrosense-api | ~$0 (free tier) |
| Cloud SQL | agrosense-db (db-f1-micro) | ~$10 |
| Artifact Registry | agrosense repository | ~$0.10 |
| Secret Manager | 6 secrets | ~$0.06 |
| **Total** | | **~$10–11/month** |

With the $300 GCP free credit, this deployment runs for approximately **25+ months** before any charges apply.

---

## 15. Deployment Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    CLIENT LAYER                              │
│  Flutter iPad App          Desktop PyQt6 App                │
│  (connects via HTTPS)      (connects to localhost:8000)      │
└───────────────────────────┬─────────────────────────────────┘
                            │ HTTPS
                            ▼
┌─────────────────────────────────────────────────────────────┐
│              GOOGLE CLOUD PLATFORM                           │
│                                                             │
│  ┌──────────────────────────────────────────────────────┐   │
│  │  Cloud Run — agrosense-api                           │   │
│  │  Region: us-central1                                 │   │
│  │  Image: Artifact Registry → api:latest               │   │
│  │  Memory: 1Gi  |  CPU: 1  |  Instances: 0–3           │   │
│  │                                                       │   │
│  │  FastAPI Application                                  │   │
│  │  ├── auth router (JWT authentication)                 │   │
│  │  ├── farms router                                     │   │
│  │  ├── fields router                                    │   │
│  │  ├── imagery router (GEE Sentinel-2)                  │   │
│  │  ├── ml router (crop stress, irrigation, yield...)    │   │
│  │  ├── weather router (Open-Meteo integration)          │   │
│  │  └── predictions router                               │   │
│  └─────────────────────────┬────────────────────────────┘   │
│                             │                                │
│          ┌──────────────────┼──────────────────┐            │
│          ▼                  ▼                  ▼            │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────┐  │
│  │  Cloud SQL   │  │   Secret     │  │   Artifact       │  │
│  │  PostgreSQL  │  │   Manager    │  │   Registry       │  │
│  │  + PostGIS   │  │  6 secrets   │  │  Docker images   │  │
│  │  db-f1-micro │  │              │  │                  │  │
│  └──────────────┘  └──────────────┘  └──────────────────┘  │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼ (outbound)
              Google Earth Engine API
              (Sentinel-2 satellite imagery)
```

---

## 16. Security Recommendations

The following security practices were applied in this deployment:

1. **Secrets never in code** — All passwords, API keys, and credentials are stored in Secret Manager, not in the codebase or Docker image. The `.env` file and `secrets/` folder are listed in both `.gitignore` and `.dockerignore`.

2. **No public database IP** — Cloud SQL has no public IP enabled. Cloud Run connects through the Cloud SQL Auth Proxy (a secure Unix socket connection) using `--add-cloudsql-instances`. The public IP was only temporarily enabled for migration, then immediately disabled.

3. **IAM least-privilege** — The Cloud Run service account was granted only the minimum roles needed: `secretmanager.secretAccessor` and `cloudsql.client`. No broader roles were assigned.

4. **JWT token authentication** — All API endpoints (except `/health`, `/docs`, and `/auth/login`) require a valid JWT bearer token. Tokens expire after 60 minutes.

5. **HTTPS enforced** — Cloud Run only accepts HTTPS traffic. There is no HTTP endpoint.

6. **GEE service account scoped** — The GEE service account key has only the `earthengine` scope. It cannot access any other Google service.

**Additional recommendations for production:**

- Set `--min-instances=1` to keep one instance warm and reduce cold starts
- Add Cloud Armor (WAF) for DDoS protection on high-traffic APIs
- Enable Cloud SQL automated backups (`--backup-start-time=02:00`)
- Rotate the JWT `SECRET_KEY` periodically via Secret Manager versioning
- Set `DEBUG=False` in production settings

---

## 17. Best Practices Applied

| Practice | How Applied |
|---|---|
| **Infrastructure as Code** | All GCP resources created via `gcloud` CLI commands (reproducible, documented) |
| **Immutable deployments** | Each deployment pushes a new Docker image tagged `:latest` — rollback is one `gcloud run deploy` command with the previous digest |
| **Separation of concerns** | Application code, database, secrets, and container registry are all separate GCP services |
| **Environment parity** | Docker ensures the container runs the same Python version and packages in development and production |
| **Health checks** | `/health` endpoint returns `{"status":"ok"}` — Cloud Run uses this to verify the container started successfully before routing traffic |
| **Automated testing** | 227 automated tests verified the application before deployment |
| **Zero-downtime deploys** | Cloud Run rolls out new revisions gradually — old revision keeps serving until new one is healthy |
| **Cost optimisation** | `--min-instances=0` scales to zero when idle, saving credits during development and overnight |
| **Dependency pinning** | All packages in `requirements.txt` are pinned to exact versions — no surprise upgrades breaking the build |

---

*This document was prepared as part of the Virdexa Final Year Project (FYP) at Sindh Madressatul Islam University (SMIU), 2025–2026.*
