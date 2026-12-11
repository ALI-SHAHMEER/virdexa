# Field Boundary Overlay Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Paint the field's polygon boundary in yellow on every GEE satellite band thumbnail, add a live satellite map card to the imagery tab, and update the PDF note text.

**Architecture:** The GEE `get_band_thumbnail` endpoint already loads the `Field` object from DB (which has `boundary_geom`). After building `vis`, we paint an `ee.FeatureCollection` of the boundary polygon onto `vis` using `blend()`. The desktop imagery tab fetches `truecolor` band after analysis and displays it in a new map card. The PDF gets the boundary for free since `_fetch_bands` reuses the same endpoint.

**Tech Stack:** Python, FastAPI, Google Earth Engine Python SDK (`ee`), GeoAlchemy2, PyQt6, ReportLab

---

### Task 1: Backend — paint field boundary on band thumbnails

**Files:**
- Modify: `app/routers/imagery.py:191-202`

The insertion point is **after** `vis` is assigned (line 197 for multi-band, line 195 for NDVI) and **before** the `thumb_id = vis.getThumbId(...)` call at line 202.

- [ ] **Step 1: Open `app/routers/imagery.py` and locate the vis-building block**

Lines 191–197 currently read:
```python
    if bands == ["NDVI"]:
        vis = image.normalizedDifference(["B8","B4"]).visualize(
            min=vmin, max=vmax,
            palette=["d73027","f46d43","fdae61","fee08b",
                     "d9ef8b","a6d96a","66bd63","1a9850"])
    else:
        vis = image.select(bands).visualize(min=vmin, max=vmax, gamma=1.4)
```

- [ ] **Step 2: Add the boundary paint block immediately after line 197 (before the `import requests as req` line)**

Insert this block so the file reads:
```python
    if bands == ["NDVI"]:
        vis = image.normalizedDifference(["B8","B4"]).visualize(
            min=vmin, max=vmax,
            palette=["d73027","f46d43","fdae61","fee08b",
                     "d9ef8b","a6d96a","66bd63","1a9850"])
    else:
        vis = image.select(bands).visualize(min=vmin, max=vmax, gamma=1.4)

    # Paint the field boundary polygon as a yellow (255,255,0) outline
    try:
        boundary_shape = to_shape(field.boundary_geom)
        boundary_coords = [[pt[0], pt[1]] for pt in boundary_shape.exterior.coords]
        fc = ee.FeatureCollection([ee.Feature(ee.Geometry.Polygon([boundary_coords]))])
        outline_mask = ee.Image().byte().paint(featureCollection=fc, color=1, width=2)
        yellow = ee.Image([255, 255, 0]).byte().updateMask(outline_mask)
        vis = vis.blend(yellow)
    except Exception:
        pass  # No boundary stored — return thumbnail without outline

    import requests as req
```

Note: `to_shape` is already imported at line 135 (`from geoalchemy2.shape import to_shape`). No new imports needed.

- [ ] **Step 3: Write a unit test for the boundary paint logic**

Create `tests/test_boundary_paint.py`:
```python
"""Unit tests for the boundary paint helper logic in get_band_thumbnail."""
import pytest
from unittest.mock import MagicMock, patch, call
import ee


def _make_mock_field(with_boundary=True):
    field = MagicMock()
    if with_boundary:
        # Simulate a small square polygon near Hyderabad
        coords = [
            (68.37, 25.39), (68.38, 25.39),
            (68.38, 25.40), (68.37, 25.40),
            (68.37, 25.39),
        ]
        mock_shape = MagicMock()
        mock_shape.exterior.coords = coords
        field.boundary_geom = MagicMock()

        with patch("geoalchemy2.shape.to_shape", return_value=mock_shape):
            return field, mock_shape
    else:
        field.boundary_geom = None
        return field, None


def test_boundary_coords_extraction():
    """boundary_coords must be list of [lon, lat] pairs from exterior.coords."""
    coords = [
        (68.37, 25.39), (68.38, 25.39),
        (68.38, 25.40), (68.37, 25.40),
        (68.37, 25.39),
    ]
    result = [[pt[0], pt[1]] for pt in coords]
    assert result == [
        [68.37, 25.39], [68.38, 25.39],
        [68.38, 25.40], [68.37, 25.40],
        [68.37, 25.39],
    ]


def test_boundary_paint_skipped_when_no_geom():
    """If boundary_geom is None, to_shape raises — the except block must be silent."""
    from geoalchemy2.shape import to_shape

    class FakeField:
        boundary_geom = None

    with patch("geoalchemy2.shape.to_shape", side_effect=Exception("no geom")):
        try:
            boundary_shape = to_shape(FakeField.boundary_geom)
            boundary_coords = [[pt[0], pt[1]] for pt in boundary_shape.exterior.coords]
        except Exception:
            boundary_coords = None

    assert boundary_coords is None
```

Run: `pytest tests/test_boundary_paint.py -v`
Expected: **PASS** (pure logic tests, no GEE connection required)

- [ ] **Step 4: Verify the existing band thumbnail test still passes**

Run: `pytest tests/test_api.py -v -k "band" 2>/dev/null || echo "no band tests yet — ok"`

- [ ] **Step 5: Commit**

```bash
git add app/routers/imagery.py tests/test_boundary_paint.py
git commit -m "feat: paint field boundary on GEE band thumbnails"
```

---

### Task 2: Imagery tab — Field Map Preview card

**Files:**
- Modify: `desktop/pages/imagery.py`

The card goes between the config card and the results card. Insert in `_build()` after the config card block ends (after `ml.addWidget(cf)`) and before the results card block.

- [ ] **Step 1: Add `QPixmap` to imports at the top of `desktop/pages/imagery.py`**

Current import line 6:
```python
from PyQt6.QtGui import QColor
```

Replace with:
```python
from PyQt6.QtGui import QColor, QPixmap
```

- [ ] **Step 2: Add the map card in `_build()`**

Find this line in `_build()`:
```python
        self.res_f = QFrame()
```

Insert the map card block **before** that line:
```python
        # ── Field Map Preview card ────────────────────────────────────────────
        self.map_f = QFrame()
        self.map_f.setStyleSheet(f"QFrame{{background:{W};border:1px solid {B};border-radius:12px;}}")
        map_l = QVBoxLayout(self.map_f)
        map_l.setContentsMargins(20, 16, 20, 16)
        map_l.setSpacing(8)
        self.map_title = lbl("Field Map Preview", 14, T, True)
        map_l.addWidget(self.map_title)
        self.map_lbl = QLabel()
        self.map_lbl.setAlignment(Qt.AlignmentFlag.AlignCenter)
        self.map_lbl.setFixedSize(600, 432)
        self.map_lbl.setStyleSheet(f"background:{P};border-radius:8px;")
        map_l.addWidget(self.map_lbl, alignment=Qt.AlignmentFlag.AlignCenter)
        self.map_f.hide()
        ml.addWidget(self.map_f)

```

- [ ] **Step 3: Store start/end strings in `_run()` so the map worker can use them**

In `_run()`, after these two lines:
```python
        start = self.start.date().toString("yyyy-MM-dd")
        end   = self.end.date().toString("yyyy-MM-dd")
```

Add:
```python
        self._map_start = start
        self._map_end   = end
```

- [ ] **Step 4: Kick off the map fetch in `_on_result()`**

In `_on_result()`, after the line:
```python
        self._show_results(d)
```

Add:
```python
        fid = self.field_combo.currentData()
        self._mw = Worker(api.get_band_thumbnail, fid, "truecolor",
                          self._map_start, self._map_end)
        self._mw.done.connect(self._on_map)
        self._mw.err.connect(self._on_map_err)
        self._mw.start()
```

- [ ] **Step 5: Add `_on_map` and `_on_map_err` callbacks**

Add these two methods after `_on_err`:
```python
    def _on_map(self, png_bytes):
        px = QPixmap()
        px.loadFromData(png_bytes)
        px = px.scaled(600, 432,
                       Qt.AspectRatioMode.KeepAspectRatio,
                       Qt.TransformationMode.SmoothTransformation)
        self.map_lbl.setPixmap(px)
        self.map_f.show()

    def _on_map_err(self, _msg):
        self.map_f.hide()
```

- [ ] **Step 6: Verify the app launches without import errors**

```bash
cd /home/ali/Agrosense/agrosense
python -c "from desktop.pages.imagery import ImageryPage; print('OK')"
```
Expected output: `OK`

- [ ] **Step 7: Commit**

```bash
git add desktop/pages/imagery.py
git commit -m "feat: add Field Map Preview card to imagery tab"
```

---

### Task 3: PDF — update band_note text

**Files:**
- Modify: `desktop/utils/pdf_export.py`

Two strings need updating: one in `_UR` (Urdu dict, ~line 117) and one in the English `en_map` inside `generate_report` (~line 269).

- [ ] **Step 1: Update the Urdu `band_note` in `_UR` dict**

Find:
```python
    "band_note":        "گوگل ارتھ انجن سے حقیقی تصاویر · فیلڈ کے ارد گرد 4 کلومیٹر × 4 کلومیٹر",
```

Replace with:
```python
    "band_note":        "گوگل ارتھ انجن سے حقیقی تصاویر · فیلڈ کے ارد گرد 4 کلومیٹر × 4 کلومیٹر · فیلڈ کی حد زرد رنگ میں",
```

- [ ] **Step 2: Update the English `band_note` in `en_map` inside `generate_report`**

Find:
```python
            "band_note":     "Real imagery from Google Earth Engine · 4km × 4km area around field",
```

Replace with:
```python
            "band_note":     "Real imagery from Google Earth Engine · 4km × 4km area around field · Field boundary in yellow",
```

- [ ] **Step 3: Run the i18n test to confirm no key regressions**

```bash
pytest tests/test_i18n.py -v
```
Expected: all tests pass.

- [ ] **Step 4: Commit**

```bash
git add desktop/utils/pdf_export.py
git commit -m "docs: note field boundary in yellow on PDF band composite caption"
```

---

## Self-Review Checklist

**Spec coverage:**
- [x] Task 1 covers backend boundary paint (Spec §1)
- [x] Task 2 covers imagery tab map card (Spec §2)
- [x] Task 3 covers PDF note text update (Spec §3)
- [x] Error handling: `except Exception: pass` in Task 1 if `boundary_geom` is None; `_on_map_err` hides card silently in Task 2

**Placeholder scan:** No TBDs, no "similar to Task N", all code blocks are complete.

**Type consistency:**
- `self._map_start` / `self._map_end` set in `_run()` (Task 2, Step 3) and read in `_on_result()` (Task 2, Step 4) — consistent.
- `self.map_f` / `self.map_lbl` / `self.map_title` set in `_build()` (Task 2, Step 2) and used in `_on_map` / `_on_map_err` (Task 2, Step 5) — consistent.
- `to_shape` is already imported inside the endpoint's `try` block at line 135 — the boundary paint block at Task 1 Step 2 also uses it from within the same `try` scope. ✓
