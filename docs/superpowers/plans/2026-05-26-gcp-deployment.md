# GCP Deployment Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Deploy the Virdexa FastAPI backend to Cloud Run + Cloud SQL so the Flutter iPad app can reach it over a public HTTPS URL.

**Architecture:** Dockerized FastAPI app on Cloud Run (serverless, scales to zero), PostgreSQL on Cloud SQL (db-f1-micro), all secrets in Secret Manager. GEE auth updated to load credentials from a JSON env var instead of a file path so it works on Cloud Run without a mounted filesystem.

**Tech Stack:** Docker, Google Cloud Run, Cloud SQL (PostgreSQL 15), Artifact Registry, Secret Manager, gcloud CLI, earthengine-api service account auth.

---

## File Map

| File | Action |
|---|---|
| `requirements.txt` | Create — pip deps for the container |
| `Dockerfile` | Create — build and run FastAPI on port 8080 |
| `.dockerignore` | Create — exclude secrets, .env, __pycache__, desktop |
| `app/core/config.py` | Modify — add `GEE_SERVICE_ACCOUNT_JSON` setting |
| `app/services/gee_auth.py` | Modify — load from JSON env var when present |
| `app/main.py` | Modify — CORS allow all origins |

---

### Task 1: Create requirements.txt

**Files:**
- Create: `requirements.txt`

- [ ] **Step 1: Create requirements.txt**

```
fastapi==0.111.0
uvicorn[standard]==0.29.0
python-multipart==0.0.9
sqlalchemy==2.0.30
alembic==1.13.1
psycopg2-binary==2.9.9
geoalchemy2==0.15.1
python-jose[cryptography]==3.3.0
passlib[bcrypt]==1.7.4
pydantic==2.7.1
pydantic-settings==2.2.1
python-dotenv==1.0.1
numpy==1.26.4
pandas==2.2.2
scikit-learn==1.4.2
xgboost==2.0.3
earthengine-api==0.1.403
rasterio==1.3.10
httpx==0.27.0
python-dateutil==2.9.0
requests==2.31.0
shapely==2.0.4
```

- [ ] **Step 2: Verify it parses cleanly**

```bash
pip install --dry-run -r requirements.txt 2>&1 | tail -5
```

Expected: no errors (lines like "Would install ..." or already satisfied).

- [ ] **Step 3: Commit**

```bash
git add requirements.txt
git commit -m "build: add requirements.txt for Docker container"
```

---

### Task 2: Create Dockerfile and .dockerignore

**Files:**
- Create: `Dockerfile`
- Create: `.dockerignore`

- [ ] **Step 1: Create Dockerfile**

```dockerfile
FROM python:3.11-slim

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    libpq-dev gcc libgdal-dev && \
    rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

ENV PORT=8080
EXPOSE 8080

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8080"]
```

- [ ] **Step 2: Create .dockerignore**

```
.env
.env.*
secrets/
__pycache__/
*.pyc
*.pyo
.pytest_cache/
tests/
desktop/
docs/
*.pdf
.git/
venv/
.venv/
*.egg-info/
dist/
build/
```

- [ ] **Step 3: Test the Docker build locally**

```bash
docker build -t agrosense-api:local .
```

Expected: `Successfully built <image-id>` with no errors. This takes 3–5 minutes on first run (downloading base image + installing packages).

- [ ] **Step 4: Test the container starts**

```bash
docker run --rm -p 8080:8080 \
  -e DATABASE_URL="postgresql://agrosense_user:yourpassword@host.docker.internal:5432/agrosense_db" \
  -e SECRET_KEY="test-key-for-local" \
  -e GMAIL_USER="" \
  -e GMAIL_APP_PASSWORD="" \
  agrosense-api:local
```

Expected: uvicorn starts and logs `Application startup complete`. Hit Ctrl+C to stop.

- [ ] **Step 5: Commit**

```bash
git add Dockerfile .dockerignore
git commit -m "build: add Dockerfile and .dockerignore for Cloud Run"
```

---

### Task 3: Update gee_auth.py to support JSON env var

**Files:**
- Modify: `app/core/config.py`
- Modify: `app/services/gee_auth.py`
- Test: `tests/test_gee_auth.py`

- [ ] **Step 1: Write the failing test**

Create `tests/test_gee_auth.py`:

```python
"""Unit tests for GEE auth — verifies JSON env var path is used on Cloud Run."""
import json
import sys
import unittest.mock as mock
sys.path.insert(0, ".")


FAKE_SA = {
    "type": "service_account",
    "project_id": "agrosense-495406",
    "private_key_id": "abc123",
    "private_key": "-----BEGIN RSA PRIVATE KEY-----\nMIIEowIBAAKCAQEA\n-----END RSA PRIVATE KEY-----\n",
    "client_email": "agrosense-gee@agrosense-495406.iam.gserviceaccount.com",
    "client_id": "123456",
    "auth_uri": "https://accounts.google.com/o/oauth2/auth",
    "token_uri": "https://oauth2.googleapis.com/token",
}


def test_json_env_var_calls_from_service_account_info():
    """When GEE_SERVICE_ACCOUNT_JSON is set, use from_service_account_info."""
    import importlib
    import app.services.gee_auth as gee_mod

    gee_mod._initialized = False

    with mock.patch.dict("os.environ", {"GEE_SERVICE_ACCOUNT_JSON": json.dumps(FAKE_SA)}):
        with mock.patch("app.core.config.settings.GEE_SERVICE_ACCOUNT_JSON",
                        json.dumps(FAKE_SA)):
            with mock.patch("google.oauth2.service_account.Credentials"
                            ".from_service_account_info") as mock_info:
                with mock.patch("google.oauth2.service_account.Credentials"
                                ".from_service_account_file") as mock_file:
                    with mock.patch("ee.Initialize"):
                        mock_info.return_value = mock.MagicMock()
                        gee_mod.init_gee()
                        mock_info.assert_called_once()
                        mock_file.assert_not_called()
    gee_mod._initialized = False


def test_file_path_used_when_no_json_env_var():
    """When GEE_SERVICE_ACCOUNT_JSON is empty, fall back to file path."""
    import app.services.gee_auth as gee_mod

    gee_mod._initialized = False

    with mock.patch("app.core.config.settings.GEE_SERVICE_ACCOUNT_JSON", ""):
        with mock.patch("google.oauth2.service_account.Credentials"
                        ".from_service_account_file") as mock_file:
            with mock.patch("ee.Initialize"):
                mock_file.return_value = mock.MagicMock()
                gee_mod.init_gee()
                mock_file.assert_called_once()
    gee_mod._initialized = False
```

- [ ] **Step 2: Run test to verify it fails**

```bash
conda run -n agrosense python -m pytest tests/test_gee_auth.py -v
```

Expected: FAIL — `test_json_env_var_calls_from_service_account_info` fails because `gee_auth.py` doesn't check `GEE_SERVICE_ACCOUNT_JSON` yet.

- [ ] **Step 3: Update config.py — add GEE_SERVICE_ACCOUNT_JSON**

In `app/core/config.py`, add one line to the Settings class after `GEE_KEY_FILE`:

```python
    # GEE
    GEE_SERVICE_ACCOUNT: str = ""
    GEE_KEY_FILE: str = "secrets/gee-key.json"
    GEE_SERVICE_ACCOUNT_JSON: str = ""   # ← add this line
    # Email Alerts
```

- [ ] **Step 4: Update gee_auth.py**

Replace the entire contents of `app/services/gee_auth.py` with:

```python
"""
GEE Authentication & Initialization
Call init_gee() once at app startup.

On Cloud Run: set GEE_SERVICE_ACCOUNT_JSON env var to the full JSON key file contents.
Local dev: keep secrets/gee-key.json and leave GEE_SERVICE_ACCOUNT_JSON empty.
"""
import json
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
                info,
                scopes=["https://www.googleapis.com/auth/earthengine"],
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

- [ ] **Step 5: Run tests to verify they pass**

```bash
conda run -n agrosense python -m pytest tests/test_gee_auth.py -v
```

Expected: 2 passed.

- [ ] **Step 6: Run full suite to check no regressions**

```bash
conda run -n agrosense python -m pytest tests/ -v --tb=short 2>&1 | tail -10
```

Expected: all previously passing tests still pass.

- [ ] **Step 7: Commit**

```bash
git add app/core/config.py app/services/gee_auth.py tests/test_gee_auth.py
git commit -m "feat: support GEE service account JSON env var for Cloud Run"
```

---

### Task 4: Update CORS to allow Flutter app

**Files:**
- Modify: `app/main.py`

- [ ] **Step 1: Update allow_origins in main.py**

In `app/main.py`, replace the existing `CORSMiddleware` block:

```python
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)
```

Note: `allow_credentials` must be `False` when `allow_origins=["*"]` — this is a browser CORS rule. Flutter HTTP clients are not browsers so this has no effect on the app.

- [ ] **Step 2: Run the API tests to verify CORS change didn't break anything**

```bash
conda run -n agrosense python -m pytest tests/test_api.py -v --tb=short 2>&1 | tail -10
```

Expected: all tests pass.

- [ ] **Step 3: Commit**

```bash
git add app/main.py
git commit -m "fix: allow all origins in CORS for Flutter iPad app"
```

---

### Task 5: GEE Service Account setup (manual — one-time)

**No files changed.** These are GCP console + CLI steps you do once.

- [ ] **Step 1: Create the service account**

```bash
gcloud iam service-accounts create agrosense-gee \
  --display-name="Virdexa GEE" \
  --project=agrosense-495406
```

Expected output: `Created service account [agrosense-gee]`.

- [ ] **Step 2: Download the JSON key**

```bash
gcloud iam service-accounts keys create secrets/gee-key-cloud.json \
  --iam-account=agrosense-gee@agrosense-495406.iam.gserviceaccount.com
```

Expected: `created key [...] of type [json]`. File saved to `secrets/gee-key-cloud.json`.

- [ ] **Step 3: Register the service account with Earth Engine**

Go to: https://code.earthengine.google.com/

1. Click the gear icon (top right) → **Settings**
2. Under **Service Accounts**, click **Register a service account**
3. Enter: `agrosense-gee@agrosense-495406.iam.gserviceaccount.com`
4. Click **Register** — you should see it listed as a registered service account

This step is required — GEE blocks service accounts that haven't been explicitly registered even if they have valid credentials.

- [ ] **Step 4: Verify the key file was created**

```bash
cat secrets/gee-key-cloud.json | python3 -c "import json,sys; d=json.load(sys.stdin); print('✅ SA:', d['client_email'])"
```

Expected: `✅ SA: agrosense-gee@agrosense-495406.iam.gserviceaccount.com`

---

### Task 6: GCP Infrastructure setup (manual — one-time)

**No files changed.** Run these commands once to create Cloud SQL, Artifact Registry, and Secret Manager secrets.

- [ ] **Step 1: Enable required GCP APIs**

```bash
gcloud services enable \
  run.googleapis.com \
  sqladmin.googleapis.com \
  artifactregistry.googleapis.com \
  secretmanager.googleapis.com \
  cloudbuild.googleapis.com \
  --project=agrosense-495406
```

Expected: `Operation finished successfully.`

- [ ] **Step 2: Create Artifact Registry repo**

```bash
gcloud artifacts repositories create agrosense \
  --repository-format=docker \
  --location=us-central1 \
  --project=agrosense-495406
```

Expected: `Created repository [agrosense]`.

- [ ] **Step 3: Create Cloud SQL instance** (takes 3–5 minutes)

```bash
gcloud sql instances create agrosense-db \
  --database-version=POSTGRES_15 \
  --tier=db-f1-micro \
  --region=us-central1 \
  --no-assign-ip \
  --network=default \
  --project=agrosense-495406
```

Expected: `Created [https://sqladmin.googleapis.com/...agrosense-db]`.

- [ ] **Step 4: Create the database and user**

```bash
gcloud sql databases create agrosense_db --instance=agrosense-db --project=agrosense-495406

gcloud sql users create agrosense \
  --instance=agrosense-db \
  --password=<DB_PASSWORD> \
  --project=agrosense-495406
```

Expected: `Created database [agrosense_db]` and `Created user [agrosense]`.

- [ ] **Step 5: Store secrets in Secret Manager**

Run each command. Replace values in `[...]` with your actual values from `.env`.

```bash
# Database URL (Cloud SQL socket path format for Cloud Run)
echo -n "postgresql://agrosense:<DB_PASSWORD>@/agrosense_db?host=/cloudsql/agrosense-495406:us-central1:agrosense-db" | \
  gcloud secrets create DATABASE_URL --data-file=- --project=agrosense-495406

# Gmail credentials
echo -n "areo5459@gmail.com" | \
  gcloud secrets create GMAIL_USER --data-file=- --project=agrosense-495406

echo -n "kype dsvg yzst ljyw" | \
  gcloud secrets create GMAIL_APP_PASSWORD --data-file=- --project=agrosense-495406

echo -n "areo5459@gmail.com" | \
  gcloud secrets create ADMIN_EMAIL --data-file=- --project=agrosense-495406

# JWT secret key (generate a strong one)
echo -n "<SECRET_KEY>" | \
  gcloud secrets create SECRET_KEY --data-file=- --project=agrosense-495406

# GEE service account JSON (the full file contents)
gcloud secrets create GEE_SERVICE_ACCOUNT_JSON \
  --data-file=secrets/gee-key-cloud.json \
  --project=agrosense-495406
```

Expected: each command prints `Created secret [NAME]`.

- [ ] **Step 6: Grant Cloud Run service account access to secrets and Cloud SQL**

```bash
# Get the Cloud Run service account email
PROJECT_NUMBER=$(gcloud projects describe agrosense-495406 --format="value(projectNumber)")
SA_EMAIL="${PROJECT_NUMBER}-compute@developer.gserviceaccount.com"

# Grant Secret Manager access
gcloud projects add-iam-policy-binding agrosense-495406 \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/secretmanager.secretAccessor"

# Grant Cloud SQL access
gcloud projects add-iam-policy-binding agrosense-495406 \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/cloudsql.client"
```

Expected: `Updated IAM policy for project [agrosense-495406]`.

---

### Task 7: Build and push Docker image, deploy to Cloud Run

- [ ] **Step 1: Configure Docker to use Artifact Registry**

```bash
gcloud auth configure-docker us-central1-docker.pkg.dev
```

Expected: `Docker configuration file updated.`

- [ ] **Step 2: Build and push the image**

```bash
IMAGE="us-central1-docker.pkg.dev/agrosense-495406/agrosense/api:latest"

docker build -t $IMAGE .
docker push $IMAGE
```

Expected: push completes with `latest: digest: sha256:...`

- [ ] **Step 3: Deploy to Cloud Run**

```bash
gcloud run deploy agrosense-api \
  --image=us-central1-docker.pkg.dev/agrosense-495406/agrosense/api:latest \
  --region=us-central1 \
  --memory=1Gi \
  --cpu=1 \
  --min-instances=0 \
  --max-instances=3 \
  --add-cloudsql-instances=agrosense-495406:us-central1:agrosense-db \
  --set-secrets="DATABASE_URL=DATABASE_URL:latest,GMAIL_USER=GMAIL_USER:latest,GMAIL_APP_PASSWORD=GMAIL_APP_PASSWORD:latest,ADMIN_EMAIL=ADMIN_EMAIL:latest,SECRET_KEY=SECRET_KEY:latest,GEE_SERVICE_ACCOUNT_JSON=GEE_SERVICE_ACCOUNT_JSON:latest" \
  --allow-unauthenticated \
  --project=agrosense-495406
```

Expected: ends with `Service URL: https://agrosense-api-XXXX-uc.a.run.app` — **save this URL**, it's what the Flutter app will use.

---

### Task 8: Run database migrations on Cloud Run

Alembic migrations must run once against the Cloud SQL database. Use the Cloud SQL Auth Proxy locally to connect.

- [ ] **Step 1: Download Cloud SQL Auth Proxy**

```bash
curl -o cloud-sql-proxy https://storage.googleapis.com/cloud-sql-connectors/cloud-sql-proxy/v2.11.4/cloud-sql-proxy.linux.amd64
chmod +x cloud-sql-proxy
```

- [ ] **Step 2: Start the proxy in the background**

```bash
./cloud-sql-proxy agrosense-495406:us-central1:agrosense-db --port=5433 &
PROXY_PID=$!
sleep 3
echo "Proxy started: PID $PROXY_PID"
```

Expected: `Listening on 127.0.0.1:5433`

- [ ] **Step 3: Run Alembic migrations through the proxy**

```bash
DATABASE_URL="postgresql://agrosense:<DB_PASSWORD>@127.0.0.1:5433/agrosense_db" \
  conda run -n agrosense alembic upgrade head
```

Expected: Alembic prints each migration step, ends with `Running upgrade ... -> head`.

- [ ] **Step 4: Stop the proxy**

```bash
kill $PROXY_PID
```

---

### Task 9: Verify the live deployment

- [ ] **Step 1: Check the health endpoint**

Replace `YOUR_CLOUD_RUN_URL` with the URL from Task 7 Step 3.

```bash
curl https://YOUR_CLOUD_RUN_URL/health
```

Expected:
```json
{"status":"ok","app":"Virdexa","version":"1.0.0"}
```

- [ ] **Step 2: Check the API docs are accessible**

Open in browser: `https://YOUR_CLOUD_RUN_URL/docs`

Expected: FastAPI Swagger UI loads with all endpoints visible.

- [ ] **Step 3: Test login against the live API**

```bash
curl -X POST https://YOUR_CLOUD_RUN_URL/auth/login \
  -F "username=areo5459@gmail.com" \
  -F "password=12345678"
```

Expected: `{"access_token":"eyJ...","token_type":"bearer"}`

- [ ] **Step 4: Register the app URL in desktop/api.py for reference**

In `desktop/api.py`, add the Cloud Run URL as a comment so it's easy to find when configuring Flutter:

```python
# Cloud Run API URL (production): https://YOUR_CLOUD_RUN_URL
BASE = os.getenv("API_URL", "http://localhost:8000")
```

- [ ] **Step 5: Final commit**

```bash
git add desktop/api.py
git commit -m "config: document Cloud Run API URL in desktop/api.py"
git push
```

---

## Post-deployment: Redeploy after code changes

Whenever you push new code and want to update the live API:

```bash
IMAGE="us-central1-docker.pkg.dev/agrosense-495406/agrosense/api:latest"
docker build -t $IMAGE . && docker push $IMAGE
gcloud run deploy agrosense-api --image=$IMAGE --region=us-central1 --project=agrosense-495406
```

The new version goes live in ~30 seconds with zero downtime.
