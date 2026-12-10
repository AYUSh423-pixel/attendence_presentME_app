/// Represents a campus geofence zone (or exclusion zone such as a canteen).
class CampusZone {
  const CampusZone({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    this.radiusMeters = 150.0,
    this.isExclusion = false,
  });

  final String id;
  final String name;
  final double lat;
  final double lng;
  final double radiusMeters;

  /// When true (e.g. Canteen or Hostel), being inside this circle blocks
  /// automatic/check-in attendance even if it overlaps a campus zone.
  final bool isExclusion;

  CampusZone copyWith({
    String? id,
    String? name,
    double? lat,
    double? lng,
    double? radiusMeters,
    bool? isExclusion,
  }) {
    return CampusZone(
      id: id ?? this.id,
      name: name ?? this.name,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      isExclusion: isExclusion ?? this.isExclusion,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'lat': lat,
        'lng': lng,
        'radiusMeters': radiusMeters,
        'isExclusion': isExclusion,
      };

  factory CampusZone.fromJson(Map<String, dynamic> json) => CampusZone(
        id: json['id'] as String,
        name: json['name'] as String,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        radiusMeters: (json['radiusMeters'] as num?)?.toDouble() ?? 150.0,
        isExclusion: (json['isExclusion'] as bool?) ?? false,
      );
}
