# Dashboard Charts — Design Spec
Date: 2026-08-12

## Goal
Add inline charts to 4 existing stat cards on the Dashboard screen to make numeric data immediately interpretable without replacing any existing text.

## Scope
File: `flutter/lib/screens/dashboard_screen.dart`
Library already available: `fl_chart` (already in `pubspec.yaml`, used in `analytics_screen.dart`)
No new dependencies required.

---

## 1. Vegetation Indices Card

### What changes
Add 4 horizontal range bars below the existing subtitle text (`EVI: x | NDWI: x | NDRE: x`).

### Layout
```
NDVI  [████████░░░░░░░░░░░░]  0.269
EVI   [███████░░░░░░░░░░░░░]  0.202
NDWI  [░░░░░░░░░░░░░░░░░░░░]  -0.331
NDRE  [██████░░░░░░░░░░░░░░]  0.160
```
Each bar is a `Stack`: a colored zone background track + a filled bar on top.

### Color zones (painted on the track background)
| Index | Red zone | Amber zone | Green zone |
|-------|----------|------------|------------|
| NDVI  | 0 → 0.2  | 0.2 → 0.4  | 0.4 → 1.0  |
| EVI   | 0 → 0.2  | 0.2 → 0.4  | 0.4 → 1.0  |
| NDWI  | −1 → 0   | 0 → 0.3    | 0.3 → 1.0  |
| NDRE  | 0 → 0.2  | 0.2 → 0.4  | 0.4 → 1.0  |

### Value clamping
- NDVI/EVI/NDRE: displayed range `0.0 → 1.0`
- NDWI: displayed range `−1.0 → 1.0`
- Values outside range are clamped to the track edge.

### Implementation
- Pure Flutter `CustomPaint`-free: use `Stack` + `FractionallySizedBox` + `Container` with `borderRadius`.
- Bar height: 8px. Label font: 11px. Index name left-aligned, value right-aligned.
- No fl_chart needed for this card — custom widget `_IndexRangeBar`.

---

## 2. Soil Health Card

### What changes
Add 3 mini range bars below the existing `pH: x | Salinity: x dS/m | Organic Matter: x%` subtitle.

### Ranges and green zones
| Metric         | Track range | Green zone | Amber zone       | Red zone       |
|----------------|-------------|------------|------------------|----------------|
| pH             | 4 → 10      | 6.0 → 7.5  | 5.5–6.0, 7.5–8.5 | <5.5 or >8.5   |
| Salinity dS/m  | 0 → 8       | 0 → 2.0    | 2.0 → 4.0        | > 4.0          |
| Organic Matter | 0 → 6%      | > 3.0      | 1.5 → 3.0        | < 1.5          |

### Layout
```
pH            [░░░[██]░░░░░░░░░░]  6.0
Salinity      [███░░░░░░░░░░░░░░]  1.54 dS/m
Organic Matter[░░░░░[████████]░░]  3.6%
```
A white vertical tick (2px wide, full bar height) marks the current value position on the track.

### Implementation
Same `_IndexRangeBar` widget reused with different range/zone parameters. Units shown in the right-side label.

---

## 3. Irrigation Card

### What changes
Add a compact semicircular arc gauge below the existing `soil_moisture: X% | water_needed: X mm` subtitle.

### Gauge spec
- Shape: 180° arc (semicircle), opens downward
- Track width: 10px
- Size: width = full card width (minus 32px padding), height = ~80px
- Color segments on the arc:
  - 0–30%: `AppTheme.danger`
  - 30–60%: `AppTheme.warning`
  - 60–100%: `AppTheme.success`
- A white dot sweep indicator at the current moisture % position
- Current value (`X%`) rendered in `TextPainter` centered inside the arc
- Label below center: `tr('soil_moisture')` in 10px secondary color

### Implementation
`CustomPainter` subclass `_MoistureGauge`. Takes `double moisture` (0–100). Draws the colored arc track, then a white dot on top at the sweep angle, then paints the percentage text. No fl_chart.

---

## 4. Anomaly Detection Card

### What changes
Replace the existing `_buildNdviSparkline` method (custom colored bar chart) with a `fl_chart` `LineChart`.

### Chart spec
- **Data**: `history` list of `{ndvi: double, acquisition_date: String}` entries (already available as `a['history']`)
- **Y-axis**: NDVI values, range = `[min(values) − 0.05, max(values) + 0.05]` clamped to `[0, 1]`
- **X-axis**: 3 labels — first date, middle date, last date (abbreviated `MMM dd`)
- **Line**: solid, `AppTheme.primary`, `strokeWidth: 2`
- **Dots**: colored by threshold: `ndvi >= 0.4` → green, `>= 0.2` → amber, else → red. Size: 5px.
- **Baseline**: dashed horizontal line at `a['baseline_ndvi']`, color `AppTheme.textSecondary`, dashArray `[4, 4]`
- **Baseline label**: small text `"Baseline"` right-aligned at the dashed line
- **Height**: 100px
- **No touch tooltip** (consistent with other charts in the app)
- **Grid**: horizontal lines only, light grey, no vertical grid

### fl_chart config
```dart
LineChartData(
  lineTouchData: const LineTouchData(enabled: false),
  gridData: FlGridData(show: true, drawVerticalLine: false, ...),
  extraLinesData: ExtraLinesData(horizontalLines: [
    HorizontalLine(y: baseline, dashArray: [4,4], color: textSecondary),
  ]),
  ...
)
```

---

## Widget structure

No new files needed. All 4 chart additions live inside `dashboard_screen.dart` as private helper methods/widgets:

| Helper | Used in |
|--------|---------|
| `_IndexRangeBar` — `StatelessWidget` | Vegetation Indices card, Soil Health card |
| `_MoistureGauge` — `CustomPainter` | Irrigation card |
| `_buildNdviLineChart` — replaces `_buildNdviSparkline` | Anomaly Detection card |

`_IndexRangeBar` takes: `String label`, `double value`, `double min`, `double max`, `List<({double start, double end, Color color})> zones`, `String unit`.

---

## What does NOT change
- All existing text (values, subtitles, badges, recommendations) stays.
- StatCard widget is not modified.
- No new packages added.
- Localization strings: no new keys needed.
- PDF export, alert sending, and all other dashboard logic: unchanged.
