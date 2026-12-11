import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/field.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../l10n.dart';
import '../widgets/loading_card.dart';
import '../widgets/status_badge.dart';

class AnalyticsScreen extends StatefulWidget {
  final Field? selectedField;
  const AnalyticsScreen({super.key, this.selectedField});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> with LangListenerMixin<AnalyticsScreen> {
  List<dynamic>? _history;
  List<dynamic>? _indexHistory;
  String? _error;
  bool _guideExpanded = false;

  @override
  void initState() {
    super.initState();
    if (widget.selectedField != null) _load();
  }

  @override
  void didUpdateWidget(AnalyticsScreen old) {
    super.didUpdateWidget(old);
    if (widget.selectedField?.id != old.selectedField?.id &&
        widget.selectedField != null) {
      _load();
    }
  }

  Future<void> _load() async {
    if (mounted) setState(() { _history = null; _indexHistory = null; _error = null; });
    try {
      final results = await Future.wait([
        ApiService.getPredictionHistory(widget.selectedField!.id),
        ApiService.getIndexHistory(widget.selectedField!.id),
      ]);
      if (mounted) setState(() {
        _history = results[0];
        _indexHistory = results[1];
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.selectedField == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: EmptyCard(message: tr('select_field'), icon: Icons.show_chart),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('analytics'),
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: context.appTextPrimary)),
                    Text(widget.selectedField!.name,
                        style: TextStyle(
                            fontSize: 13, color: context.appTextSecondary)),
                  ],
                ),
              ),
              if (_history != null)
                IconButton(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh, color: AppTheme.primary),
                  tooltip: 'Refresh',
                ),
            ],
          ),
          const SizedBox(height: 12),

          _buildGuide(),
          const SizedBox(height: 12),

          if (_error != null)
            ErrorCard(message: _error!, onRetry: _load)
          else if (_history == null)
            const LoadingCard()
          else if (_history!.isEmpty && (_indexHistory == null || _indexHistory!.isEmpty))
            EmptyCard(message: tr('no_history'), icon: Icons.history)
          else ...[
            if (_indexHistory != null && _indexHistory!.isNotEmpty) ...[
              _buildLatestSummary(),
              const SizedBox(height: 16),
              _buildNdviChart(),
              const SizedBox(height: 16),
              _buildVegIndicesBarChart(),
              const SizedBox(height: 16),
              _buildWaterIndicesBarChart(),
              const SizedBox(height: 16),
              _buildIndicesTable(),
              const SizedBox(height: 16),
            ],
            _buildHistoryList(),
          ],
        ],
      ),
    );
  }

  // ── Index guide ─────────────────────────────────────────────────────────────

  Widget _buildGuide() {
    return Container(
      decoration: context.appCardDeco,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _guideExpanded = !_guideExpanded),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.info_outline,
                        color: AppTheme.primary, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(tr('index_guide_title'),
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.appTextPrimary)),
                  ),
                  Icon(
                    _guideExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: context.appTextSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (_guideExpanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _indexCard(
                    name: 'NDVI — Crop Greenness',
                    description:
                        'Measures how green and dense your crop is using satellite red & near-infrared light.',
                    ranges: [
                      ('>0.6', 'Excellent — lush, healthy crops', AppTheme.success),
                      ('0.4–0.6', 'Good — healthy vegetation', const Color(0xFF84CC16)),
                      ('0.2–0.4', 'Fair — moderate/sparse growth', AppTheme.warning),
                      ('<0.2', 'Poor — stressed, bare, or diseased', AppTheme.danger),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _indexCard(
                    name: 'EVI — Enhanced Vegetation Index',
                    description:
                        'Similar to NDVI but more accurate for very dense crops where NDVI saturates.',
                    ranges: [
                      ('>0.5', 'Excellent canopy density', AppTheme.success),
                      ('0.3–0.5', 'Good growth', const Color(0xFF84CC16)),
                      ('0.1–0.3', 'Moderate', AppTheme.warning),
                      ('<0.1', 'Poor/sparse', AppTheme.danger),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _indexCard(
                    name: 'NDWI — Water Content',
                    description:
                        'Detects water stress in crops. High values = well-watered; low values = drought stress.',
                    ranges: [
                      ('>0.2', 'Well irrigated', AppTheme.success),
                      ('0 to 0.2', 'Adequate moisture', const Color(0xFF84CC16)),
                      ('-0.2 to 0', 'Mild water stress', AppTheme.warning),
                      ('<-0.2', 'Severe drought stress', AppTheme.danger),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _indexCard(
                    name: 'NDRE — Chlorophyll (Nitrogen)',
                    description:
                        'Sensitive to chlorophyll and nitrogen levels. Low NDRE often means the crop needs fertiliser.',
                    ranges: [
                      ('>0.4', 'High chlorophyll — well nourished', AppTheme.success),
                      ('0.2–0.4', 'Adequate nutrition', const Color(0xFF84CC16)),
                      ('0.1–0.2', 'Low chlorophyll — consider fertiliser', AppTheme.warning),
                      ('<0.1', 'Nitrogen deficiency', AppTheme.danger),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _indexCard(
                    name: 'LAI — Leaf Area Index',
                    description:
                        'How many layers of leaves cover the ground. Higher = more photosynthesis = better yield potential.',
                    ranges: [
                      ('>4', 'Dense canopy — excellent', AppTheme.success),
                      ('2–4', 'Good canopy coverage', const Color(0xFF84CC16)),
                      ('1–2', 'Sparse canopy', AppTheme.warning),
                      ('<1', 'Very sparse / early stage', AppTheme.danger),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _indexCard({
    required String name,
    required String description,
    required List<(String, String, Color)> ranges,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.appTextPrimary)),
        const SizedBox(height: 2),
        Text(description,
            style: TextStyle(
                fontSize: 12, color: context.appTextSecondary)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: ranges.map((r) {
            return Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: r.$3.withOpacity(0.12),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: r.$3.withOpacity(0.3)),
              ),
              child: RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: '${r.$1}  ',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: r.$3),
                    ),
                    TextSpan(
                      text: r.$2,
                      style: TextStyle(
                          fontSize: 11, color: context.appTextSecondary),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ── Latest snapshot summary ──────────────────────────────────────────────────

  Widget _buildLatestSummary() {
    final latest = _indexHistory!.first;
    final ndvi = (latest['ndvi'] as num?)?.toDouble() ?? 0;
    final evi  = (latest['evi']  as num?)?.toDouble() ?? 0;
    final ndwi = (latest['ndwi'] as num?)?.toDouble() ?? 0;
    final ndre = (latest['ndre'] as num?)?.toDouble() ?? 0;
    final lai  = (latest['lai']  as num?)?.toDouble() ?? 0;
    final date = (latest['acquisition_date']?.toString() ?? '').split('T').first;

    return Container(
      decoration: context.appCardDeco,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(tr('latest_snapshot'),
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.appTextPrimary)),
              const Spacer(),
              Text(date,
                  style: TextStyle(
                      fontSize: 12, color: context.appTextSecondary)),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            children: [
              Row(children: [
                Expanded(child: _SnapshotTile(label: 'Crop Health', value: ndvi,
                    color: _ndviColor(ndvi), status: _ndviLabel(ndvi),
                    fraction: ndvi.clamp(0.0, 1.0))),
                const SizedBox(width: 8),
                Expanded(child: _SnapshotTile(label: 'Crop Density', value: evi,
                    color: _eviColor(evi), status: _eviLabel(evi),
                    fraction: evi.clamp(0.0, 1.0))),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: _SnapshotTile(label: 'Water Level', value: ndwi,
                    color: _ndwiColor(ndwi), status: _ndwiLabel(ndwi),
                    fraction: ((ndwi + 1) / 2).clamp(0.0, 1.0))),
                const SizedBox(width: 8),
                Expanded(child: _SnapshotTile(label: 'Nutrition', value: ndre,
                    color: _ndreColor(ndre), status: _ndreLabel(ndre),
                    fraction: ndre.clamp(0.0, 1.0))),
              ]),
              const SizedBox(height: 8),
              _SnapshotTile(label: 'Leaf Cover', value: lai,
                  color: _laiColor(lai), status: _laiLabel(lai),
                  isLai: true, fraction: (lai / 8).clamp(0.0, 1.0)),
            ],
          ),
        ],
      ),
    );
  }

  // ── NDVI line chart with thresholds ─────────────────────────────────────────

  Widget _buildNdviChart() {
    if (_indexHistory == null || _indexHistory!.isEmpty) return const SizedBox.shrink();

    final records = _indexHistory!.reversed.toList();
    final spots = records.asMap().entries.map((e) {
      final ndvi = (e.value['ndvi'] as num?)?.toDouble() ?? 0;
      return FlSpot(e.key.toDouble(), ndvi.clamp(0.0, 1.0));
    }).toList();

    return Container(
      decoration: context.appCardDeco,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Crop Health Over Time',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: context.appTextPrimary)),
          const SizedBox(height: 4),
          Text('How healthy your crop has been. Higher line = healthier crop.',
              style: TextStyle(fontSize: 11, color: context.appTextSecondary)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            children: [
              _ThresholdLabel(color: AppTheme.success, label: 'Excellent'),
              _ThresholdLabel(color: const Color(0xFF84CC16), label: 'Good'),
              _ThresholdLabel(color: AppTheme.warning, label: 'Fair'),
              _ThresholdLabel(color: AppTheme.danger, label: 'Poor'),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: 0.2,
                  getDrawingHorizontalLine: (v) {
                    Color c = context.appTrackBg;
                    if ((v - 0.6).abs() < 0.01) c = AppTheme.success.withOpacity(0.4);
                    if ((v - 0.4).abs() < 0.01) c = const Color(0xFF84CC16).withOpacity(0.4);
                    if ((v - 0.2).abs() < 0.01) c = AppTheme.warning.withOpacity(0.4);
                    return FlLine(color: c, strokeWidth: 1.5,
                        dashArray: (v == 0.2 || v == 0.4 || v == 0.6) ? [4, 4] : null);
                  },
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      interval: 0.2,
                      getTitlesWidget: (v, _) => Text(
                        v.toStringAsFixed(1),
                        style: TextStyle(
                            fontSize: 10, color: context.appTextSecondary),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      interval: 1,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= records.length) {
                          return const SizedBox.shrink();
                        }
                        final step =
                            (records.length / 5).ceil().clamp(1, 999);
                        if (idx % step != 0 &&
                            idx != records.length - 1) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(_dateLbl(records[idx]),
                              style: TextStyle(
                                  fontSize: 8,
                                  color: context.appTextSecondary)),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                minY: 0,
                maxY: 1,
                lineTouchData: const LineTouchData(enabled: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: AppTheme.primary,
                    barWidth: 3,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, _, __, ___) =>
                          FlDotCirclePainter(
                            radius: 4,
                            color: _ndviColor(spot.y),
                            strokeWidth: 0,
                          ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppTheme.primary.withOpacity(0.07),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Bar charts ───────────────────────────────────────────────────────────────

  Widget _buildVegIndicesBarChart() {
    final records = _indexHistory!.take(10).toList().reversed.toList();
    if (records.isEmpty) return const SizedBox.shrink();

    final groups = records.asMap().entries.map((e) {
      final ndvi = (e.value['ndvi'] as num?)?.toDouble() ?? 0;
      final evi  = (e.value['evi']  as num?)?.toDouble() ?? 0;
      final ndre = (e.value['ndre'] as num?)?.toDouble() ?? 0;
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(toY: ndvi.clamp(0.0, 1.0), color: _ndviColor(ndvi), width: 6,
              borderRadius: BorderRadius.circular(3)),
          BarChartRodData(toY: evi.clamp(0.0, 1.0), color: _eviColor(evi), width: 6,
              borderRadius: BorderRadius.circular(3)),
          BarChartRodData(toY: ndre.clamp(0.0, 1.0), color: _ndreColor(ndre), width: 6,
              borderRadius: BorderRadius.circular(3)),
        ],
      );
    }).toList();

    return Container(
      decoration: context.appCardDeco,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Crop Condition',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: context.appTextPrimary)),
          const SizedBox(height: 2),
          Text('How healthy, dense, and nourished your crop is over time.',
              style: TextStyle(fontSize: 11, color: context.appTextSecondary)),
          const SizedBox(height: 8),
          _Legend(items: const [
            ('Health', AppTheme.primary),
            ('Density', AppTheme.accent),
            ('Nutrition', Color(0xFF8B5CF6)),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            height: 185,
            child: BarChart(BarChartData(
              barGroups: groups,
              gridData: FlGridData(
                drawVerticalLine: false,
                horizontalInterval: 0.2,
                getDrawingHorizontalLine: (_) =>
                    FlLine(color: context.appTrackBg, strokeWidth: 1),
              ),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 32,
                    interval: 0.2,
                    getTitlesWidget: (v, _) => Text(
                      v.toStringAsFixed(1),
                      style: TextStyle(
                          fontSize: 9, color: context.appTextSecondary),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    getTitlesWidget: (v, _) {
                      final idx = v.toInt();
                      if (idx < 0 || idx >= records.length) {
                        return const SizedBox.shrink();
                      }
                      if (records.length > 5 && idx % 2 != 0) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(_dateLbl(records[idx]),
                            style: TextStyle(
                                fontSize: 8,
                                color: context.appTextSecondary)),
                      );
                    },
                  ),
                ),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              maxY: 1,
              minY: 0,
              barTouchData: BarTouchData(enabled: false),
            )),
          ),
        ],
      ),
    );
  }

  Widget _buildWaterIndicesBarChart() {
    final records = _indexHistory!.take(10).toList().reversed.toList();
    if (records.isEmpty) return const SizedBox.shrink();

    final groups = records.asMap().entries.map((e) {
      final ndwi = (e.value['ndwi'] as num?)?.toDouble() ?? 0;
      final lai  = ((e.value['lai'] as num?)?.toDouble() ?? 0) / 8.0;
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
              toY: ndwi.clamp(-1.0, 1.0),
              color: _ndwiColor(ndwi), width: 8,
              borderRadius: BorderRadius.circular(3)),
          BarChartRodData(
              toY: lai.clamp(0.0, 1.0),
              color: AppTheme.success, width: 8,
              borderRadius: BorderRadius.circular(3)),
        ],
      );
    }).toList();

    return Container(
      decoration: context.appCardDeco,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Water & Leaf Cover',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: context.appTextPrimary)),
          const SizedBox(height: 2),
          Text('Water level in your crop. Green bars = good water. Red bars = needs irrigation.',
              style: TextStyle(fontSize: 11, color: context.appTextSecondary)),
          const SizedBox(height: 8),
          _Legend(items: const [
            ('Water Level', AppTheme.accent),
            ('Leaf Cover', AppTheme.success),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: BarChart(BarChartData(
              barGroups: groups,
              gridData: FlGridData(
                drawVerticalLine: false,
                horizontalInterval: 0.5,
                getDrawingHorizontalLine: (v) => FlLine(
                  color: v == 0
                      ? Colors.grey.shade400
                      : context.appTrackBg,
                  strokeWidth: v == 0 ? 1.5 : 1,
                ),
              ),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 36,
                    interval: 0.5,
                    getTitlesWidget: (v, _) => Text(
                      v.toStringAsFixed(1),
                      style: TextStyle(
                          fontSize: 9, color: context.appTextSecondary),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    getTitlesWidget: (v, _) {
                      final idx = v.toInt();
                      if (idx < 0 || idx >= records.length) {
                        return const SizedBox.shrink();
                      }
                      if (records.length > 5 && idx % 2 != 0) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(_dateLbl(records[idx]),
                            style: TextStyle(
                                fontSize: 8,
                                color: context.appTextSecondary)),
                      );
                    },
                  ),
                ),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              maxY: 1,
              minY: -1,
              barTouchData: BarTouchData(enabled: false),
            )),
          ),
        ],
      ),
    );
  }

  // ── Indices table ─────────────────────────────────────────────────────────────

  Widget _buildIndicesTable() {
    return Container(
      decoration: context.appCardDeco,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Field Records',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.appTextPrimary)),
          ),
          const Divider(height: 1),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _indexHistory!.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, indent: 16, endIndent: 16),
            itemBuilder: (ctx, i) {
              final h = _indexHistory![i] as Map<String, dynamic>;
              final date =
                  (h['acquisition_date']?.toString() ?? '').split('T').first;
              final ndvi = (h['ndvi'] as num?)?.toDouble() ?? 0;
              final evi  = (h['evi']  as num?)?.toDouble() ?? 0;
              final ndwi = (h['ndwi'] as num?)?.toDouble() ?? 0;
              final ndre = (h['ndre'] as num?)?.toDouble() ?? 0;
              final lai  = (h['lai']  as num?)?.toDouble() ?? 0;
              final ndviC = _ndviColor(ndvi);
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(date,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: context.appTextPrimary)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: ndviC.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(_ndviLabel(ndvi),
                              style: TextStyle(
                                  fontSize: 11,
                                  color: ndviC,
                                  fontWeight: FontWeight.w600)),
                        ),
                        const Spacer(),
                        Text('Health: ${_ndviLabel(ndvi)}',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: ndviC)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: ndvi.clamp(0.0, 1.0),
                        minHeight: 5,
                        backgroundColor: context.appTrackBg,
                        valueColor: AlwaysStoppedAnimation(ndviC),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _MiniIndexStat('Density', _eviLabel(evi), _eviColor(evi)),
                        _MiniIndexStat('Water', _ndwiLabel(ndwi), _ndwiColor(ndwi)),
                        _MiniIndexStat('Nutrition', _ndreLabel(ndre), _ndreColor(ndre)),
                        _MiniIndexStat('Leaves', _laiLabel(lai), _laiColor(lai)),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Prediction history ────────────────────────────────────────────────────────

  Widget _buildHistoryList() {
    if (_history == null || _history!.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: context.appCardDeco,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(tr('prediction_history'),
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.appTextPrimary)),
          ),
          const Divider(height: 1),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _history!.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, indent: 16),
            itemBuilder: (ctx, i) {
              final h = _history![i] as Map<String, dynamic>;
              final resultData = h['result_data'] as Map<String, dynamic>? ?? {};
              final pred = resultData['prediction']?.toString() ?? '—';
              final conf = ((h['confidence'] as num?)?.toDouble() ?? 0) * 100;
              final model = h['model_type']?.toString() ?? '';
              final date = h['predicted_at']?.toString().split('T').first ?? '';
              return ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.analytics_outlined,
                      color: AppTheme.primary, size: 18),
                ),
                title: Row(
                  children: [
                    StatusBadge(label: pred),
                    const SizedBox(width: 8),
                    Text(
                      model.replaceAll('_', ' ').toUpperCase(),
                      style: TextStyle(
                          fontSize: 10, color: context.appTextSecondary),
                    ),
                  ],
                ),
                subtitle: Text(
                  '$date · ${conf.toStringAsFixed(0)}% confidence',
                  style: TextStyle(
                      fontSize: 12, color: context.appTextSecondary),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────

  String _dateLbl(dynamic rec) {
    final d = DateTime.tryParse(rec['acquisition_date']?.toString() ?? '');
    if (d == null) return '';
    return '${d.day}/${d.month}';
  }

  // ── Colour / label helpers ────────────────────────────────────────────────────

  Color _ndviColor(double v) {
    if (v >= 0.6) return AppTheme.success;
    if (v >= 0.4) return const Color(0xFF84CC16);
    if (v >= 0.2) return AppTheme.warning;
    return AppTheme.danger;
  }
  String _ndviLabel(double v) {
    if (v >= 0.6) return 'Excellent';
    if (v >= 0.4) return 'Good';
    if (v >= 0.2) return 'Fair';
    return 'Poor';
  }

  Color _eviColor(double v) {
    if (v >= 0.5) return AppTheme.success;
    if (v >= 0.3) return const Color(0xFF84CC16);
    if (v >= 0.1) return AppTheme.warning;
    return AppTheme.danger;
  }
  String _eviLabel(double v) {
    if (v >= 0.5) return 'Excellent';
    if (v >= 0.3) return 'Good';
    if (v >= 0.1) return 'Moderate';
    return 'Poor';
  }

  Color _ndwiColor(double v) {
    if (v >= 0.2) return AppTheme.success;
    if (v >= 0.0) return const Color(0xFF84CC16);
    if (v >= -0.2) return AppTheme.warning;
    return AppTheme.danger;
  }
  String _ndwiLabel(double v) {
    if (v >= 0.2) return 'Well watered';
    if (v >= 0.0) return 'Adequate';
    if (v >= -0.2) return 'Mild stress';
    return 'Drought';
  }

  Color _ndreColor(double v) {
    if (v >= 0.4) return AppTheme.success;
    if (v >= 0.2) return const Color(0xFF84CC16);
    if (v >= 0.1) return AppTheme.warning;
    return AppTheme.danger;
  }
  String _ndreLabel(double v) {
    if (v >= 0.4) return 'High chlorophyll';
    if (v >= 0.2) return 'Adequate';
    if (v >= 0.1) return 'Low — fertilise';
    return 'Deficient';
  }

  Color _laiColor(double v) {
    if (v >= 4) return AppTheme.success;
    if (v >= 2) return const Color(0xFF84CC16);
    if (v >= 1) return AppTheme.warning;
    return AppTheme.danger;
  }
  String _laiLabel(double v) {
    if (v >= 4) return 'Dense';
    if (v >= 2) return 'Good';
    if (v >= 1) return 'Sparse';
    return 'Very sparse';
  }
}

// ── Snapshot tile ─────────────────────────────────────────────────────────────

class _SnapshotTile extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final String status;
  final bool isLai;
  final double fraction;

  const _SnapshotTile({
    required this.label,
    required this.value,
    required this.color,
    required this.status,
    this.isLai = false,
    this.fraction = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: context.appTextSecondary)),
          const SizedBox(height: 4),
          Text(status,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color)),
          Text(
            isLai ? value.toStringAsFixed(1) : value.toStringAsFixed(2),
            style: TextStyle(
                fontSize: 11, color: context.appTextSecondary),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 4,
              backgroundColor: context.appTrackBg,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Threshold label ───────────────────────────────────────────────────────────

class _ThresholdLabel extends StatelessWidget {
  final Color color;
  final String label;
  const _ThresholdLabel({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18, height: 2,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(label,
            style:
                TextStyle(fontSize: 10, color: color)),
      ],
    );
  }
}

// ── Mini index stat (used in Indices History card list) ───────────────────────

class _MiniIndexStat extends StatelessWidget {
  final String label;
  final String status;
  final Color color;

  const _MiniIndexStat(this.label, this.status, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(label,
              style: TextStyle(fontSize: 9, color: context.appTextSecondary)),
          const SizedBox(height: 2),
          Text(
            status,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}

// ── Legend ────────────────────────────────────────────────────────────────────

class _Legend extends StatelessWidget {
  final List<(String, Color)> items;
  const _Legend({required this.items});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      children: items.map((item) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: item.$2,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 4),
            Text(item.$1,
                style: TextStyle(
                    fontSize: 11, color: context.appTextSecondary)),
          ],
        );
      }).toList(),
    );
  }
}
