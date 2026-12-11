class Farm {
  final String id;
  final String name;
  final String? district;
  final String? province;
  final double? areaHa;

  Farm({
    required this.id,
    required this.name,
    this.district,
    this.province,
    this.areaHa,
  });

  factory Farm.fromJson(Map<String, dynamic> j) => Farm(
        id: j['id'] as String,
        name: j['name'] as String,
        district: j['district'] as String?,
        province: j['province'] as String?,
        areaHa: (j['area_ha'] as num?)?.toDouble(),
      );
}
