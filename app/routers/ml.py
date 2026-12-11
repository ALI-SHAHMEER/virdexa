"""
ML Models API Router
POST /ml/field/{field_id}/crop-stress
POST /ml/field/{field_id}/irrigation
POST /ml/field/{field_id}/vra-zones
POST /ml/field/{field_id}/yield
POST /ml/field/{field_id}/soil
POST /ml/field/{field_id}/full-analysis  ← runs all 5 at once
GET  /ml/field/{field_id}/anomaly        ← temporal NDVI anomaly detection
"""
from uuid import UUID
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy.orm import Session
from typing import Optional

from app.database import get_db
from app.models import Farm, Field, MLPrediction, IrrigationRec, YieldPrediction, User
from app.routers.auth import get_current_user
from app.ml.predictor import (
    predict_crop_stress,
    predict_irrigation,
    predict_vra_zone,
    predict_yield,
    predict_soil,
)
from app.utils.email_alerts import send_crop_alert
from app.utils.pdf_export import generate_report

router = APIRouter(prefix="/ml", tags=["ML Models"])


# ── Request schemas ───────────────────────────────────────────────────────────

class WeatherInput(BaseModel):
    temp_celsius: float = 28.0
    rainfall_mm: float = 10.0
    soil_moisture_pct: Optional[float] = None


class YieldInput(BaseModel):
    growing_days: int = 120
    rainfall_mm: float = 200.0
    temp_celsius: float = 26.0


# ── Helper ────────────────────────────────────────────────────────────────────

def _get_field_with_indices(field_id: UUID, user: User, db: Session):
    """Load field + most recent vegetation indices."""
    from app.models import SatelliteImage, VegetationIndex

    field = (
        db.query(Field)
        .join(Farm)
        .filter(Field.id == field_id, Farm.user_id == user.id)
        .first()
    )
    if not field:
        raise HTTPException(status_code=404, detail="Field not found")

    # Get most recent vegetation index record
    latest = (
        db.query(VegetationIndex)
        .join(SatelliteImage)
        .filter(SatelliteImage.field_id == field_id)
        .order_by(VegetationIndex.calculated_at.desc())
        .first()
    )
    if not latest:
        raise HTTPException(
            status_code=400,
            detail="No vegetation indices found for this field. "
                   "Run POST /imagery/analyze first."
        )

    indices = {
        "ndvi":     latest.ndvi,
        "evi":      latest.evi,
        "ndwi":     latest.ndwi,
        "ndre":     latest.ndre,
        "lai":      latest.lai,
        "ndvi_std": latest.ndvi_std,
        "ndvi_min": latest.ndvi_min,
        "ndvi_max": latest.ndvi_max,
    }
    return field, indices


def _save_ml_prediction(db, field_id, model_type, result, confidence):
    pred = MLPrediction(
        field_id=field_id,
        model_type=model_type,
        result_data=result,
        confidence=confidence,
    )
    db.add(pred)
    db.commit()
    return pred


# ── Routes ────────────────────────────────────────────────────────────────────

@router.post("/field/{field_id}/crop-stress")
def run_crop_stress(
    field_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Detect crop health: Healthy / Stressed / Diseased"""
    field, indices = _get_field_with_indices(field_id, current_user, db)
    try:
        result = predict_crop_stress(indices)
    except FileNotFoundError as e:
        raise HTTPException(status_code=503, detail=str(e))

    _save_ml_prediction(db, field_id, "crop_stress", result, result["confidence"])
    return {"field_id": str(field_id), "field_name": field.name, **result}


@router.post("/field/{field_id}/irrigation")
def run_irrigation(
    field_id: UUID,
    weather: WeatherInput = WeatherInput(),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Predict irrigation need and water amount."""
    field, indices = _get_field_with_indices(field_id, current_user, db)
    try:
        result = predict_irrigation(indices, weather.model_dump())
    except FileNotFoundError as e:
        raise HTTPException(status_code=503, detail=str(e))

    # Save irrigation recommendation
    rec = IrrigationRec(
        field_id=field_id,
        soil_moisture_pct=result["soil_moisture_pct"],
        recommendation=result["recommendation"],
        water_amount_mm=result["water_amount_mm"],
    )
    db.add(rec)
    db.commit()
    return {"field_id": str(field_id), "field_name": field.name, **result}


@router.post("/field/{field_id}/vra-zones")
def run_vra_zones(
    field_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Predict fertility zone for variable rate fertiliser application."""
    field, indices = _get_field_with_indices(field_id, current_user, db)
    try:
        result = predict_vra_zone(indices)
    except FileNotFoundError as e:
        raise HTTPException(status_code=503, detail=str(e))

    _save_ml_prediction(db, field_id, "vra_zones", result, result["confidence"])
    return {"field_id": str(field_id), "field_name": field.name, **result}


@router.post("/field/{field_id}/yield")
def run_yield(
    field_id: UUID,
    params: YieldInput = YieldInput(),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Predict crop yield in tons per hectare."""
    field, indices = _get_field_with_indices(field_id, current_user, db)
    try:
        result = predict_yield(
            indices,
            growing_days=params.growing_days,
            rainfall_mm=params.rainfall_mm,
            temp_celsius=params.temp_celsius,
        )
    except FileNotFoundError as e:
        raise HTTPException(status_code=503, detail=str(e))

    # Save yield prediction
    yp = YieldPrediction(
        field_id=field_id,
        predicted_yield_tha=result["predicted_yield_tha"],
        yield_lower_bound=result["yield_lower_bound"],
        yield_upper_bound=result["yield_upper_bound"],
        harvest_readiness_pct=result["harvest_readiness_pct"],
    )
    db.add(yp)
    db.commit()
    return {"field_id": str(field_id), "field_name": field.name, **result}


@router.post("/field/{field_id}/soil")
def run_soil(
    field_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Assess soil pH, salinity, and organic matter."""
    field, indices = _get_field_with_indices(field_id, current_user, db)
    try:
        result = predict_soil(indices)
    except FileNotFoundError as e:
        raise HTTPException(status_code=503, detail=str(e))

    _save_ml_prediction(db, field_id, "soil_assessment", result, 0.85)
    return {"field_id": str(field_id), "field_name": field.name, **result}


@router.post("/field/{field_id}/full-analysis")
def run_full_analysis(
    field_id: UUID,
    weather: WeatherInput = WeatherInput(),
    yield_params: YieldInput = YieldInput(),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """
    Run all 5 models at once and return a complete field report.
    This is the main endpoint for the dashboard.
    """
    field, indices = _get_field_with_indices(field_id, current_user, db)

    try:
        stress   = predict_crop_stress(indices)
        irrig    = predict_irrigation(indices, weather.model_dump())
        vra      = predict_vra_zone(indices)
        yld      = predict_yield(indices,
                                 growing_days=yield_params.growing_days,
                                 rainfall_mm=yield_params.rainfall_mm,
                                 temp_celsius=yield_params.temp_celsius,
                                 crop_type=field.crop_type or "wheat")
        soil     = predict_soil(indices)
    except FileNotFoundError as e:
        raise HTTPException(status_code=503, detail=str(e))

    return {
        "field_id":           str(field_id),
        "field_name":         field.name,
        "crop_type":          field.crop_type,
        "analysed_at":        datetime.now(timezone.utc).isoformat(),
        "vegetation_indices": indices,
        "crop_stress":        stress,
        "irrigation":         irrig,
        "vra_zones":          vra,
        "yield_prediction":   yld,
        "soil_assessment":    soil,
    }


@router.get("/field/{field_id}/export-pdf")
def export_pdf(
    field_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Run full analysis and return a PDF report as a downloadable file."""
    from fastapi.responses import Response
    field, indices = _get_field_with_indices(field_id, current_user, db)
    try:
        stress   = predict_crop_stress(indices)
        irrig    = predict_irrigation(indices, {})
        vra      = predict_vra_zone(indices)
        yld      = predict_yield(indices, crop_type=field.crop_type or "wheat")
        soil     = predict_soil(indices)
    except FileNotFoundError as e:
        raise HTTPException(status_code=503, detail=str(e))

    analysis_data = {
        "field_id":           str(field_id),
        "field_name":         field.name,
        "crop_type":          field.crop_type,
        "vegetation_indices": indices,
        "crop_stress":        stress,
        "irrigation":         irrig,
        "vra_zones":          vra,
        "yield_prediction":   yld,
        "soil_assessment":    soil,
    }
    pdf_bytes = generate_report(analysis_data)
    filename = f"Virdexa_{field.name.replace(' ', '_')}.pdf"
    return Response(
        content=pdf_bytes,
        media_type="application/pdf",
        headers={"Content-Disposition": f'attachment; filename="{filename}"'},
    )


# ── Anomaly Detection (pure function + endpoint) ─────────────────────────────

def _compute_anomaly(records: list[dict]) -> dict:
    """
    Pure function — compute NDVI temporal anomaly from historical records.

    records: list of {"ndvi": float, "ndre": float|None, "week": int, "date": str}
             sorted oldest-first.  Requires >= 2 entries.

    Baseline strategy:
      - If ≥3 records from the same ±3 ISO-weeks exist in the prior data →
        use their mean as the seasonal baseline.
      - Otherwise fall back to the rolling mean of all prior records.

    Severity thresholds (NDVI % below baseline):
      normal   < 10 %
      watch    10 – 15 %
      warning  15 – 25 %
      critical > 25 %
    """
    if len(records) < 2:
        raise ValueError("Need at least 2 vegetation index records")

    current   = records[-1]
    prior     = records[:-1]

    cur_ndvi  = current["ndvi"]
    cur_ndre  = current.get("ndre")
    cur_week  = current["week"]

    # ── NDVI baseline ─────────────────────────────────────────────────────────
    seasonal_ndvi = [
        r["ndvi"] for r in prior
        if abs(r["week"] - cur_week) <= 3
    ]
    if len(seasonal_ndvi) >= 3:
        baseline_ndvi = sum(seasonal_ndvi) / len(seasonal_ndvi)
        method = "seasonal_baseline"
    else:
        baseline_ndvi = sum(r["ndvi"] for r in prior) / len(prior)
        method = "rolling_average"

    ndvi_dev = (cur_ndvi - baseline_ndvi) / max(abs(baseline_ndvi), 1e-6) * 100

    # ── NDRE baseline (optional) ──────────────────────────────────────────────
    ndre_dev = None
    if cur_ndre is not None:
        seasonal_ndre = [
            r["ndre"] for r in prior
            if r.get("ndre") is not None and abs(r["week"] - cur_week) <= 3
        ]
        if len(seasonal_ndre) >= 2:
            b_ndre = sum(seasonal_ndre) / len(seasonal_ndre)
            ndre_dev = (cur_ndre - b_ndre) / max(abs(b_ndre), 1e-6) * 100

    # ── Severity ──────────────────────────────────────────────────────────────
    drop = -ndvi_dev                         # positive = NDVI dropped
    if drop < 10:
        severity, anomaly_detected = "normal", False
    elif drop < 15:
        severity, anomaly_detected = "watch", True
    elif drop < 25:
        severity, anomaly_detected = "warning", True
    else:
        severity, anomaly_detected = "critical", True

    # ── Human-readable message ────────────────────────────────────────────────
    if not anomaly_detected:
        if ndvi_dev >= 0:
            msg = f"Vegetation health is {abs(round(ndvi_dev, 1))}% above seasonal baseline"
        else:
            msg = "Vegetation health is within normal seasonal range"
    else:
        pct = abs(round(ndvi_dev, 1))
        msgs = {
            "watch":    f"NDVI is {pct}% below seasonal baseline — monitor closely",
            "warning":  f"NDVI is {pct}% below seasonal baseline — possible disease or pest stress",
            "critical": f"NDVI is {pct}% below seasonal baseline — critical stress, immediate field inspection recommended",
        }
        msg = msgs[severity]

    return {
        "current_ndvi":       round(cur_ndvi, 4),
        "current_ndre":       round(cur_ndre, 4) if cur_ndre is not None else None,
        "baseline_ndvi":      round(baseline_ndvi, 4),
        "ndvi_deviation_pct": round(ndvi_dev, 1),
        "ndre_deviation_pct": round(ndre_dev, 1) if ndre_dev is not None else None,
        "anomaly_detected":   anomaly_detected,
        "severity":           severity,
        "alert_message":      msg,
        "data_points":        len(records),
        "method":             method,
    }


@router.get("/field/{field_id}/anomaly")
def get_anomaly_detection(
    field_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """
    Temporal NDVI anomaly detection.
    Compares the latest vegetation indices against the field's own seasonal
    baseline — flags drops ≥10 % as potential disease / pest stress.
    """
    from app.models import SatelliteImage, VegetationIndex

    field = (
        db.query(Field)
        .join(Farm)
        .filter(Field.id == field_id, Farm.user_id == current_user.id)
        .first()
    )
    if not field:
        raise HTTPException(status_code=404, detail="Field not found")

    rows = (
        db.query(VegetationIndex, SatelliteImage.acquisition_date)
        .join(SatelliteImage)
        .filter(
            SatelliteImage.field_id == field_id,
            VegetationIndex.ndvi.isnot(None),
        )
        .order_by(SatelliteImage.acquisition_date.asc())
        .all()
    )

    if len(rows) < 2:
        raise HTTPException(
            status_code=400,
            detail="Not enough data yet — run satellite analysis at least twice to build a baseline",
        )

    records = [
        {
            "ndvi": vi.ndvi,
            "ndre": vi.ndre,
            "week": acq.isocalendar()[1],
            "date": acq.strftime("%Y-%m-%d"),
        }
        for vi, acq in rows
    ]

    history = [{"date": r["date"], "ndvi": r["ndvi"], "ndre": r["ndre"]} for r in records]

    result = _compute_anomaly(records)
    result["history"] = history
    return result


@router.post("/field/{field_id}/send-alert")
def send_alert_email(
    field_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Run full analysis and email the crop status alert to the logged-in user."""
    field, indices = _get_field_with_indices(field_id, current_user, db)
    try:
        stress = predict_crop_stress(indices)
        irrig  = predict_irrigation(indices, {})
        yld    = predict_yield(indices, crop_type=field.crop_type or "wheat")
    except FileNotFoundError as e:
        raise HTTPException(status_code=503, detail=str(e))

    analysis_data = {
        "field_name":         field.name,
        "crop_type":          field.crop_type,
        "crop_stress":        stress,
        "irrigation":         irrig,
        "yield_prediction":   yld,
        "vegetation_indices": indices,
    }

    result = send_crop_alert(analysis_data, user_email=current_user.email)
    if not result.get("success"):
        raise HTTPException(status_code=503, detail=result.get("message", "Email failed"))
    return result
