class Field {
  final String id;
  final String name;
  final String farmId;
  final String? cropType;
  final double? areaHa;

  Field({
    required this.id,
    required this.name,
    required this.farmId,
    this.cropType,
    this.areaHa,
  });

  factory Field.fromJson(Map<String, dynamic> j) => Field(
        id: j['id'] as String,
        name: j['name'] as String,
        farmId: j['farm_id'] as String,
        cropType: j['crop_type'] as String?,
        areaHa: (j['area_ha'] as num?)?.toDouble(),
      );
}
