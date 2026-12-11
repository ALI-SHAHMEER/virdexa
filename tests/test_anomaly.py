"""
Unit tests for _compute_anomaly — pure function, no DB / HTTP required.
"""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

import pytest
from app.routers.ml import _compute_anomaly


# ── helpers ───────────────────────────────────────────────────────────────────

def _rec(ndvi, week=20, ndre=None, date="2025-05-15"):
    return {"ndvi": ndvi, "ndre": ndre, "week": week, "date": date}


# ── error cases ───────────────────────────────────────────────────────────────

def test_raises_with_single_record():
    with pytest.raises(ValueError):
        _compute_anomaly([_rec(0.6)])

def test_raises_with_empty():
    with pytest.raises(ValueError):
        _compute_anomaly([])


# ── baseline calculation ──────────────────────────────────────────────────────

def test_rolling_average_used_when_few_seasonal():
    """Only 1 prior record → not enough for seasonal → rolling mean."""
    records = [_rec(0.60, week=20), _rec(0.45, week=20)]
    r = _compute_anomaly(records)
    assert r["method"] == "rolling_average"
    assert r["baseline_ndvi"] == pytest.approx(0.60)

def test_seasonal_baseline_used_when_enough_matches():
    """3+ prior records within ±3 weeks → seasonal baseline."""
    prior = [_rec(0.70, week=20), _rec(0.68, week=21), _rec(0.72, week=19)]
    current = _rec(0.50, week=20)
    r = _compute_anomaly(prior + [current])
    assert r["method"] == "seasonal_baseline"
    assert r["baseline_ndvi"] == pytest.approx((0.70 + 0.68 + 0.72) / 3, rel=1e-4)

def test_out_of_season_records_excluded_from_seasonal_baseline():
    """Records from week 1 should not affect a week-20 baseline."""
    prior = [
        _rec(0.90, week=1), _rec(0.90, week=2), _rec(0.90, week=3),   # winter — excluded
        _rec(0.65, week=19), _rec(0.68, week=20), _rec(0.70, week=21), # in-season — used
    ]
    current = _rec(0.60, week=20)
    r = _compute_anomaly(prior + [current])
    assert r["method"] == "seasonal_baseline"
    assert r["baseline_ndvi"] == pytest.approx((0.65 + 0.68 + 0.70) / 3, rel=1e-4)


# ── deviation calculation ─────────────────────────────────────────────────────

def test_deviation_zero_when_equal():
    records = [_rec(0.60, week=20), _rec(0.60, week=20), _rec(0.60, week=20),
               _rec(0.60, week=20)]
    r = _compute_anomaly(records)
    assert r["ndvi_deviation_pct"] == pytest.approx(0.0, abs=0.1)
    assert r["severity"] == "normal"
    assert r["anomaly_detected"] is False

def test_deviation_positive_when_current_above_baseline():
    prior = [_rec(0.50, week=20), _rec(0.50, week=20), _rec(0.50, week=20)]
    current = _rec(0.60, week=20)
    r = _compute_anomaly(prior + [current])
    assert r["ndvi_deviation_pct"] > 0
    assert r["severity"] == "normal"
    assert r["anomaly_detected"] is False

def test_deviation_negative_when_current_below_baseline():
    prior = [_rec(0.70, week=20), _rec(0.70, week=20), _rec(0.70, week=20)]
    current = _rec(0.42, week=20)    # ~40% below
    r = _compute_anomaly(prior + [current])
    assert r["ndvi_deviation_pct"] < 0
    assert r["anomaly_detected"] is True


# ── severity thresholds ───────────────────────────────────────────────────────

def test_severity_normal_under_10_pct_drop():
    # 8% drop
    prior = [_rec(0.50), _rec(0.50), _rec(0.50)]
    current = _rec(0.46)
    r = _compute_anomaly(prior + [current])
    assert r["severity"] == "normal"
    assert r["anomaly_detected"] is False

def test_severity_watch_10_to_15_pct_drop():
    # ~12% drop: 0.50 → 0.44
    prior = [_rec(0.50, week=20), _rec(0.50, week=20), _rec(0.50, week=20)]
    current = _rec(0.44, week=20)
    r = _compute_anomaly(prior + [current])
    assert r["severity"] == "watch"
    assert r["anomaly_detected"] is True

def test_severity_warning_15_to_25_pct_drop():
    # ~20% drop: 0.50 → 0.40
    prior = [_rec(0.50, week=20), _rec(0.50, week=20), _rec(0.50, week=20)]
    current = _rec(0.40, week=20)
    r = _compute_anomaly(prior + [current])
    assert r["severity"] == "warning"
    assert r["anomaly_detected"] is True

def test_severity_critical_over_25_pct_drop():
    # ~40% drop: 0.65 → 0.39
    prior = [_rec(0.65, week=20), _rec(0.65, week=20), _rec(0.65, week=20)]
    current = _rec(0.39, week=20)
    r = _compute_anomaly(prior + [current])
    assert r["severity"] == "critical"
    assert r["anomaly_detected"] is True


# ── NDRE deviation ────────────────────────────────────────────────────────────

def test_ndre_deviation_computed_when_available():
    prior = [
        _rec(0.60, week=20, ndre=0.20),
        _rec(0.60, week=20, ndre=0.20),
    ]
    current = _rec(0.60, week=20, ndre=0.10)
    r = _compute_anomaly(prior + [current])
    assert r["ndre_deviation_pct"] is not None
    assert r["ndre_deviation_pct"] < 0

def test_ndre_deviation_none_when_missing():
    prior = [_rec(0.60, week=20), _rec(0.60, week=20), _rec(0.60, week=20)]
    current = _rec(0.50, week=20)
    r = _compute_anomaly(prior + [current])
    assert r["ndre_deviation_pct"] is None


# ── alert message ─────────────────────────────────────────────────────────────

def test_alert_message_mentions_percentage_for_anomaly():
    prior = [_rec(0.60, week=20), _rec(0.60, week=20), _rec(0.60, week=20)]
    current = _rec(0.42, week=20)   # ~30% drop → critical
    r = _compute_anomaly(prior + [current])
    assert "%" in r["alert_message"]
    assert r["anomaly_detected"] is True

def test_normal_message_no_percent_drop():
    prior = [_rec(0.60), _rec(0.60), _rec(0.60)]
    current = _rec(0.62)
    r = _compute_anomaly(prior + [current])
    assert "below" not in r["alert_message"].lower() or "above" in r["alert_message"].lower()

def test_return_keys_complete():
    records = [_rec(0.60, week=20), _rec(0.60, week=20), _rec(0.55, week=20)]
    r = _compute_anomaly(records)
    for key in ("current_ndvi", "current_ndre", "baseline_ndvi",
                "ndvi_deviation_pct", "ndre_deviation_pct",
                "anomaly_detected", "severity", "alert_message",
                "data_points", "method"):
        assert key in r, f"Missing key: {key}"
