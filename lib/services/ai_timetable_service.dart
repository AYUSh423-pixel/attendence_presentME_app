import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/timetable_parser.dart';
import 'cloud_sync_service.dart';

/// Extracts timetable slots via the authenticated Supabase Edge Function
/// (`extract-timetable`), keeping your Gemini API key strictly on the server.
class AiTimetableService {
  const AiTimetableService._();

  static Future<List<ParsedTimetableEntry>> extractFromImage({
    required Uint8List imageBytes,
    required String mimeType,
  }) async {
    if (!CloudSyncService.instance.isEnabled ||
        CloudSyncService.instance.currentUser == null) {
      throw Exception(
        'Sign in with your PresentMe account to use AI timetable scanning.',
      );
    }

    final res = await Supabase.instance.client.functions.invoke(
      'extract-timetable',
      body: {
        'imageBase64': base64Encode(imageBytes),
        'mimeType': mimeType,
      },
    );

    if (res.status != 200) {
      final errMap = res.data is Map<String, dynamic>
          ? res.data as Map<String, dynamic>
          : null;
      throw Exception(
        errMap?['error'] ?? 'AI server returned HTTP ${res.status}',
      );
    }

    final data = res.data as Map<String, dynamic>?;
    if (data == null || data['error'] != null) {
      throw Exception(data?['error'] ?? 'AI extraction failed');
    }

    final list = data['slots'] as List<dynamic>? ?? [];
    final entries = <ParsedTimetableEntry>[];
    for (final item in list) {
      final map = item as Map<String, dynamic>;
      final day = (map['dayOfWeek'] as num?)?.toInt();
      final start = _parseHhMm(map['start'] as String?);
      final end = _parseHhMm(map['end'] as String?);
      final subject = (map['subject'] as String?)?.trim() ?? '';
      if (day == null ||
          day < 1 ||
          day > 7 ||
          start == null ||
          end == null ||
          end <= start ||
          subject.isEmpty) {
        continue;
      }
      entries.add(
        ParsedTimetableEntry(
          dayOfWeek: day,
          startMinutes: start,
          endMinutes: end,
          subjectName: subject,
          teacherName: (map['teacher'] as String?)?.trim() ?? '',
          block: (map['block'] as String?)?.trim() ?? '',
          roomNumber: (map['room'] as String?)?.trim() ?? '',
        ),
      );
    }
    return entries;
  }

  static int? _parseHhMm(String? value) {
    if (value == null) return null;
    final parts = value.trim().split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    if (h < 0 || h > 23 || m < 0 || m > 59) return null;
    return h * 60 + m;
  }
}
