import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/field.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../l10n.dart';
import '../widgets/stat_card.dart';
import '../widgets/status_badge.dart';
import '../widgets/loading_card.dart';
import '../utils/pdf_saver.dart';

class DashboardScreen extends StatefulWidget {
  final Field? selectedField;
  const DashboardScreen({super.key, this.selectedField});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with LangListenerMixin<DashboardScreen> {
  Map<String, dynamic>? _data;
  Map<String, dynamic>? _weather;
  Map<String, dynamic>? _anomaly;
  bool _loading = false;
  String? _error;
  String? _step;
  bool _alertSending = false;
  String? _alertMessage;
  bool _pdfExporting = false;

  @override
  void didUpdateWidget(DashboardScreen old) {
    super.didUpdateWidget(old);
    if (widget.selectedField?.id != old.selectedField?.id) {
      setState(() { _data = null; _error = null; _alertMessage = null; _weather = null; _anomaly = null; });
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _runAnalysis() async {
    if (widget.selectedField == null) return;
    final fieldId = widget.selectedField!.id;
    if (mounted) setState(() { _loading = true; _error = null; _data = null; _alertMessage = null; _step = null; });

    // Use a rolling 12-month window ending today
    final now = DateTime.now();
    final endDate = _fmtDate(now);
    final startDate = _fmtDate(DateTime(now.year - 1, now.month, now.day));

    try {
      // Step 1 — satellite analysis (creates vegetation indices)
      if (mounted) setState(() => _step = '🛰 Running satellite analysis…');
      try {
        await ApiService.analyzeSatellite(fieldId, startDate, endDate);
      } catch (_) {
        // indices may already exist — continue
      }

      // Step 2 — ML full analysis
      if (mounted) setState(() => _step = '🤖 Running ML models…');
      final d = await ApiService.fullAnalysis(fieldId);
      if (mounted) setState(() => _data = d);

      // Step 3 — current weather (non-blocking)
      if (mounted) setState(() => _step = null);
      try {
        final w = await ApiService.getCurrentWeather(fieldId);
        if (mounted) setState(() => _weather = w);
      } catch (_) {}

      // Step 4 — temporal anomaly detection (non-blocking)
      try {
        final a = await ApiService.getAnomalyDetection(fieldId);
        if (mounted && a.isNotEmpty) setState(() => _anomaly = a);
      } catch (_) {}
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() { _loading = false; _step = null; });
    }
  }

  Future<void> _sendAlert() async {
    if (widget.selectedField == null) return;
    if (mounted) setState(() { _alertSending = true; _alertMessage = null; });
    try {
      final result = await ApiService.sendEmailAlert(widget.selectedField!.id);
      if (mounted) setState(() => _alertMessage = result['success'] == true
          ? '✅ ${result['message']}'
          : '⚠ ${result['message']}');
    } catch (e) {
      if (mounted) setState(() => _alertMessage = '⚠ ${e.toString().replaceAll('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => _alertSending = false);
    }
  }

  Future<void> _exportPdf() async {
    if (widget.selectedField == null) return;
    final fieldId = widget.selectedField!.id;
    final fieldName = widget.selectedField!.name;
    if (mounted) setState(() => _pdfExporting = true);
    try {
      final bytes = await ApiService.exportPdf(fieldId);
      await savePdf(
        bytes,
        'Virdexa_${fieldName.replaceAll(' ', '_')}.pdf',
      );
    } catch (e) {
      if (mounted) setState(() => _alertMessage =
          '⚠ ${e.toString().replaceAll('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => _pdfExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.selectedField == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: EmptyCard(
            message: tr('select_field'),
            icon: Icons.agriculture_outlined,
          ),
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
                    Text(widget.selectedField!.name,
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: context.appTextPrimary)),
                    if (widget.selectedField!.cropType != null)
                      Text(
                        widget.selectedField!.cropType!.toUpperCase(),
                        style: TextStyle(
                            fontSize: 12, color: context.appTextSecondary),
                      ),
                  ],
                ),
              ),
              if (_weather != null) _buildTempBadge(_weather!),
              if (_data != null)
                IconButton(
                  tooltip: tr('refresh'),
                  onPressed: _loading ? null : _runAnalysis,
                  icon: const Icon(Icons.refresh, color: AppTheme.primary),
                ),
            ],
          ),
          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _runAnalysis,
              icon: _loading
                  ? const SizedBox(
                      width: 16, height: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.play_arrow),
              label: Text(_loading
                  ? (_step ?? tr('running'))
                  : tr('run_analysis')),
            ),
          ),

          if (_data != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _alertSending ? null : _sendAlert,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primary,
                  side: const BorderSide(color: AppTheme.primary),
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                icon: _alertSending
                    ? const SizedBox(
                        width: 16, height: 16,
                        child: CircularProgressIndicator(
                            color: AppTheme.primary, strokeWidth: 2))
                    : const Icon(Icons.email_outlined),
                label: Text(_alertSending ? tr('sending') : tr('send_alert')),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _pdfExporting ? null : _exportPdf,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primary,
                  side: const BorderSide(color: AppTheme.primary),
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                icon: _pdfExporting
                    ? const SizedBox(
                        width: 16, height: 16,
                        child: CircularProgressIndicator(
                            color: AppTheme.primary, strokeWidth: 2))
                    : const Icon(Icons.picture_as_pdf_outlined),
                label: Text(_pdfExporting
                    ? tr('generating_pdf')
                    : tr('export_pdf')),
              ),
            ),
            if (_alertMessage != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: _alertMessage!.startsWith('✅')
                      ? AppTheme.success.withOpacity(0.1)
                      : AppTheme.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _alertMessage!.startsWith('✅')
                        ? AppTheme.success.withOpacity(0.4)
                        : AppTheme.warning.withOpacity(0.4),
                  ),
                ),
                child: Text(
                  _alertMessage!,
                  style: TextStyle(
                    fontSize: 13,
                    color: _alertMessage!.startsWith('✅')
                        ? AppTheme.success
                        : AppTheme.warning,
                  ),
                ),
              ),
            ],
          ],
          const SizedBox(height: 20),
          if (_error != null)
            ErrorCard(message: _error!, onRetry: _runAnalysis)
          else if (_data != null) ...[
            _buildResults(_data!),
            if (_anomaly != null) ...[
              const SizedBox(height: 12),
              _buildAnomalyCard(_anomaly!),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildTempBadge(Map<String, dynamic> w) {
    final temp = (w['temperature_c'] as num?)?.toStringAsFixed(0) ?? '—';
    final cond = w['condition']?.toString() ?? '';
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.warning.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.warning.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wb_sunny, color: AppTheme.warning, size: 16),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$temp°C',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: context.appTextPrimary)),
              if (cond.isNotEmpty)
                Text(cond,
                    style: TextStyle(
                        fontSize: 10, color: context.appTextSecondary)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResults(Map<String, dynamic> d) {
    final stress = d['crop_stress'] as Map<String, dynamic>? ?? {};
    final irrig = d['irrigation'] as Map<String, dynamic>? ?? {};
    final yld = d['yield_prediction'] as Map<String, dynamic>? ?? {};
    final soil = d['soil_assessment'] as Map<String, dynamic>? ?? {};
    final vra = d['vra_zones'] as Map<String, dynamic>? ?? {};
    final vi = d['vegetation_indices'] as Map<String, dynamic>? ?? {};

    final conf = ((stress['confidence'] as num?)?.toDouble() ?? 0) * 100;
    final readiness =
        (yld['harvest_readiness_pct'] as num?)?.toDouble() ?? 0;

    return Column(
      children: [
        _grid([
          StatCard(
            title: tr('crop_health'),
            value: stress['prediction']?.toString() ?? '—',
            icon: Icons.eco,
            iconColor: _stressColor(stress['prediction']?.toString()),
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(label: stress['prediction']?.toString() ?? '—'),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: conf / 100,
                  backgroundColor: context.appTrackBg,
                  color: AppTheme.primary,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
                const SizedBox(height: 2),
                Text('${conf.toStringAsFixed(0)}% ${tr('confidence')}',
                    style: TextStyle(
                        fontSize: 11, color: context.appTextSecondary)),
              ],
            ),
          ),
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
        ]),
        const SizedBox(height: 12),
        _grid([
          StatCard(
            title: tr('yield_forecast'),
            value:
                '${(yld['predicted_yield_tha'] as num?)?.toStringAsFixed(2) ?? '—'} t/ha',
            icon: Icons.grain,
            iconColor: const Color(0xFF8B5CF6),
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(
                  value: readiness / 100,
                  backgroundColor: context.appTrackBg,
                  color: const Color(0xFF8B5CF6),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
                const SizedBox(height: 2),
                Text(
                    '${tr('harvest_readiness')}: ${readiness.toStringAsFixed(0)}%',
                    style: TextStyle(
                        fontSize: 11, color: context.appTextSecondary)),
              ],
            ),
          ),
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
        ]),
        const SizedBox(height: 12),
        _grid([
          StatCard(
            title: tr('vra_zones'),
            value: vra['zone']?.toString() ?? '—',
            icon: Icons.map,
            iconColor: AppTheme.warning,
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(label: vra['zone']?.toString() ?? '—'),
                const SizedBox(height: 6),
                Text(
                  vra['fertiliser_recommendation']?.toString() ?? '—',
                  style: TextStyle(
                      fontSize: 12, color: context.appTextSecondary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          StatCard(
            title: tr('vegetation_indices'),
            value:
                'NDVI: ${(vi['ndvi'] as num?)?.toStringAsFixed(3) ?? '—'}',
            icon: Icons.satellite_alt,
            iconColor: AppTheme.success,
            subtitle:
                'EVI: ${(vi['evi'] as num?)?.toStringAsFixed(3) ?? '—'}  |  '
                'NDWI: ${(vi['ndwi'] as num?)?.toStringAsFixed(3) ?? '—'}  |  '
                'NDRE: ${(vi['ndre'] as num?)?.toStringAsFixed(3) ?? '—'}',
            trailing: vi.isNotEmpty ? _buildViChart(vi) : null,
          ),
        ]),
      ],
    );
  }

  Widget _buildAnomalyCard(Map<String, dynamic> a) {
    final severity = a['severity'] as String? ?? 'normal';
    final dev = (a['ndvi_deviation_pct'] as num?)?.toDouble() ?? 0;
    final curNdvi = (a['current_ndvi'] as num?)?.toStringAsFixed(3) ?? '—';
    final basNdvi = (a['baseline_ndvi'] as num?)?.toStringAsFixed(3) ?? '—';
    final anomaly = a['anomaly_detected'] as bool? ?? false;
    final msg = a['alert_message'] as String? ?? '';
    final history = (a['history'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    final Color severityColor = switch (severity) {
      'watch'    => const Color(0xFFF59E0B),
      'warning'  => const Color(0xFFEF4444),
      'critical' => const Color(0xFF7C3AED),
      _          => AppTheme.success,
    };
    final String severityLabel = switch (severity) {
      'watch'    => tr('anomaly_watch'),
      'warning'  => tr('anomaly_warning'),
      'critical' => tr('anomaly_critical'),
      _          => tr('anomaly_normal'),
    };

    final bool rising = dev >= 0;
    final devStr = '${rising ? '+' : ''}${dev.toStringAsFixed(1)}%';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.appCardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: anomaly ? severityColor.withOpacity(0.5) : context.appTrackBg,
          width: anomaly ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────────
          Row(
            children: [
              Icon(Icons.biotech, color: severityColor, size: 20),
              const SizedBox(width: 8),
              Text(
                tr('anomaly_detection'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: context.appTextPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: severityColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  severityLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: severityColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Current vs Baseline row ──────────────────────────────────────
          Row(
            children: [
              _anomalyStat(tr('ndvi_current'), curNdvi, context.appTextPrimary),
              const SizedBox(width: 16),
              _anomalyStat(tr('ndvi_baseline'), basNdvi, context.appTextSecondary),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Icon(
                        rising ? Icons.arrow_upward : Icons.arrow_downward,
                        size: 14,
                        color: rising ? AppTheme.success : severityColor,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        devStr,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: rising ? AppTheme.success : severityColor,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    rising ? tr('above_baseline') : tr('below_baseline'),
                    style: TextStyle(fontSize: 10, color: context.appTextSecondary),
                  ),
                ],
              ),
            ],
          ),

          // ── NDVI line chart ──────────────────────────────────────────────
          if (history.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildNdviLineChart(
              history,
              (a['baseline_ndvi'] as num?)?.toDouble() ?? 0.3,
            ),
          ],

          // ── Alert message ────────────────────────────────────────────────
          if (anomaly && msg.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: severityColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: severityColor.withOpacity(0.25)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber_rounded,
                      size: 14, color: severityColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      msg,
                      style: TextStyle(fontSize: 12, color: severityColor),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _anomalyStat(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(fontSize: 10, color: context.appTextSecondary)),
        const SizedBox(height: 2),
        Text(value,
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: valueColor)),
      ],
    );
  }

  Widget _grid(List<Widget> children) {
    return LayoutBuilder(builder: (ctx, constraints) {
      final twoCol = constraints.maxWidth > 600;
      if (twoCol) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children
              .map((c) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                          right: c == children.first ? 6 : 0,
                          left: c == children.last ? 6 : 0),
                      child: c,
                    ),
                  ))
              .toList(),
        );
      }
      return Column(
          children: children
              .map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 12), child: c))
              .toList());
    });
  }

  Color _stressColor(String? p) {
    switch (p) {
      case 'Healthy': return AppTheme.success;
      case 'Stressed': return AppTheme.warning;
      case 'Diseased': return AppTheme.danger;
      default: return context.appTextSecondary;
    }
  }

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

  Widget _buildSoilChart(Map<String, dynamic> soil) {
    final ph  = (soil['soil_ph']            as num?)?.toDouble();
    final sal = (soil['salinity_ds_m']      as num?)?.toDouble();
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
        if (ph  != null) _IndexRangeBar(label: 'pH',   value: ph,  min: 4, max: 10, zones: zonesPh),
        if (sal != null) _IndexRangeBar(label: 'Sal.', value: sal, min: 0, max: 8,  zones: zonesSal),
        if (om  != null) _IndexRangeBar(label: 'O.M.', value: om,  min: 0, max: 6,  zones: zonesOm, unit: '%'),
      ],
    );
  }

  Widget _buildMoistureGauge(Map<String, dynamic> irrig) {
    final moisture = (irrig['soil_moisture_pct'] as num?)?.toDouble();
    if (moisture == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: SizedBox(
        height: 80,
        child: CustomPaint(
          painter: _MoistureGauge(
            moisture,
            textColor: context.appTextPrimary,
            subTextColor: context.appTextSecondary,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }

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
      return '${(m >= 0 && m < months.length) ? months[m] : ''} ${parts[2]}';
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
                color: context.appTextSecondary.withOpacity(0.5),
                strokeWidth: 1.5,
                dashArray: [4, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  style: TextStyle(
                      fontSize: 8, color: context.appTextSecondary),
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
                  style: TextStyle(
                      fontSize: 8, color: context.appTextSecondary),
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
                    style: TextStyle(
                        fontSize: 8, color: context.appTextSecondary),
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
              barWidth: 2,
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
}

// ── _Zone typedef ─────────────────────────────────────────────────────────────

typedef _Zone = ({double start, double end, Color color});

// ── _IndexRangeBar ────────────────────────────────────────────────────────────

class _IndexRangeBar extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final List<_Zone> zones;
  final String unit;

  const _IndexRangeBar({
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
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: context.appTextSecondary,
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
                      color: context.appTrackBg,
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
            width: 42,
            child: Text(
              '$displayVal$unit',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: context.appTextPrimary,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

// ── _MoistureGauge ────────────────────────────────────────────────────────────

class _MoistureGauge extends CustomPainter {
  final double moisture;
  final Color textColor;
  final Color subTextColor;

  const _MoistureGauge(this.moisture, {required this.textColor, required this.subTextColor});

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
      canvas.drawArc(
          rect, math.pi + prev * math.pi, (segFrac - prev) * math.pi, false, trackPaint);
      prev = segFrac;
    }

    // Draw filled arc up to moisture %
    final fraction = (moisture / 100).clamp(0.0, 1.0);
    if (fraction > 0) {
      final fillPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..color = _fillColor;
      canvas.drawArc(rect, math.pi, fraction * math.pi, false, fillPaint);
    }

    // Indicator dot at sweep end
    final angle = math.pi + fraction * math.pi;
    final dotX = cx + radius * math.cos(angle);
    final dotY = cy + radius * math.sin(angle);
    canvas.drawCircle(Offset(dotX, dotY), 5.5, Paint()..color = Colors.white);
    canvas.drawCircle(
      Offset(dotX, dotY), 5.5,
      Paint()
        ..color = _fillColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Percentage text centered in arc
    final pctText = '${moisture.toStringAsFixed(0)}%';
    final tp = TextPainter(
      text: TextSpan(
        text: pctText,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height - 2));

    // "Soil Moisture" sub-label
    final lbl = TextPainter(
      text: TextSpan(
        text: 'Soil Moisture',
        style: TextStyle(fontSize: 8, color: subTextColor),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    lbl.paint(canvas, Offset(cx - lbl.width / 2, cy - 1));
  }

  @override
  bool shouldRepaint(_MoistureGauge old) => old.moisture != moisture || old.textColor != textColor;
}
