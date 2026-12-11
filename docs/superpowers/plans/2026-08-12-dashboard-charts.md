# Dashboard Charts Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add inline charts to 4 existing stat cards on the Dashboard screen (Vegetation Indices, Soil Health, Irrigation, Anomaly Detection) using the `fl_chart` package and Flutter `CustomPainter`.

**Architecture:** All additions live inside `flutter/lib/screens/dashboard_screen.dart` as private helpers and widgets. The existing `StatCard.trailing` parameter accepts any Widget, so charts are passed as `trailing` without modifying `StatCard`. The `_buildNdviSparkline` method is replaced with `_buildNdviLineChart` using fl_chart's `LineChart`.

**Tech Stack:** Flutter 3.44.0, Dart 3.x, `fl_chart ^0.68.0` (already in pubspec), `dart:math`

## Global Constraints

- No new packages — `fl_chart` is already in pubspec.yaml
- No modifications to `StatCard`, `AppTheme`, or any file other than `dashboard_screen.dart`
- No touch tooltips on any chart (consistent with commits `cf33b1a`, `08c1e77`)
- All chart widgets are null-safe: only render when the underlying data field is non-null
- `_IndexRangeBar` must render correctly inside 2-column grid cards (~160px wide on a 360px phone screen — inner track width ≈ 50px minimum)
- Dart `records` syntax `({double start, double end, Color color})` requires Dart 3.0+ (already satisfied)

---

## File Map

| File | Change |
|------|--------|
| `flutter/lib/screens/dashboard_screen.dart` | Add `import 'dart:math' as math;`, add `import 'package:fl_chart/fl_chart.dart';`, add `_IndexRangeBar` widget, add `_MoistureGauge` painter, add `_buildViChart()`, `_buildSoilChart()`, `_buildMoistureGauge()`, `_buildNdviLineChart()`, update 4 `StatCard` calls, delete `_buildNdviSparkline()` |

---

## Task 1: `_IndexRangeBar` widget + wire into Vegetation Indices and Soil Health cards

**Files:**
- Modify: `flutter/lib/screens/dashboard_screen.dart`

**What this adds:**
- Private `_IndexRangeBar` StatelessWidget at the bottom of the file
- `_buildViChart()` helper method on `_DashboardScreenState`
- `_buildSoilChart()` helper method on `_DashboardScreenState`
- Updated `StatCard` calls for Vegetation Indices and Soil Health to pass `trailing: ...`

- [ ] **Step 1: Add dart:math import**

At the top of `dashboard_screen.dart`, add after the existing imports:

```dart
import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
```

- [ ] **Step 2: Add `_IndexRangeBar` widget**

Paste this private widget at the very bottom of the file (after the closing `}` of `_DashboardScreenState`):

```dart
typedef _Zone = ({double start, double end, Color color});

class _IndexRangeBar extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final List<_Zone> zones;
  final String unit;

  const _IndexRangeBar({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.zones,
    this.unit = '',
  });

  Color get _fillColor {
    final clamped = value.clamp(min, max);
    for (final z in zones) {
      if (clamped <= z.end) return z.color;
    }
    return zones.last.color;
  }

  @override
  Widget build(BuildContext context) {
    final range = max - min;
    final fillFraction = ((value.clamp(min, max) - min) / range).clamp(0.0, 1.0);
    final displayVal = value.abs() >= 10
        ? value.toStringAsFixed(1)
        : value.toStringAsFixed(3);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: LayoutBuilder(builder: (ctx, constraints) {
              final w = constraints.maxWidth;
              return SizedBox(
                height: 8,
                child: Stack(children: [
                  // Base track
                  Container(
                    width: w,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  // Zone tints
                  ...zones.map((z) {
                    final zs = ((z.start - min) / range).clamp(0.0, 1.0);
                    final ze = ((z.end - min) / range).clamp(0.0, 1.0);
                    return Positioned(
                      left: zs * w,
                      width: (ze - zs) * w,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        color: z.color.withOpacity(0.18),
                      ),
                    );
                  }),
                  // Fill bar
                  Container(
                    width: fillFraction * w,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _fillColor.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ]),
              );
            }),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 40,
            child: Text(
              '$displayVal$unit',
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 3: Add `_buildViChart()` to `_DashboardScreenState`**

Add this method inside `_DashboardScreenState` (before the closing `}`):

```dart
Widget _buildViChart(Map<String, dynamic> vi) {
  final ndvi = (vi['ndvi'] as num?)?.toDouble() ?? 0;
  final evi  = (vi['evi']  as num?)?.toDouble() ?? 0;
  final ndwi = (vi['ndwi'] as num?)?.toDouble() ?? 0;
  final ndre = (vi['ndre'] as num?)?.toDouble() ?? 0;

  const zones01 = <_Zone>[
    (start: 0.0, end: 0.2, color: AppTheme.danger),
    (start: 0.2, end: 0.4, color: AppTheme.warning),
    (start: 0.4, end: 1.0, color: AppTheme.success),
  ];
  const zonesNdwi = <_Zone>[
    (start: -1.0, end:  0.0, color: AppTheme.danger),
    (start:  0.0, end:  0.3, color: AppTheme.warning),
    (start:  0.3, end:  1.0, color: AppTheme.success),
  ];

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _IndexRangeBar(label: 'NDVI', value: ndvi, min: 0,  max: 1,  zones: zones01),
      _IndexRangeBar(label: 'EVI',  value: evi,  min: 0,  max: 1,  zones: zones01),
      _IndexRangeBar(label: 'NDWI', value: ndwi, min: -1, max: 1,  zones: zonesNdwi),
      _IndexRangeBar(label: 'NDRE', value: ndre, min: 0,  max: 1,  zones: zones01),
    ],
  );
}
```

- [ ] **Step 4: Add `_buildSoilChart()` to `_DashboardScreenState`**

```dart
Widget _buildSoilChart(Map<String, dynamic> soil) {
  final ph  = (soil['soil_ph']           as num?)?.toDouble();
  final sal = (soil['salinity_ds_m']     as num?)?.toDouble();
  final om  = (soil['organic_matter_pct'] as num?)?.toDouble();

  const zonesPh = <_Zone>[
    (start: 4.0,  end: 6.0,  color: AppTheme.danger),
    (start: 6.0,  end: 7.5,  color: AppTheme.success),
    (start: 7.5,  end: 10.0, color: AppTheme.warning),
  ];
  const zonesSal = <_Zone>[
    (start: 0.0, end: 2.0, color: AppTheme.success),
    (start: 2.0, end: 4.0, color: AppTheme.warning),
    (start: 4.0, end: 8.0, color: AppTheme.danger),
  ];
  const zonesOm = <_Zone>[
    (start: 0.0, end: 1.5, color: AppTheme.danger),
    (start: 1.5, end: 3.0, color: AppTheme.warning),
    (start: 3.0, end: 6.0, color: AppTheme.success),
  ];

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (ph  != null) _IndexRangeBar(label: 'pH',   value: ph,  min: 4,  max: 10, zones: zonesPh),
      if (sal != null) _IndexRangeBar(label: 'Sal.',  value: sal, min: 0,  max: 8,  zones: zonesSal, unit: ''),
      if (om  != null) _IndexRangeBar(label: 'O.M.', value: om,  min: 0,  max: 6,  zones: zonesOm,  unit: '%'),
    ],
  );
}
```

- [ ] **Step 5: Wire charts into the Vegetation Indices StatCard**

In `_buildResults()`, find the Vegetation Indices `StatCard` (currently the last one in the third `_grid` row). Change its `trailing` from absent to:

```dart
StatCard(
  title: tr('vegetation_indices'),
  value: 'NDVI: ${(vi['ndvi'] as num?)?.toStringAsFixed(3) ?? '—'}',
  icon: Icons.satellite_alt,
  iconColor: AppTheme.success,
  subtitle:
      'EVI: ${(vi['evi'] as num?)?.toStringAsFixed(3) ?? '—'}  |  '
      'NDWI: ${(vi['ndwi'] as num?)?.toStringAsFixed(3) ?? '—'}  |  '
      'NDRE: ${(vi['ndre'] as num?)?.toStringAsFixed(3) ?? '—'}',
  trailing: vi.isNotEmpty ? _buildViChart(vi) : null,
),
```

- [ ] **Step 6: Wire chart into the Soil Health StatCard**

Find the Soil Health `StatCard` (second card in the second `_grid` row). Change it to:

```dart
StatCard(
  title: tr('soil_health'),
  value: soil['ph_status']?.toString() ?? '—',
  icon: Icons.layers,
  iconColor: const Color(0xFFD97706),
  subtitle:
      '${tr('ph')}: ${(soil['soil_ph'] as num?)?.toStringAsFixed(1) ?? '—'}  |  '
      '${tr('salinity')}: ${(soil['salinity_ds_m'] as num?)?.toStringAsFixed(2) ?? '—'} dS/m  |  '
      '${tr('organic_matter')}: ${(soil['organic_matter_pct'] as num?)?.toStringAsFixed(1) ?? '—'}%',
  trailing: soil.isNotEmpty ? _buildSoilChart(soil) : null,
),
```

- [ ] **Step 7: Hot-restart and verify**

```bash
cd flutter && flutter run
```

Navigate to the Dashboard tab, run analysis, and confirm:
- Vegetation Indices card shows 4 colored horizontal bars (NDVI/EVI amber-zone, NDWI red-zone, NDRE red-zone for values matching the screenshot)
- Soil Health card shows 3 bars (pH in red zone near 6.0, Salinity in green zone at 1.54, O.M. in green zone at 3.6%)
- No overflow, no layout errors in the console

- [ ] **Step 8: Commit**

```bash
git add flutter/lib/screens/dashboard_screen.dart
git commit -m "feat: add vegetation indices and soil health range bar charts to dashboard"
```

---

## Task 2: `_MoistureGauge` CustomPainter + Irrigation card

**Files:**
- Modify: `flutter/lib/screens/dashboard_screen.dart`

**What this adds:**
- `_MoistureGauge` CustomPainter class
- `_buildMoistureGauge()` helper
- Updated Irrigation `StatCard` to pass `trailing`

- [ ] **Step 1: Add `_MoistureGauge` CustomPainter**

Paste after `_IndexRangeBar` at the bottom of `dashboard_screen.dart`:

```dart
class _MoistureGauge extends CustomPainter {
  final double moisture; // 0.0–100.0

  const _MoistureGauge(this.moisture);

  static const _segments = [
    (threshold: 30.0,  color: AppTheme.danger),
    (threshold: 60.0,  color: AppTheme.warning),
    (threshold: 100.0, color: AppTheme.success),
  ];

  Color get _fillColor {
    if (moisture >= 60) return AppTheme.success;
    if (moisture >= 30) return AppTheme.warning;
    return AppTheme.danger;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height - 8;
    final radius = (size.width / 2 - 12).clamp(20.0, double.infinity);
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);
    const strokeW = 11.0;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.butt;

    // Draw 3 segment backgrounds (π radians total, left→right)
    double prev = 0.0;
    for (final seg in _segments) {
      final segFrac = seg.threshold / 100;
      trackPaint.color = seg.color.withOpacity(0.22);
      canvas.drawArc(rect, math.pi + prev * math.pi, (segFrac - prev) * math.pi, false, trackPaint);
      prev = segFrac;
    }

    // Draw filled arc
    final fraction = (moisture / 100).clamp(0.0, 1.0);
    if (fraction > 0) {
      final fillPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..color = _fillColor;
      canvas.drawArc(rect, math.pi, fraction * math.pi, false, fillPaint);
    }

    // Indicator dot at the sweep end
    final angle = math.pi + fraction * math.pi;
    final dotX = cx + radius * math.cos(angle);
    final dotY = cy + radius * math.sin(angle);

    canvas.drawCircle(
      Offset(dotX, dotY), 5.5,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(dotX, dotY), 5.5,
      Paint()
        ..color = _fillColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Center text: percentage
    final pctText = '${moisture.toStringAsFixed(0)}%';
    final tp = TextPainter(
      text: TextSpan(
        text: pctText,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppTheme.textPrimary,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height - 2));

    // "Soil Moisture" label below percentage
    final lblPainter = TextPainter(
      text: const TextSpan(
        text: 'Soil Moisture',
        style: TextStyle(fontSize: 8, color: AppTheme.textSecondary),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    lblPainter.paint(canvas, Offset(cx - lblPainter.width / 2, cy - 1));
  }

  @override
  bool shouldRepaint(_MoistureGauge old) => old.moisture != moisture;
}
```

- [ ] **Step 2: Add `_buildMoistureGauge()` to `_DashboardScreenState`**

```dart
Widget _buildMoistureGauge(Map<String, dynamic> irrig) {
  final moisture = (irrig['soil_moisture_pct'] as num?)?.toDouble();
  if (moisture == null) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(top: 4),
    child: SizedBox(
      height: 80,
      child: CustomPaint(
        painter: _MoistureGauge(moisture),
        size: Size.infinite,
      ),
    ),
  );
}
```

- [ ] **Step 3: Wire gauge into the Irrigation StatCard**

Find the Irrigation `StatCard` (second card in the first `_grid` row). Change it to:

```dart
StatCard(
  title: tr('irrigation'),
  value: (irrig['recommendation']?.toString() ?? '—')
      .replaceAll('_', ' ')
      .toUpperCase(),
  icon: Icons.water_drop,
  iconColor: AppTheme.accent,
  subtitle:
      '${tr('soil_moisture')}: ${(irrig['soil_moisture_pct'] as num?)?.toStringAsFixed(1) ?? '—'}%  |  '
      '${tr('water_needed')}: ${(irrig['water_amount_mm'] as num?)?.toStringAsFixed(1) ?? '—'} mm',
  trailing: irrig.isNotEmpty ? _buildMoistureGauge(irrig) : null,
),
```

- [ ] **Step 4: Hot-restart and verify**

```bash
flutter run
```

Run analysis on the Dashboard. Confirm:
- Irrigation card shows a semicircular arc gauge below the subtitle
- Arc is colored according to the zone (red < 30%, amber 30–60%, green ≥ 60%)
- White indicator dot appears at the correct sweep position
- Percentage and "Soil Moisture" label are centered below the arc
- No RenderFlex overflow warnings

- [ ] **Step 5: Commit**

```bash
git add flutter/lib/screens/dashboard_screen.dart
git commit -m "feat: add soil moisture arc gauge to irrigation card on dashboard"
```

---

## Task 3: Replace NDVI sparkline with fl_chart LineChart

**Files:**
- Modify: `flutter/lib/screens/dashboard_screen.dart`

**What this changes:**
- Delete `_buildNdviSparkline()` method
- Add `_buildNdviLineChart()` method
- Update `_buildAnomalyCard()` to call the new method

- [ ] **Step 1: Add `_buildNdviLineChart()` to `_DashboardScreenState`**

Add this method inside `_DashboardScreenState`:

```dart
Widget _buildNdviLineChart(
    List<Map<String, dynamic>> history, double baseline) {
  if (history.isEmpty) return const SizedBox.shrink();

  final spots = history.asMap().entries.map((e) {
    final ndvi = (e.value['ndvi'] as num?)?.toDouble() ?? 0.0;
    return FlSpot(e.key.toDouble(), ndvi);
  }).toList();

  final values = spots.map((s) => s.y).toList();
  final minY = (values.reduce(math.min) - 0.05).clamp(0.0, 1.0);
  final maxY = (values.reduce(math.max) + 0.05).clamp(0.0, 1.0);
  final yInterval = ((maxY - minY) / 2).clamp(0.01, 1.0);

  String dateLabel(int idx) {
    final raw = history[idx]['acquisition_date']?.toString() ?? '';
    final parts = raw.split('T').first.split('-');
    if (parts.length < 3) return '';
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final m = int.tryParse(parts[1]) ?? 0;
    return '${months.elementAtOrNull(m) ?? ''} ${parts[2]}';
  }

  final lastIdx = history.length - 1;
  final midIdx  = lastIdx ~/ 2;

  return SizedBox(
    height: 110,
    child: LineChart(
      LineChartData(
        lineTouchData: const LineTouchData(enabled: false),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: yInterval,
          getDrawingHorizontalLine: (_) => FlLine(
            color: Colors.grey.shade100,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: lastIdx.toDouble(),
        minY: minY,
        maxY: maxY,
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: baseline.clamp(minY, maxY),
              color: AppTheme.textSecondary.withOpacity(0.5),
              strokeWidth: 1.5,
              dashArray: [4, 4],
              label: HorizontalLineLabel(
                show: true,
                alignment: Alignment.topRight,
                style: const TextStyle(
                    fontSize: 8, color: AppTheme.textSecondary),
                labelResolver: (_) => tr('ndvi_baseline'),
              ),
            ),
          ],
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: yInterval,
              getTitlesWidget: (v, _) => Text(
                v.toStringAsFixed(2),
                style: const TextStyle(
                    fontSize: 8, color: AppTheme.textSecondary),
              ),
            ),
          ),
          rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 16,
              interval: 1,
              getTitlesWidget: (v, _) {
                final idx = v.round();
                if (idx != 0 && idx != midIdx && idx != lastIdx) {
                  return const SizedBox.shrink();
                }
                return Text(
                  dateLabel(idx.clamp(0, lastIdx)),
                  style: const TextStyle(
                      fontSize: 8, color: AppTheme.textSecondary),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppTheme.primary,
            strokeWidth: 2,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, _, __, ___) {
                final Color c = spot.y >= 0.4
                    ? AppTheme.success
                    : spot.y >= 0.2
                        ? AppTheme.warning
                        : AppTheme.danger;
                return FlDotCirclePainter(
                  radius: 3,
                  color: c,
                  strokeColor: Colors.white,
                  strokeWidth: 1.5,
                );
              },
            ),
            belowBarData: BarAreaData(show: false),
          ),
        ],
      ),
    ),
  );
}
```

- [ ] **Step 2: Update `_buildAnomalyCard()` to call the new method**

Inside `_buildAnomalyCard()`, find the sparkline block:

```dart
// ── NDVI sparkline ───────────────────────────────────────────────
if (history.isNotEmpty) ...[
  const SizedBox(height: 12),
  _buildNdviSparkline(history),
  const SizedBox(height: 4),
  Text(
    tr('vs_seasonal'),
    style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
  ),
],
```

Replace it with:

```dart
// ── NDVI line chart ───────────────────────────────────────────────
if (history.isNotEmpty) ...[
  const SizedBox(height: 12),
  _buildNdviLineChart(
    history,
    (a['baseline_ndvi'] as num?)?.toDouble() ?? 0.3,
  ),
],
```

- [ ] **Step 3: Delete `_buildNdviSparkline()`**

Remove the entire `_buildNdviSparkline` method (lines 607–646 in the original file). The method signature is:

```dart
Widget _buildNdviSparkline(List<Map<String, dynamic>> history) {
```

Delete from that line to its closing `}`.

- [ ] **Step 4: Hot-restart and verify**

```bash
flutter run
```

Run analysis with a field that has anomaly history. Confirm:
- Anomaly Detection card shows a smooth line chart (not colored bars)
- Dashed horizontal line appears at the baseline NDVI value
- Dots are green/amber/red based on each NDVI reading's zone
- 3 date labels appear at first, middle, last points on X-axis
- Y-axis shows 2–3 NDVI value labels
- No "vs seasonal avg" text (removed with sparkline)
- No RenderFlex or overflow errors

- [ ] **Step 5: Commit**

```bash
git add flutter/lib/screens/dashboard_screen.dart
git commit -m "feat: replace NDVI sparkline with fl_chart line chart with baseline in anomaly card"
```

---

## Self-Review

**Spec coverage:**
- ✅ Vegetation Indices: 4 horizontal range bars with colored zones — Task 1
- ✅ Soil Health: 3 mini range bars with pH/salinity/OM ranges — Task 1
- ✅ Irrigation: semicircular arc gauge for soil moisture — Task 2
- ✅ Anomaly Detection: fl_chart LineChart with dashed baseline, colored dots, date labels — Task 3
- ✅ No touch tooltips — `lineTouchData: const LineTouchData(enabled: false)` in Task 3
- ✅ No new packages — fl_chart already in pubspec
- ✅ `_IndexRangeBar` reused in both Vegetation Indices and Soil Health — Task 1
- ✅ `acquisition_date` field name (not `date`) — used in `dateLabel()` in Task 3

**Type consistency:**
- `_Zone` typedef defined once in Task 1, used in both `_buildViChart` and `_buildSoilChart`
- `_MoistureGauge` defined in Task 2, used in `_buildMoistureGauge` in same task
- `_buildNdviLineChart` signature matches call site in `_buildAnomalyCard`
- `fl_chart` import added in Task 1 Step 1, available for all subsequent tasks

**Placeholder scan:** None found.
