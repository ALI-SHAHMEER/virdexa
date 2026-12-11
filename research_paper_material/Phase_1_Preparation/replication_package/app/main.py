import os
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from fastapi.responses import FileResponse

from app.routers import auth, farms, fields, predictions
from app.routers.imagery import router as imagery_router
from app.routers.ml import router as ml_router
from app.routers.weather import router as weather_router
from app.services.gee_auth import init_gee

app = FastAPI(
    title="Virdexa API",
    description="Satellite-Based AI Crop Monitoring System for Pakistan",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth.router)
app.include_router(farms.router)
app.include_router(fields.router)
app.include_router(predictions.router)
app.include_router(imagery_router)
app.include_router(ml_router)
app.include_router(weather_router)

@app.on_event("startup")
def startup_event():
    init_gee()

@app.get("/health", tags=["System"])
def health():
    return {"status": "ok", "app": "Virdexa", "version": "1.0.0"}

# Serve Flutter web app from /app/web if present (production Docker build)
_web_dir = os.path.join(os.path.dirname(__file__), "..", "web")
if os.path.isdir(_web_dir):
    @app.get("/", include_in_schema=False)
    def flutter_root():
        return FileResponse(os.path.join(_web_dir, "index.html"))

    app.mount("/", StaticFiles(directory=_web_dir, html=True), name="flutter")
