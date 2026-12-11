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
