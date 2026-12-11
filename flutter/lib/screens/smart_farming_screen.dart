import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/field.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../l10n.dart';
import '../widgets/loading_card.dart';

typedef _Zone = ({double start, double end, Color color});

class SmartFarmingScreen extends StatefulWidget {
  final Field? selectedField;
  const SmartFarmingScreen({super.key, this.selectedField});

  @override
  State<SmartFarmingScreen> createState() => _SmartFarmingScreenState();
}

class _SmartFarmingScreenState extends State<SmartFarmingScreen> with LangListenerMixin<SmartFarmingScreen> {
  Map<String, dynamic>? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.selectedField != null) _load();
  }

  @override
  void didUpdateWidget(SmartFarmingScreen old) {
    super.didUpdateWidget(old);
    if (widget.selectedField?.id != old.selectedField?.id &&
        widget.selectedField != null) {
      _load();
    }
  }

  Future<void> _load() async {
    if (mounted) setState(() { _data = null; _error = null; });
    try {
      final d = await ApiService.getWeather(widget.selectedField!.id);
      if (mounted) setState(() => _data = d);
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
          child: EmptyCard(message: tr('select_field'), icon: Icons.wb_sunny),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('smart_farming'),
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: context.appTextPrimary)),
          Text(widget.selectedField!.name,
              style: TextStyle(
                  fontSize: 13, color: context.appTextSecondary)),
          const SizedBox(height: 16),
          if (_error != null)
            ErrorCard(message: _error!, onRetry: _load)
          else if (_data == null)
            const LoadingCard()
          else
            _buildContent(_data!),
        ],
      ),
    );
  }

  Widget _buildContent(Map<String, dynamic> d) {
    final current = d['current'] as Map<String, dynamic>? ?? {};
    final forecast = d['forecast'] as List<dynamic>? ?? [];
    final alerts = d['alerts'] as List<dynamic>? ?? [];
    final planting = d['planting_recommendation'] as Map<String, dynamic>? ?? {};
    final score = ((planting['suitability_score'] as num?)?.toDouble() ?? 0) * 100;

    return Column(
      children: [
        // Current weather card
        Container(
          decoration: context.appCardDeco,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.wb_sunny, color: AppTheme.warning, size: 28),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('current_weather'),
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: context.appTextPrimary)),
                      Text(
                        current['condition']?.toString() ?? '—',
                        style: TextStyle(
                            color: context.appTextSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    '${(current['temperature_c'] as num?)?.toStringAsFixed(0) ?? '—'}°C',
                    style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: context.appTextPrimary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _WeatherStat(
                      icon: Icons.water_drop_outlined,
                      label: tr('humidity'),
                      value:
                          '${(current['humidity_pct'] as num?)?.toStringAsFixed(0) ?? '—'}%'),
                  _WeatherStat(
                      icon: Icons.air,
                      label: tr('wind'),
                      value:
                          '${(current['wind_speed_kmh'] as num?)?.toStringAsFixed(0) ?? '—'} km/h'),
                  _WeatherStat(
                      icon: Icons.grain,
                      label: tr('precipitation'),
                      value:
                          '${(current['precipitation_mm'] as num?)?.toStringAsFixed(1) ?? '—'} mm'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 7-day forecast
        if (forecast.isNotEmpty) ...[
          Container(
            decoration: context.appCardDeco,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('forecast'),
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: context.appTextPrimary)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 90,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: forecast.length,
                    itemBuilder: (ctx, i) {
                      final day = forecast[i] as Map<String, dynamic>;
                      // DD/MM format for Pakistani users
                      final parts = day['date']?.toString().split('-') ?? [];
                      final date = parts.length == 3
                          ? '${parts[2]}/${parts[1]}'
                          : '—';
                      final condition =
                          day['condition']?.toString().toLowerCase() ?? '';
                      return Container(
                        width: 70,
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: i == 0
                              ? AppTheme.primary.withValues(alpha: 0.12)
                              : context.appTrackBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: i == 0
                                ? AppTheme.primary.withValues(alpha: 0.35)
                                : context.appTrackBg,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(date,
                                style: TextStyle(
                                    fontSize: 10,
                                    color: context.appTextSecondary)),
                            const SizedBox(height: 4),
                            Icon(_weatherIcon(condition),
                                color: _weatherIconColor(condition), size: 20),
                            const SizedBox(height: 4),
                            Text(
                              '${(day['temp_max'] as num?)?.toStringAsFixed(0) ?? '—'}°',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: context.appTextPrimary),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                _buildForecastChart(forecast),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Planting suitability
        Container(
          decoration: context.appCardDeco,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 80,
                    height: 80,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: score / 100.0,
                          backgroundColor: context.appTrackBg,
                          color: _scoreColor(score),
                          strokeWidth: 8,
                        ),
                        Text(
                          '${score.toStringAsFixed(0)}%',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _scoreColor(score)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('planting_score'),
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: context.appTextPrimary)),
                        const SizedBox(height: 6),
                        if (planting['ideal_date'] != null)
                          Text(
                            '${tr('ideal_date')}: ${planting['ideal_date']}',
                            style: TextStyle(
                                fontSize: 12, color: context.appTextSecondary),
                          ),
                        if (planting['water_requirement_mm'] != null)
                          Text(
                            '${tr('water_req')}: ${(planting['water_requirement_mm'] as num).toStringAsFixed(0)} mm',
                            style: TextStyle(
                                fontSize: 12, color: context.appTextSecondary),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              _buildPlantingFactors(current),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Alerts
        Container(
          decoration: context.appCardDeco,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('alerts'),
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.appTextPrimary)),
              const SizedBox(height: 12),
              if (alerts.isEmpty)
                Row(
                  children: [
                    const Icon(Icons.check_circle,
                        color: AppTheme.success, size: 18),
                    const SizedBox(width: 8),
                    Text(tr('no_alerts'),
                        style: TextStyle(
                            color: context.appTextSecondary, fontSize: 13)),
                  ],
                )
              else
                ...alerts.map((a) {
                  final alert = a as Map<String, dynamic>;
                  final severity =
                      alert['severity']?.toString() ?? 'medium';
                  final color = severity == 'high'
                      ? AppTheme.danger
                      : AppTheme.warning;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: color.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber, color: color, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            alert['message']?.toString() ?? '—',
                            style: TextStyle(
                                fontSize: 13, color: color),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildForecastChart(List<dynamic> forecast) {
    final temps = forecast
        .map((d) => ((d as Map<String, dynamic>)['temp_max'] as num?)?.toDouble() ?? 0)
        .toList();
    if (temps.isEmpty) return const SizedBox.shrink();
    final maxY = (temps.reduce(math.max) + 6).ceilToDouble();
    final minY = math.max(0.0, (temps.reduce(math.min) - 4).floorToDouble());
    final bars = <BarChartGroupData>[
      for (int i = 0; i < forecast.length; i++)
        BarChartGroupData(x: i, barRods: [
          BarChartRodData(
            toY: temps[i],
            color: temps[i] > 35
                ? AppTheme.warning
                : temps[i] < 15
                    ? Colors.lightBlue
                    : AppTheme.success,
            width: 26,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ]),
    ];
    return SizedBox(
      height: 110,
      child: BarChart(
        BarChartData(
          barGroups: bars,
          barTouchData: BarTouchData(enabled: false),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          maxY: maxY,
          minY: minY,
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 20,
                getTitlesWidget: (val, _) {
                  final i = val.toInt();
                  if (i < 0 || i >= temps.length) return const SizedBox();
                  return Text(
                    '${temps[i].toStringAsFixed(0)}°',
                    style: TextStyle(fontSize: 9, color: context.appTextSecondary),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 18,
                getTitlesWidget: (val, _) {
                  final i = val.toInt();
                  if (i < 0 || i >= forecast.length) return const SizedBox();
                  final day = forecast[i] as Map<String, dynamic>;
                  final parts = day['date']?.toString().split('-') ?? [];
                  final label = parts.length == 3 ? '${parts[2]}/${parts[1]}' : '';
                  return Text(label,
                      style: TextStyle(fontSize: 9, color: context.appTextSecondary));
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlantingFactors(Map<String, dynamic> current) {
    final temp = (current['temperature_c'] as num?)?.toDouble() ?? 0;
    final hum = (current['humidity_pct'] as num?)?.toDouble() ?? 0;
    final precip = ((current['precipitation_mm'] as num?)?.toDouble() ?? 0).clamp(0.0, 30.0);
    final tempZones = <_Zone>[
      (start: 0.0, end: 15.0, color: Colors.lightBlue),
      (start: 15.0, end: 28.0, color: AppTheme.success),
      (start: 28.0, end: 38.0, color: AppTheme.warning),
      (start: 38.0, end: 50.0, color: AppTheme.danger),
    ];
    final humZones = <_Zone>[
      (start: 0.0, end: 30.0, color: AppTheme.danger),
      (start: 30.0, end: 70.0, color: AppTheme.success),
      (start: 70.0, end: 100.0, color: AppTheme.warning),
    ];
    final precipZones = <_Zone>[
      (start: 0.0, end: 0.5, color: AppTheme.warning),
      (start: 0.5, end: 10.0, color: AppTheme.success),
      (start: 10.0, end: 30.0, color: AppTheme.danger),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 20),
        Text(tr('current_weather'),
            style: TextStyle(fontSize: 11, color: context.appTextSecondary)),
        const SizedBox(height: 8),
        _SFRangeBar(
          label: tr('temperature'),
          value: temp.clamp(0, 50),
          min: 0,
          max: 50,
          zones: tempZones,
          unit: '°C',
        ),
        const SizedBox(height: 6),
        _SFRangeBar(
          label: tr('humidity'),
          value: hum,
          min: 0,
          max: 100,
          zones: humZones,
          unit: '%',
        ),
        const SizedBox(height: 6),
        _SFRangeBar(
          label: tr('precipitation'),
          value: precip,
          min: 0,
          max: 30,
          zones: precipZones,
          unit: 'mm',
          decimals: 1,
        ),
      ],
    );
  }

  IconData _weatherIcon(String condition) {
    if (condition.contains('rain') || condition.contains('drizzle') ||
        condition.contains('shower')) return Icons.grain;
    if (condition.contains('thunder') || condition.contains('storm')) {
      return Icons.electric_bolt;
    }
    if (condition.contains('snow') || condition.contains('sleet')) {
      return Icons.ac_unit;
    }
    if (condition.contains('cloud') || condition.contains('overcast') ||
        condition.contains('fog') || condition.contains('mist')) {
      return Icons.cloud;
    }
    if (condition.contains('wind')) return Icons.air;
    return Icons.wb_sunny;
  }

  Color _weatherIconColor(String condition) {
    if (condition.contains('rain') || condition.contains('drizzle') ||
        condition.contains('shower') || condition.contains('thunder') ||
        condition.contains('storm')) return AppTheme.accent;
    if (condition.contains('cloud') || condition.contains('overcast') ||
        condition.contains('fog') || condition.contains('mist')) {
      return context.appTextSecondary;
    }
    if (condition.contains('snow') || condition.contains('sleet')) {
      return Colors.lightBlue;
    }
    return AppTheme.warning;
  }

  Color _scoreColor(double s) {
    if (s >= 70) return AppTheme.success;
    if (s >= 40) return AppTheme.warning;
    return AppTheme.danger;
  }
}

class _WeatherStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _WeatherStat(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppTheme.accent, size: 20),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.appTextPrimary)),
          Text(label,
              style: TextStyle(
                  fontSize: 10, color: context.appTextSecondary)),
        ],
      ),
    );
  }
}

class _SFRangeBar extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final List<_Zone> zones;
  final String unit;
  final int decimals;

  const _SFRangeBar({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.zones,
    required this.unit,
    this.decimals = 0,
  });

  Color _colorForValue() {
    for (final z in zones) {
      if (value >= z.start && value < z.end) return z.color;
    }
    return zones.last.color;
  }

  @override
  Widget build(BuildContext context) {
    final range = max - min;
    final fraction = range > 0 ? ((value - min) / range).clamp(0.0, 1.0) : 0.0;
    return Row(
      children: [
        SizedBox(
          width: 76,
          child: Text(
            label,
            style: TextStyle(fontSize: 11, color: context.appTextSecondary),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 8,
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: context.appTrackBg,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: fraction,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _colorForValue(),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 52,
          child: Text(
            '${value.toStringAsFixed(decimals)}$unit',
            textAlign: TextAlign.right,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: context.appTextPrimary),
          ),
        ),
      ],
    );
  }
}
