import 'package:flutter/material.dart';
import '../models/farm.dart';
import '../models/field.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../l10n.dart';
import '../widgets/loading_card.dart';

class FarmsScreen extends StatefulWidget {
  final void Function(Field) onFieldSelected;
  final Field? selectedField;

  const FarmsScreen({
    super.key,
    required this.onFieldSelected,
    this.selectedField,
  });

  @override
  State<FarmsScreen> createState() => _FarmsScreenState();
}

class _FarmsScreenState extends State<FarmsScreen> with LangListenerMixin<FarmsScreen> {
  List<Farm>? _farms;
  String? _error;

  Future<void> _confirmDeleteFarm(BuildContext context, Farm farm) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(tr('delete_farm'),
            style: TextStyle(color: context.appTextPrimary)),
        content: Text(
            'Are you sure you want to delete "${farm.name}"? This will also delete all fields and data associated with it.',
            style: TextStyle(color: context.appTextSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('cancel'),
                style: TextStyle(color: context.appTextSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('delete')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await ApiService.deleteFarm(farm.id);
        _load();
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
          );
        }
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() { _farms = null; _error = null; });
    try {
      final farms = await ApiService.getFarms();
      if (mounted) setState(() => _farms = farms);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    }
  }

  void _showFields(BuildContext context, Farm farm) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FieldSheet(
        farm: farm,
        selectedField: widget.selectedField,
        onFieldSelected: (f) {
          Navigator.pop(context);
          widget.onFieldSelected(f);
        },
      ),
    );
  }

  Future<void> _showAddFarmDialog(BuildContext context) async {
    final nameCtrl     = TextEditingController();
    final districtCtrl = TextEditingController();
    final provinceCtrl = TextEditingController();
    final latCtrl      = TextEditingController();
    final lngCtrl      = TextEditingController();
    bool saving = false;
    String? err;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.agriculture, color: AppTheme.primary),
              const SizedBox(width: 10),
              Text(tr('add_farm'),
                  style: TextStyle(color: context.appTextPrimary, fontSize: 18)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: '${tr('farm_name')} *',
                    prefixIcon: const Icon(Icons.drive_file_rename_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: districtCtrl,
                  decoration: InputDecoration(
                    labelText: '${tr('district')} (optional)',
                    prefixIcon: const Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: provinceCtrl,
                  decoration: InputDecoration(
                    labelText: '${tr('province')} (optional)',
                    prefixIcon: const Icon(Icons.map_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.primary.withOpacity(0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.satellite_alt, color: AppTheme.primary, size: 14),
                          SizedBox(width: 6),
                          Text(
                            'Farm Location (for satellite imagery)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: latCtrl,
                              keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true, signed: true),
                              decoration: InputDecoration(
                                labelText: '${tr('latitude')} *',
                                hintText: 'e.g. 30.3753',
                                prefixIcon: Icon(Icons.north, size: 18),
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: lngCtrl,
                              keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true, signed: true),
                              decoration: InputDecoration(
                                labelText: '${tr('longitude')} *',
                                hintText: 'e.g. 69.3451',
                                prefixIcon: Icon(Icons.east, size: 18),
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tip: open Google Maps, long-press your farm and copy the coordinates shown.',
                        style: TextStyle(fontSize: 10, color: context.appTextSecondary),
                      ),
                    ],
                  ),
                ),
                if (err != null) ...[
                  const SizedBox(height: 10),
                  Text(err!, style: TextStyle(color: AppTheme.danger, fontSize: 13)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(tr('cancel'), style: TextStyle(color: context.appTextSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(100, 42),
              ),
              onPressed: saving
                  ? null
                  : () async {
                      if (nameCtrl.text.trim().isEmpty) {
                        setS(() => err = tr('farm_name_required'));
                        return;
                      }
                      if (latCtrl.text.trim().isEmpty || lngCtrl.text.trim().isEmpty) {
                        setS(() => err = tr('coords_required'));
                        return;
                      }
                      final lat = double.tryParse(latCtrl.text.trim());
                      final lng = double.tryParse(lngCtrl.text.trim());
                      if (lat == null || lng == null ||
                          lat < -90 || lat > 90 ||
                          lng < -180 || lng > 180) {
                        setS(() => err = tr('invalid_coords'));
                        return;
                      }
                      setS(() { saving = true; err = null; });
                      try {
                        await ApiService.createFarm(
                          name: nameCtrl.text.trim(),
                          district: districtCtrl.text.trim(),
                          province: provinceCtrl.text.trim(),
                          latitude: lat,
                          longitude: lng,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        _load();
                      } catch (e) {
                        setS(() {
                          saving = false;
                          err = e.toString().replaceAll('Exception: ', '');
                        });
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(tr('save')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddFarmDialog(context),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(tr('add_farm')),
      ),
      body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('farms'),
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: context.appTextPrimary)),
          const SizedBox(height: 4),
          Text(tr('tap_to_select'),
              style: TextStyle(
                  fontSize: 13, color: context.appTextSecondary)),
          const SizedBox(height: 16),
          if (_error != null)
            ErrorCard(message: _error!, onRetry: _load)
          else if (_farms == null)
            const LoadingCard()
          else if (_farms!.isEmpty)
            EmptyCard(
                message: tr('no_farms'), icon: Icons.agriculture_outlined)
          else
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: GridView.builder(
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 340,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.4,
                  ),
                  itemCount: _farms!.length,
                  itemBuilder: (ctx, i) {
                    final farm = _farms![i];
                    return GestureDetector(
                      onTap: () => _showFields(ctx, farm),
                      child: Container(
                        decoration: context.appCardDeco,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.agriculture,
                                      color: AppTheme.primary, size: 22),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    farm.name,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: context.appTextPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            if (farm.district != null)
                              Row(children: [
                                Icon(Icons.location_on_outlined,
                                    size: 14,
                                    color: context.appTextSecondary),
                                const SizedBox(width: 4),
                                Text(farm.district!,
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: context.appTextSecondary)),
                              ]),
                            const SizedBox(height: 4),
                            if (farm.areaHa != null)
                              Text(
                                '${farm.areaHa!.toStringAsFixed(1)} ha',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: context.appTextSecondary),
                              ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.accent.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    tr('fields'),
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.primary,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => _confirmDeleteFarm(ctx, farm),
                                  borderRadius: BorderRadius.circular(6),
                                  child: const Padding(
                                    padding: EdgeInsets.all(4),
                                    child: Icon(Icons.delete_outline,
                                        size: 18,
                                        color: AppTheme.danger),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    ),
  );
  }
}

class _FieldSheet extends StatefulWidget {
  final Farm farm;
  final Field? selectedField;
  final void Function(Field) onFieldSelected;

  const _FieldSheet({
    required this.farm,
    required this.onFieldSelected,
    this.selectedField,
  });

  @override
  State<_FieldSheet> createState() => _FieldSheetState();
}

class _FieldSheetState extends State<_FieldSheet> {
  List<Field>? _fields;
  String? _error;

  static const _cropTypes = ['wheat', 'rice', 'cotton', 'sugarcane', 'mango'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final fields = await ApiService.getFields(widget.farm.id);
      if (mounted) setState(() => _fields = fields);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _confirmDeleteField(BuildContext context, Field field) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppTheme.danger),
            const SizedBox(width: 10),
            Text(tr('delete_field'),
                style: TextStyle(color: context.appTextPrimary, fontSize: 18)),
          ],
        ),
        content: Text(
          'Are you sure you want to delete "${field.name}"? All analysis data for this field will be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('cancel'),
                style: TextStyle(color: context.appTextSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.danger,
              foregroundColor: Colors.white,
              minimumSize: const Size(90, 42),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('delete')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await ApiService.deleteField(field.id);
        _load();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
          );
        }
      }
    }
  }

  Future<void> _showAddFieldDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final areaCtrl = TextEditingController();
    String? selectedCrop;
    bool saving = false;
    String? err;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.crop_square, color: AppTheme.primary),
              const SizedBox(width: 10),
              Text(tr('add_field'),
                  style: TextStyle(
                      color: context.appTextPrimary, fontSize: 18)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: '${tr('field_name')} *',
                    prefixIcon: const Icon(Icons.drive_file_rename_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: areaCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true),
                  decoration: InputDecoration(
                    labelText: '${tr('area_ha')} (optional)',
                    prefixIcon: Icon(Icons.straighten),
                  ),
                ),
                const SizedBox(height: 14),
                Text('${tr('crop_type')} (optional)',
                    style: TextStyle(
                        fontSize: 12, color: context.appTextSecondary)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _cropTypes.map((crop) {
                    final sel = selectedCrop == crop;
                    return ChoiceChip(
                      label: Text(crop[0].toUpperCase() + crop.substring(1)),
                      selected: sel,
                      onSelected: (_) => setS(() =>
                          selectedCrop = sel ? null : crop),
                      selectedColor: AppTheme.primary,
                      labelStyle: TextStyle(
                        color: sel ? Colors.white : context.appTextPrimary,
                        fontSize: 12,
                      ),
                    );
                  }).toList(),
                ),
                if (err != null) ...[
                  const SizedBox(height: 10),
                  Text(err!,
                      style: TextStyle(
                          color: AppTheme.danger, fontSize: 13)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(tr('cancel'),
                  style: TextStyle(color: context.appTextSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(100, 42),
              ),
              onPressed: saving
                  ? null
                  : () async {
                      if (nameCtrl.text.trim().isEmpty) {
                        setS(() => err = tr('field_name_required'));
                        return;
                      }
                      setS(() { saving = true; err = null; });
                      try {
                        await ApiService.createField(
                          farmId: widget.farm.id,
                          name: nameCtrl.text.trim(),
                          cropType: selectedCrop,
                          areaHa: double.tryParse(areaCtrl.text.trim()),
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        _load();
                      } catch (e) {
                        setS(() {
                          saving = false;
                          err = e.toString().replaceAll('Exception: ', '');
                        });
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : Text(tr('save')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      maxChildSize: 0.9,
      builder: (_, ctrl) => Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.agriculture, color: AppTheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(widget.farm.name,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: context.appTextPrimary)),
                ),
                TextButton.icon(
                  onPressed: () => _showAddFieldDialog(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(tr('add_field')),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(_error!,
                  style: TextStyle(color: AppTheme.danger)),
            )
          else if (_fields == null)
            const Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(color: AppTheme.primary),
            )
          else
            Expanded(
              child: ListView.builder(
                controller: ctrl,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _fields!.length,
                itemBuilder: (ctx, i) {
                  final field = _fields![i];
                  final isSelected =
                      widget.selectedField?.id == field.id;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: isSelected
                        ? AppTheme.primary.withOpacity(0.08)
                        : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: isSelected
                          ? const BorderSide(color: AppTheme.primary)
                          : BorderSide.none,
                    ),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppTheme.accent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.crop_square,
                            color: AppTheme.primary, size: 20),
                      ),
                      title: Text(field.name,
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: context.appTextPrimary)),
                      subtitle: Text(
                        [
                          if (field.cropType != null)
                            field.cropType!.toUpperCase(),
                          if (field.areaHa != null)
                            '${field.areaHa!.toStringAsFixed(1)} ha',
                        ].join(' · '),
                        style: TextStyle(
                            fontSize: 12, color: context.appTextSecondary),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isSelected)
                            const Icon(Icons.check_circle,
                                color: AppTheme.primary)
                          else
                            Icon(Icons.chevron_right,
                                color: context.appTextSecondary),
                          const SizedBox(width: 4),
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => _confirmDeleteField(context, field),
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(Icons.delete_outline,
                                  color: AppTheme.danger, size: 20),
                            ),
                          ),
                        ],
                      ),
                      onTap: () => widget.onFieldSelected(field),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
