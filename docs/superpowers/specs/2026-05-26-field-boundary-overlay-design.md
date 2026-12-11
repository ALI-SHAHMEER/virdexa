# Field Boundary Overlay on Satellite Imagery

**Date:** 2026-05-26  
**Status:** Approved

## Goal

Draw the exact field polygon boundary on every satellite band composite thumbnail so it is visually clear which field is being analysed. Update both the satellite imagery desktop tab and the PDF export.

## Scope

1. Backend GEE endpoint — paint yellow field boundary on all band thumbnails
2. Imagery tab — new "Field Map Preview" card showing True Color with boundary
3. PDF — note text update; boundary appears automatically on all 6 band images

## Architecture

### 1. Backend: `app/routers/imagery.py` — `get_band_thumbnail`

After building `vis` (the visualized 3-band RGB image), load the field boundary from the database and paint a yellow (255, 255, 0) outline using GEE `blend()`:

```python
shape = to_shape(field.boundary_geom)
coords = [[pt[0], pt[1]] for pt in shape.exterior.coords]
boundary_geom = ee.Geometry.Polygon([coords])
fc = ee.FeatureCollection([ee.Feature(boundary_geom)])

outline_mask = ee.Image().byte().paint(featureCollection=fc, color=1, width=2)
yellow = ee.Image([255, 255, 0]).byte().updateMask(outline_mask)
vis = vis.blend(yellow)
```

- Yellow chosen because it contrasts against vegetation greens, soil browns, water blues, and the NDVI colormap.
- No changes to `getThumbId` call or response format.
- The field boundary is already stored as `boundary_geom` (PostGIS geometry) on the `Field` model. The endpoint already loads the `field` object from DB — the boundary is fetched in the same DB call.
- `FieldOut` schema change is NOT required; the boundary is read server-side only.

### 2. Imagery Tab: `desktop/pages/imagery.py` — `ImageryPage`

Add a **Field Map Preview** card between the config card and results card.

**`_build()`**
- New `QFrame` card (`self.map_f`) with a centred `QLabel` (`self.map_lbl`) fixed at 400 × 288 px.
- Label uses `Qt.AspectRatioMode.KeepAspectRatio` and `Qt.TransformationMode.SmoothTransformation` scaling.
- Card is hidden by default (`self.map_f.hide()`).
- Card title: "Field Map Preview" (translatable).

**`_run()`**
- Store `self._start` and `self._end` (string dates) so the map worker can access them.

**`_on_result()`**
- After `_show_results(d)`, kick off a `Worker` calling `api.get_band_thumbnail(fid, "truecolor", self._start, self._end)`.
- Connect to `_on_map`.

**`_on_map(png_bytes)`**
- Convert bytes → `QPixmap` → scale → `self.map_lbl.setPixmap(...)` → `self.map_f.show()`.

**`_on_map_err(msg)`**
- Silently ignore (map card stays hidden); the analysis results are unaffected.

**Desktop API** (`desktop/api.py`): `get_band_thumbnail` already exists at line 84 — no changes needed.

### 3. PDF Export: `desktop/utils/pdf_export.py`

No structural changes. The boundary appears on all 6 band images automatically because `_fetch_bands` calls the same backend endpoint.

**Text update only** — change `band_note` in both the English `en_map` dict and the Urdu `_UR` dict:

- English: `"Real imagery from Google Earth Engine · 4km × 4km area around field · Field boundary in yellow"`
- Urdu: `"گوگل ارتھ انجن سے حقیقی تصاویر · فیلڈ کے ارد گرد 4 کلومیٹر × 4 کلومیٹر · فیلڈ کی حد زرد رنگ میں"`

## Data Flow

```
User clicks "Fetch & Analyse"
  → existing analysis pipeline runs (unchanged)
  → _on_result() fires
      → _show_results() shows NDVI/EVI cards (unchanged)
      → Worker: api.get_band_thumbnail(fid, "truecolor", start, end)
            → GET /imagery/field/{fid}/bands/truecolor
                  → GEE: build vis → paint boundary → getThumbId → PNG bytes
            → PNG bytes returned
      → _on_map(): QPixmap → map card shown

PDF export (unchanged trigger):
  → _fetch_bands() calls 6 × /imagery/field/{fid}/bands/{type}
        → each returns PNG with boundary already painted
  → PDF renders all 6 images with boundary
```

## Files Changed

| File | Change |
|------|--------|
| `app/routers/imagery.py` | Add boundary paint block in `get_band_thumbnail` after `vis` is built |
| `desktop/pages/imagery.py` | Add `FieldMapCard` card, `_on_map` / `_on_map_err` callbacks, store `_start`/`_end` in `_run` |
| `desktop/utils/pdf_export.py` | Update `band_note` text in English and Urdu dicts |

## Error Handling

- If `field.boundary_geom` is `None` (field has no boundary stored), skip the paint block silently — thumbnail is returned without outline.
- If the GEE paint call fails (rare network error), the existing `except` around `getThumbId` handles it.
- If the map card fetch fails in the imagery tab, `_on_map_err` silently hides the card — the analysis results remain visible.

## Out of Scope

- Changing the 4km × 4km bounding box to match the field boundary exactly (separate feature).
- Interactive zoom/pan on the map card.
- Allowing the user to change the boundary outline color.
