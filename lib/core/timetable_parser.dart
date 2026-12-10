/// Parsed candidate class slot extracted from OCR or pasted timetable text.
class ParsedTimetableEntry {
  const ParsedTimetableEntry({
    required this.dayOfWeek,
    required this.startMinutes,
    required this.endMinutes,
    required this.subjectName,
    this.teacherName = '',
    this.block = '',
    this.roomNumber = '',
    this.selected = true,
  });

  final int dayOfWeek;
  final int startMinutes;
  final int endMinutes;
  final String subjectName;
  final String teacherName;
  final String block;
  final String roomNumber;
  final bool selected;

  ParsedTimetableEntry copyWith({
    int? dayOfWeek,
    int? startMinutes,
    int? endMinutes,
    String? subjectName,
    String? teacherName,
    String? block,
    String? roomNumber,
    bool? selected,
  }) {
    return ParsedTimetableEntry(
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      subjectName: subjectName ?? this.subjectName,
      teacherName: teacherName ?? this.teacherName,
      block: block ?? this.block,
      roomNumber: roomNumber ?? this.roomNumber,
      selected: selected ?? this.selected,
    );
  }
}

final _dayRegex = RegExp(
  r'\b(mon(?:day)?|tue(?:sday)?|wed(?:nesday)?|thu(?:rsday)?|fri(?:day)?|sat(?:urday)?|sun(?:day)?)\b',
  caseSensitive: false,
);

final _timeRangeRegex = RegExp(
  r'(\d{1,2})(?:[:.](\d{2}))?\s*(am|pm)?\s*[-–to]+\s*(\d{1,2})(?:[:.](\d{2}))?\s*(am|pm)?',
  caseSensitive: false,
);

int? _parseDay(String token) {
  final t = token.toLowerCase();
  if (t.startsWith('mon')) return 1;
  if (t.startsWith('tue')) return 2;
  if (t.startsWith('wed')) return 3;
  if (t.startsWith('thu')) return 4;
  if (t.startsWith('fri')) return 5;
  if (t.startsWith('sat')) return 6;
  if (t.startsWith('sun')) return 7;
  return null;
}

int _toMinutes24(int hour, int minute, String? amPm, {bool inferCollegePm = false}) {
  var h = hour;
  if (amPm != null) {
    final lower = amPm.toLowerCase();
    if (lower == 'pm' && h < 12) h += 12;
    if (lower == 'am' && h == 12) h = 0;
  } else if (inferCollegePm && h >= 1 && h <= 7) {
    h += 12;
  }
  return (h.clamp(0, 23) * 60) + minute.clamp(0, 59);
}

/// Parses raw OCR / pasted timetable text into candidate [ParsedTimetableEntry] items.
///
/// Tracks the most recently seen weekday header across lines so grid/list
/// timetables like:
/// ```
/// Monday
/// 09:00 - 10:00 Data Structures
/// 10:00 - 11:00 Calculus
/// ```
/// and single-line entries like `Tue 11:00-12:00 Operating Systems` both work.
List<ParsedTimetableEntry> parseTimetableText(
  String rawText, {
  int defaultDayOfWeek = 1,
}) {
  final results = <ParsedTimetableEntry>[];
  var currentDay = defaultDayOfWeek;
  final lines = rawText.split(RegExp(r'\r?\n'));

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trim();
    if (line.isEmpty) continue;

    final dayMatch = _dayRegex.firstMatch(line);
    if (dayMatch != null) {
      currentDay = _parseDay(dayMatch.group(1)!) ?? currentDay;
    }

    final timeMatch = _timeRangeRegex.firstMatch(line);
    if (timeMatch == null) continue;

    final startH = int.tryParse(timeMatch.group(1) ?? '');
    final startM = int.tryParse(timeMatch.group(2) ?? '0') ?? 0;
    final startAmPm = timeMatch.group(3);
    final endH = int.tryParse(timeMatch.group(4) ?? '');
    final endM = int.tryParse(timeMatch.group(5) ?? '0') ?? 0;
    final endAmPm = timeMatch.group(6) ?? startAmPm;

    if (startH == null || endH == null) continue;

    final startMins = _toMinutes24(
      startH,
      startM,
      startAmPm,
      inferCollegePm: startAmPm == null,
    );
    var endMins = _toMinutes24(
      endH,
      endM,
      endAmPm,
      inferCollegePm: endAmPm == null,
    );
    if (endMins <= startMins && endAmPm == null && endH < 12) {
      endMins = _toMinutes24(endH + 12, endM, null);
    }
    if (endMins <= startMins) continue;

    var subject = line
        .replaceFirst(timeMatch.group(0)!, ' ')
        .replaceAll(_dayRegex, ' ')
        .replaceAll(RegExp(r'^[\s\-:|,•]+|[\s\-:|,•]+$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    // If subject was on the next line (common in grid screenshots), peek ahead.
    if (subject.isEmpty && i + 1 < lines.length) {
      final nextLine = lines[i + 1].trim();
      if (nextLine.isNotEmpty &&
          !_timeRangeRegex.hasMatch(nextLine) &&
          !_dayRegex.hasMatch(nextLine)) {
        subject = nextLine;
        i++;
      }
    }

    if (subject.isEmpty) subject = 'Class';

    results.add(
      ParsedTimetableEntry(
        dayOfWeek: currentDay,
        startMinutes: startMins,
        endMinutes: endMins,
        subjectName: subject,
      ),
    );
  }

  return results;
}
