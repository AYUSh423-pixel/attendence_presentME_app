/// Represents a recurring weekly class slot in the timetable.
class TimetableSlot {
  const TimetableSlot({
    required this.id,
    required this.dayOfWeek,
    required this.startMinutes,
    required this.endMinutes,
    required this.subjectId,
    this.teacherName = '',
    this.block = '',
    this.roomNumber = '',
  });

  final String id;

  /// ISO weekday: 1 = Monday .. 7 = Sunday.
  final int dayOfWeek;

  /// Minutes since midnight (0..1439).
  final int startMinutes;

  /// Minutes since midnight (0..1439).
  final int endMinutes;

  final String subjectId;
  final String teacherName;
  final String block;
  final String roomNumber;

  String get formattedTimeRange =>
      '${formatMinutes(startMinutes)} – ${formatMinutes(endMinutes)}';

  String get detailsSummary {
    final parts = <String>[];
    if (teacherName.trim().isNotEmpty) parts.add(teacherName.trim());
    if (block.trim().isNotEmpty) parts.add('Block ${block.trim()}');
    if (roomNumber.trim().isNotEmpty) parts.add('Room ${roomNumber.trim()}');
    return parts.join(' • ');
  }

  static String formatMinutes(int totalMinutes) {
    final hour = (totalMinutes ~/ 60) % 24;
    final minute = totalMinutes % 60;
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String dayName(int dayOfWeek) {
    const names = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    if (dayOfWeek < 1 || dayOfWeek > 7) return 'Day $dayOfWeek';
    return names[dayOfWeek];
  }

  TimetableSlot copyWith({
    String? id,
    int? dayOfWeek,
    int? startMinutes,
    int? endMinutes,
    String? subjectId,
    String? teacherName,
    String? block,
    String? roomNumber,
  }) {
    return TimetableSlot(
      id: id ?? this.id,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      subjectId: subjectId ?? this.subjectId,
      teacherName: teacherName ?? this.teacherName,
      block: block ?? this.block,
      roomNumber: roomNumber ?? this.roomNumber,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'dayOfWeek': dayOfWeek,
        'startMinutes': startMinutes,
        'endMinutes': endMinutes,
        'subjectId': subjectId,
        'teacherName': teacherName,
        'block': block,
        'roomNumber': roomNumber,
      };

  factory TimetableSlot.fromJson(Map<String, dynamic> json) => TimetableSlot(
        id: json['id'] as String,
        dayOfWeek: (json['dayOfWeek'] as num).toInt(),
        startMinutes: (json['startMinutes'] as num).toInt(),
        endMinutes: (json['endMinutes'] as num).toInt(),
        subjectId: json['subjectId'] as String,
        teacherName: (json['teacherName'] as String?) ?? '',
        block: (json['block'] as String?) ?? '',
        roomNumber: (json['roomNumber'] as String?) ?? '',
      );
}
