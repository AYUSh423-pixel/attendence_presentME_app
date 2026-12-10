/// User-configurable thresholds and grace periods.
class AppSettings {
  const AppSettings({
    this.targetPercentage = 75.0,
    this.geofenceEarlyMinutes = 15,
    this.checkDelayMinutes = 10,
    this.absentGraceMinutes = 5,
  });

  final double targetPercentage;
  final int geofenceEarlyMinutes;
  final int checkDelayMinutes;
  final int absentGraceMinutes;

  AppSettings copyWith({
    double? targetPercentage,
    int? geofenceEarlyMinutes,
    int? checkDelayMinutes,
    int? absentGraceMinutes,
  }) {
    return AppSettings(
      targetPercentage: targetPercentage ?? this.targetPercentage,
      geofenceEarlyMinutes: geofenceEarlyMinutes ?? this.geofenceEarlyMinutes,
      checkDelayMinutes: checkDelayMinutes ?? this.checkDelayMinutes,
      absentGraceMinutes: absentGraceMinutes ?? this.absentGraceMinutes,
    );
  }

  Map<String, dynamic> toJson() => {
        'targetPercentage': targetPercentage,
        'geofenceEarlyMinutes': geofenceEarlyMinutes,
        'checkDelayMinutes': checkDelayMinutes,
        'absentGraceMinutes': absentGraceMinutes,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        targetPercentage:
            (json['targetPercentage'] as num?)?.toDouble() ?? 75.0,
        geofenceEarlyMinutes:
            (json['geofenceEarlyMinutes'] as num?)?.toInt() ?? 15,
        checkDelayMinutes: (json['checkDelayMinutes'] as num?)?.toInt() ?? 10,
        absentGraceMinutes: (json['absentGraceMinutes'] as num?)?.toInt() ?? 5,
      );
}
