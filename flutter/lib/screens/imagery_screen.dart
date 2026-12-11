import 'dart:typed_data';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../models/field.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../l10n.dart';
import '../widgets/loading_card.dart';

class ImageryScreen extends StatefulWidget {
  final Field? selectedField;
  const ImageryScreen({super.key, this.selectedField});

  @override
  State<ImageryScreen> createState() => _ImageryScreenState();
}

class _ImageryScreenState extends State<ImageryScreen> with LangListenerMixin<ImageryScreen> {
  String _bandType = 'truecolor';
  String _startDate = '';
  String _endDate = '';
  double _maxCloudPct = 20.0;
  Uint8List? _imageBytes;
  List<dynamic>? _indexHistory;
  bool _loading = false;
  bool _analyzing = false;
  String? _error;
  String? _analyzeMessage;

  final List<Map<String, String>> _bands = [
    {'key': 'truecolor', 'label': 'True Color'},
    {'key': 'falsecolor', 'label': 'False Color'},
    {'key': 'ndvi', 'label': 'NDVI'},
    {'key': 'agriculture', 'label': 'Agriculture'},
    {'key': 'vegetation', 'label': 'Vegetation'},
    {'key': 'ndre', 'label': 'NDRE'},
  ];

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _endDate = _fmtDate(now);
    _startDate = _fmtDate(now.subtract(const Duration(days: 90)));
    if (widget.selectedField != null) _autoLoad();
  }

  @override
  void didUpdateWidget(ImageryScreen old) {
    super.didUpdateWidget(old);
    if (widget.selectedField?.id != old.selectedField?.id &&
        widget.selectedField != null) {
      setState(() {
        _imageBytes = null;
        _indexHistory = null;
        _error = null;
        _analyzeMessage = null;
      });
      _autoLoad();
    }
  }

  Future<void> _autoLoad() async {
    await _loadHistory();
    // Auto-run satellite analysis; if indices already exist this is fast
    if (mounted && (_indexHistory == null || _indexHistory!.isEmpty)) {
      _runAnalysis();
    }
  }

  Future<void> _loadHistory() async {
    try {
      final h = await ApiService.getIndexHistory(widget.selectedField!.id);
      if (mounted) setState(() => _indexHistory = h);
    } catch (_) {}
  }

  Future<void> _runAnalysis() async {
    if (widget.selectedField == null) return;
    if (mounted) setState(() { _analyzing = true; _analyzeMessage = null; _error = null; });
    try {
      final result = await ApiService.analyzeSatellite(
        widget.selectedField!.id,
        _startDate,
        _endDate,
        maxCloudPct: _maxCloudPct,
      );
      final indices = result['indices'] as Map<String, dynamic>? ?? {};
      final ndvi = (indices['ndvi'] as num?)?.toStringAsFixed(3) ?? '—';
      if (mounted) setState(() => _analyzeMessage = '✅ Analysis complete · NDVI: $ndvi');
      _loadHistory();
    } catch (e) {
      if (mounted) setState(() => _analyzeMessage =
          '⚠ ${e.toString().replaceAll('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  Future<void> _loadImage() async {
    if (widget.selectedField == null) return;
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      final bytes = await ApiService.getBandImage(
        widget.selectedField!.id,
        _bandType,
        _startDate,
        _endDate,
        maxCloudPct: _maxCloudPct,
      );
      if (mounted) setState(() => _imageBytes = bytes);
      _loadHistory();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate(bool isStart) async {
    final initial = DateTime.tryParse(isStart ? _startDate : _endDate) ??
        DateTime(2024, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppTheme.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      final s = _fmtDate(picked);
      // Validate: start must be before end
      if (isStart && DateTime.parse(s).isAfter(DateTime.parse(_endDate))) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Start date must be before end date')));
        return;
      }
      if (!isStart && DateTime.parse(s).isBefore(DateTime.parse(_startDate))) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('End date must be after start date')));
        return;
      }
      if (mounted) setState(() {
        if (isStart) _startDate = s; else _endDate = s;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.selectedField == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: EmptyCard(
              message: tr('select_field'), icon: Icons.satellite_alt),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('imagery'),
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: context.appTextPrimary)),
          Text(widget.selectedField!.name,
              style: TextStyle(
                  fontSize: 13, color: context.appTextSecondary)),
          const SizedBox(height: 16),

          // Band selector chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _bands.map((b) {
              final selected = _bandType == b['key'];
              return ChoiceChip(
                label: Text(b['label']!),
                selected: selected,
                onSelected: (_) => setState(() => _bandType = b['key']!),
                selectedColor: AppTheme.primary,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : context.appTextPrimary,
                  fontWeight: FontWeight.w500,
                ),
                backgroundColor: context.appCardBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: selected ? AppTheme.primary : Colors.grey.shade300,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Date range row
          Row(
            children: [
              Expanded(
                child: _DateButton(
                  label: tr('start_date'),
                  value: _startDate,
                  onTap: () => _pickDate(true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DateButton(
                  label: tr('end_date'),
                  value: _endDate,
                  onTap: () => _pickDate(false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Cloud cover slider
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.appCardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.appTrackBg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.cloud_outlined,
                        size: 16, color: context.appTextSecondary),
                    const SizedBox(width: 8),
                    Text('Max Cloud Cover',
                        style: TextStyle(
                            fontSize: 13, color: context.appTextSecondary)),
                    const Spacer(),
                    Text(
                      '${_maxCloudPct.toStringAsFixed(0)}%',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.appTextPrimary),
                    ),
                  ],
                ),
                Slider(
                  value: _maxCloudPct,
                  min: 0,
                  max: 100,
                  divisions: 20,
                  activeColor: AppTheme.primary,
                  inactiveColor: context.appTrackBg,
                  onChanged: (v) => setState(() => _maxCloudPct = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Step 1 — Run satellite pipeline (creates vegetation indices)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: (_analyzing || _loading) ? null : _runAnalysis,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: _analyzing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.analytics),
              label: Text(_analyzing
                  ? 'Running Satellite Analysis…'
                  : 'Run Satellite Analysis'),
            ),
          ),
          if (_analyzeMessage != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: _analyzeMessage!.startsWith('✅')
                    ? AppTheme.success.withOpacity(0.1)
                    : AppTheme.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _analyzeMessage!.startsWith('✅')
                      ? AppTheme.success.withOpacity(0.4)
                      : AppTheme.warning.withOpacity(0.4),
                ),
              ),
              child: Text(
                _analyzeMessage!,
                style: TextStyle(
                  fontSize: 13,
                  color: _analyzeMessage!.startsWith('✅')
                      ? AppTheme.success
                      : AppTheme.warning,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.info_outline, size: 13, color: context.appTextSecondary),
              const SizedBox(width: 4),
              Text(
                'Run Satellite Analysis first, then load band images below.',
                style: TextStyle(fontSize: 11, color: context.appTextSecondary),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Step 2 — Load visual band image
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: (_loading || _analyzing) ? null : _loadImage,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primary,
                side: const BorderSide(color: AppTheme.primary),
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: _loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: AppTheme.primary, strokeWidth: 2))
                  : const Icon(Icons.satellite_alt),
              label: Text(_loading ? tr('loading_image') : tr('load_image')),
            ),
          ),
          const SizedBox(height: 20),

          if (_error != null)
            ErrorCard(message: _error!, onRetry: _loadImage)
          else if (_loading)
            LoadingCard(message: tr('loading_image'))
          else if (_imageBytes != null)
            _ZoomableImage(imageBytes: _imageBytes!),

          // Vegetation indices history table
          if (_indexHistory != null && _indexHistory!.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildIndicesTable(),
          ],
        ],
      ),
    );
  }

  Widget _buildIndicesTable() {
    final scrollCtrl = ScrollController();
    return Container(
      decoration: context.appCardDeco,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Vegetation Indices History',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: context.appTextPrimary)),
                Row(
                  children: [
                    Icon(Icons.swipe, size: 14, color: context.appTextSecondary),
                    const SizedBox(width: 4),
                    Text('scroll',
                        style: TextStyle(
                            fontSize: 11, color: context.appTextSecondary)),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Scrollbar(
            controller: scrollCtrl,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: scrollCtrl,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: 8),
              child: DataTable(
                headingRowColor:
                    WidgetStateProperty.all(AppTheme.primary.withOpacity(0.06)),
                columnSpacing: 24,
                horizontalMargin: 16,
                headingTextStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.appTextPrimary),
                dataTextStyle:
                    TextStyle(fontSize: 12, color: context.appTextSecondary),
                columns: const [
                  DataColumn(label: Text('Date')),
                  DataColumn(label: Text('NDVI'), numeric: true),
                  DataColumn(label: Text('EVI'), numeric: true),
                  DataColumn(label: Text('NDWI'), numeric: true),
                  DataColumn(label: Text('NDRE'), numeric: true),
                  DataColumn(label: Text('LAI'), numeric: true),
                  DataColumn(label: Text('BSI'), numeric: true),
                ],
                rows: _indexHistory!.map((h) {
                  final date =
                      (h['acquisition_date']?.toString() ?? '').split('T').first;
                  String fmt(String key) {
                    final v = (h[key] as num?)?.toDouble();
                    return v != null ? v.toStringAsFixed(3) : '—';
                  }

                  return DataRow(cells: [
                    DataCell(Text(date,
                        style: TextStyle(color: context.appTextPrimary))),
                    DataCell(Text(fmt('ndvi'),
                        style: TextStyle(
                            color: _ndviColor(
                                (h['ndvi'] as num?)?.toDouble() ?? 0),
                            fontWeight: FontWeight.w600))),
                    DataCell(Text(fmt('evi'))),
                    DataCell(Text(fmt('ndwi'))),
                    DataCell(Text(fmt('ndre'))),
                    DataCell(Text(fmt('lai'))),
                    DataCell(Text(fmt('bsi'))),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _ndviColor(double v) {
    if (v >= 0.5) return AppTheme.success;
    if (v >= 0.2) return AppTheme.warning;
    return AppTheme.danger;
  }
}

class _DateButton extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _DateButton(
      {required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: context.appCardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today,
                size: 16, color: AppTheme.primary),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 10, color: context.appTextSecondary)),
                Text(value,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: context.appTextPrimary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Zoomable satellite image ──────────────────────────────────────────────────

class _ZoomableImage extends StatefulWidget {
  final Uint8List imageBytes;
  const _ZoomableImage({required this.imageBytes});

  @override
  State<_ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState extends State<_ZoomableImage> {
  final TransformationController _ctrl = TransformationController();
  static const double _minScale = 1.0;
  static const double _maxScale = 8.0;
  static const double _viewHeight = 320.0;
  Offset? _doubleTapFocal;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _zoom(double factor, Offset focal) {
    final current = _ctrl.value.getMaxScaleOnAxis();
    final next = (current * factor).clamp(_minScale, _maxScale);
    final scale = next / current;
    if ((scale - 1).abs() < 0.0001) return;
    final tx = _ctrl.value.entry(0, 3);
    final ty = _ctrl.value.entry(1, 3);
    _ctrl.value = Matrix4.identity()
      ..translate(
        focal.dx * (1 - scale) + tx * scale,
        focal.dy * (1 - scale) + ty * scale,
      )
      ..scale(next);
  }

  void _reset() => _ctrl.value = Matrix4.identity();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, constraints) {
      final center = Offset(constraints.maxWidth / 2, _viewHeight / 2);
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: _viewHeight,
          child: Stack(
            children: [
              // Image with interactive zoom/pan
              Listener(
                behavior: HitTestBehavior.opaque,
                onPointerSignal: (event) {
                  if (event is PointerScrollEvent) {
                    GestureBinding.instance.pointerSignalResolver.register(
                      event,
                      (resolved) {
                        if (resolved is PointerScrollEvent) {
                          _zoom(
                            resolved.scrollDelta.dy < 0 ? 1.15 : 1 / 1.15,
                            resolved.localPosition,
                          );
                        }
                      },
                    );
                  }
                },
                child: GestureDetector(
                  onDoubleTapDown: (d) => _doubleTapFocal = d.localPosition,
                  onDoubleTap: () {
                    final focal = _doubleTapFocal ?? center;
                    _ctrl.value.getMaxScaleOnAxis() > 1.5
                        ? _reset()
                        : _zoom(2.5, focal);
                    _doubleTapFocal = null;
                  },
                  child: InteractiveViewer(
                    transformationController: _ctrl,
                    minScale: _minScale,
                    maxScale: _maxScale,
                    child: Image.memory(
                      widget.imageBytes,
                      width: double.infinity,
                      height: _viewHeight,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),

              // Zoom controls — bottom-right
              Positioned(
                bottom: 12,
                right: 12,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ZoomBtn(
                      icon: Icons.add,
                      tooltip: 'Zoom in',
                      onTap: () => _zoom(1.5, center),
                    ),
                    const SizedBox(height: 4),
                    _ZoomBtn(
                      icon: Icons.center_focus_strong_outlined,
                      tooltip: 'Reset zoom',
                      onTap: _reset,
                    ),
                    const SizedBox(height: 4),
                    _ZoomBtn(
                      icon: Icons.remove,
                      tooltip: 'Zoom out',
                      onTap: () => _zoom(1 / 1.5, center),
                    ),
                  ],
                ),
              ),

              // Scale indicator — bottom-left
              Positioned(
                bottom: 12,
                left: 12,
                child: ValueListenableBuilder<Matrix4>(
                  valueListenable: _ctrl,
                  builder: (_, matrix, __) {
                    final scale = matrix.getMaxScaleOnAxis();
                    return AnimatedOpacity(
                      opacity: scale > 1.05 ? 1.0 : 0.6,
                      duration: const Duration(milliseconds: 200),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${scale.toStringAsFixed(1)}×',
                          style: TextStyle(
                            color: context.appCardBg,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Usage hint — top-left, fades once zoomed
              Positioned(
                top: 10,
                left: 10,
                child: ValueListenableBuilder<Matrix4>(
                  valueListenable: _ctrl,
                  builder: (_, matrix, __) {
                    final zoomed = matrix.getMaxScaleOnAxis() > 1.05;
                    return AnimatedOpacity(
                      opacity: zoomed ? 0.0 : 0.75,
                      duration: const Duration(milliseconds: 400),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black45,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.zoom_in, color: Colors.white, size: 12),
                            SizedBox(width: 4),
                            Text(
                              'Pinch or scroll to zoom · Double-tap to toggle',
                              style: TextStyle(
                                  color: Colors.white, fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _ZoomBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _ZoomBtn(
      {required this.icon, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: context.appCardBg,
        elevation: 3,
        shadowColor: Colors.black26,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 18, color: AppTheme.primary),
          ),
        ),
      ),
    );
  }
}
