enum ProofSource {
  geofence,
  scheduledCheck,
  manual;

  String get label => switch (this) {
        ProofSource.geofence => 'Geofence',
        ProofSource.scheduledCheck => 'Scheduled check',
        ProofSource.manual => 'MANUAL',
      };
}

enum SlotStatus {
  upcoming,
  inProgress,
  present,
  absentNoProof,
  cancelled;

  String get label => switch (this) {
        SlotStatus.upcoming => 'Upcoming',
        SlotStatus.inProgress => 'In progress',
        SlotStatus.present => 'Present',
        SlotStatus.absentNoProof => 'Absent (no proof)',
        SlotStatus.cancelled => 'Cancelled',
      };
}

enum PortalStatus {
  unmarked,
  present,
  absent;

  String get label => switch (this) {
        PortalStatus.unmarked => 'Unmarked',
        PortalStatus.present => 'P',
        PortalStatus.absent => 'A',
      };
}

/// Tamper-evident attendance proof record linked into a SHA-256 hash chain.
class ProofRecord {
  const ProofRecord({
    required this.id,
    required this.dateKey,
    required this.slotId,
    required this.subjectId,
    required this.subjectName,
    required this.slotStartMinutes,
    required this.slotEndMinutes,
    required this.timestamp,
    this.arrivalTimestamp,
    this.departureTimestamp,
    this.lat,
    this.lng,
    this.accuracyMeters,
    this.distanceFromZoneMeters,
    this.zoneName,
    required this.source,
    required this.isMocked,
    required this.minutesOnCampus,
    required this.status,
    this.portalStatus = PortalStatus.unmarked,
    required this.previousHash,
    required this.proofCode,
  });

  final String id;
  final String dateKey;
  final String slotId;
  final String subjectId;
  final String subjectName;
  final int slotStartMinutes;
  final int slotEndMinutes;
  final DateTime timestamp;
  final DateTime? arrivalTimestamp;
  final DateTime? departureTimestamp;
  final double? lat;
  final double? lng;
  final double? accuracyMeters;
  final double? distanceFromZoneMeters;
  final String? zoneName;
  final ProofSource source;
  final bool isMocked;
  final int minutesOnCampus;
  final SlotStatus status;
  final PortalStatus portalStatus;
  final String previousHash;
  final String proofCode;

  bool get hasGpsProof =>
      status == SlotStatus.present &&
      source != ProofSource.manual &&
      !isMocked &&
      lat != null &&
      lng != null;

  bool get hasPortalDispute =>
      hasGpsProof && portalStatus == PortalStatus.absent;

  ProofRecord copyWith({
    String? id,
    String? dateKey,
    String? slotId,
    String? subjectId,
    String? subjectName,
    int? slotStartMinutes,
    int? slotEndMinutes,
    DateTime? timestamp,
    DateTime? arrivalTimestamp,
    DateTime? departureTimestamp,
    double? lat,
    double? lng,
    double? accuracyMeters,
    double? distanceFromZoneMeters,
    String? zoneName,
    ProofSource? source,
    bool? isMocked,
    int? minutesOnCampus,
    SlotStatus? status,
    PortalStatus? portalStatus,
    String? previousHash,
    String? proofCode,
  }) {
    return ProofRecord(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      slotId: slotId ?? this.slotId,
      subjectId: subjectId ?? this.subjectId,
      subjectName: subjectName ?? this.subjectName,
      slotStartMinutes: slotStartMinutes ?? this.slotStartMinutes,
      slotEndMinutes: slotEndMinutes ?? this.slotEndMinutes,
      timestamp: timestamp ?? this.timestamp,
      arrivalTimestamp: arrivalTimestamp ?? this.arrivalTimestamp,
      departureTimestamp: departureTimestamp ?? this.departureTimestamp,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      distanceFromZoneMeters:
          distanceFromZoneMeters ?? this.distanceFromZoneMeters,
      zoneName: zoneName ?? this.zoneName,
      source: source ?? this.source,
      isMocked: isMocked ?? this.isMocked,
      minutesOnCampus: minutesOnCampus ?? this.minutesOnCampus,
      status: status ?? this.status,
      portalStatus: portalStatus ?? this.portalStatus,
      previousHash: previousHash ?? this.previousHash,
      proofCode: proofCode ?? this.proofCode,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateKey': dateKey,
        'slotId': slotId,
        'subjectId': subjectId,
        'subjectName': subjectName,
        'slotStartMinutes': slotStartMinutes,
        'slotEndMinutes': slotEndMinutes,
        'timestamp': timestamp.toUtc().toIso8601String(),
        'arrivalTimestamp': arrivalTimestamp?.toUtc().toIso8601String(),
        'departureTimestamp': departureTimestamp?.toUtc().toIso8601String(),
        'lat': lat,
        'lng': lng,
        'accuracyMeters': accuracyMeters,
        'distanceFromZoneMeters': distanceFromZoneMeters,
        'zoneName': zoneName,
        'source': source.name,
        'isMocked': isMocked,
        'minutesOnCampus': minutesOnCampus,
        'status': status.name,
        'portalStatus': portalStatus.name,
        'previousHash': previousHash,
        'proofCode': proofCode,
      };

  factory ProofRecord.fromJson(Map<String, dynamic> json) => ProofRecord(
        id: json['id'] as String,
        dateKey: json['dateKey'] as String,
        slotId: json['slotId'] as String,
        subjectId: json['subjectId'] as String,
        subjectName: json['subjectName'] as String,
        slotStartMinutes: (json['slotStartMinutes'] as num).toInt(),
        slotEndMinutes: (json['slotEndMinutes'] as num).toInt(),
        timestamp: DateTime.parse(json['timestamp'] as String).toLocal(),
        arrivalTimestamp: json['arrivalTimestamp'] != null
            ? DateTime.parse(json['arrivalTimestamp'] as String).toLocal()
            : null,
        departureTimestamp: json['departureTimestamp'] != null
            ? DateTime.parse(json['departureTimestamp'] as String).toLocal()
            : null,
        lat: (json['lat'] as num?)?.toDouble(),
        lng: (json['lng'] as num?)?.toDouble(),
        accuracyMeters: (json['accuracyMeters'] as num?)?.toDouble(),
        distanceFromZoneMeters:
            (json['distanceFromZoneMeters'] as num?)?.toDouble(),
        zoneName: json['zoneName'] as String?,
        source: ProofSource.values.byName(json['source'] as String),
        isMocked: json['isMocked'] as bool,
        minutesOnCampus: (json['minutesOnCampus'] as num).toInt(),
        status: SlotStatus.values.byName(json['status'] as String),
        portalStatus: PortalStatus.values.byName(
          (json['portalStatus'] as String?) ?? 'unmarked',
        ),
        previousHash: json['previousHash'] as String,
        proofCode: json['proofCode'] as String,
      );
}
