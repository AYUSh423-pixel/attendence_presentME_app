import 'package:flutter_test/flutter_test.dart';
import 'package:presentme/core/attendance_math.dart';
import 'package:presentme/core/geo_utils.dart';
import 'package:presentme/core/hash_chain.dart';
import 'package:presentme/core/slot_status_logic.dart';
import 'package:presentme/core/timetable_parser.dart';
import 'package:presentme/models/campus_zone.dart';
import 'package:presentme/models/proof_record.dart';
import 'package:presentme/models/timetable_slot.dart';

void main() {
  group('Slot status logic', () {
    const slot = TimetableSlot(
      id: 'slot_mon_9',
      dayOfWeek: 1, // Monday
      startMinutes: 9 * 60, // 09:00
      endMinutes: 10 * 60, // 10:00
      subjectId: 'sub_math',
    );

    final monday = DateTime(2026, 12, 7); // 2026-12-07 is a Monday

    test('returns upcoming before start', () {
      final now = DateTime(2026, 12, 7, 8, 30);
      expect(
        computeSlotStatus(slot: slot, date: monday, now: now),
        SlotStatus.upcoming,
      );
    });

    test('returns inProgress during class', () {
      final now = DateTime(2026, 12, 7, 9, 30);
      expect(
        computeSlotStatus(slot: slot, date: monday, now: now),
        SlotStatus.inProgress,
      );
    });

    test('returns absentNoProof after class ends without proof', () {
      final now = DateTime(2026, 12, 7, 10, 15);
      expect(
        computeSlotStatus(slot: slot, date: monday, now: now),
        SlotStatus.absentNoProof,
      );
    });

    test('returns record status when proof exists', () {
      final now = DateTime(2026, 12, 7, 10, 15);
      final record = ProofRecord(
        id: '2026-12-07_slot_mon_9',
        dateKey: '2026-12-07',
        slotId: 'slot_mon_9',
        subjectId: 'sub_math',
        subjectName: 'Calculus',
        slotStartMinutes: 540,
        slotEndMinutes: 600,
        timestamp: DateTime(2026, 12, 7, 9, 10),
        source: ProofSource.scheduledCheck,
        isMocked: false,
        minutesOnCampus: 50,
        status: SlotStatus.present,
        previousHash: genesisHash,
        proofCode: 'abc',
      );
      expect(
        computeSlotStatus(slot: slot, date: monday, now: now, record: record),
        SlotStatus.present,
      );
    });

    test('isWithinSlotWindow allows 15 min before start', () {
      expect(
        isWithinSlotWindow(slot, DateTime(2026, 12, 7, 8, 45)),
        isTrue,
      );
      expect(
        isWithinSlotWindow(slot, DateTime(2026, 12, 7, 8, 44)),
        isFalse,
      );
      expect(
        isWithinSlotWindow(slot, DateTime(2026, 12, 7, 10, 0)),
        isTrue,
      );
    });
  });

  group('Attendance math', () {
    test('calculates percentage and canSkip when above target', () {
      // 9 / 10 = 90%, target 75% => can skip 2 (9 / 12 = 75%)
      final summary = summarizeAttendance(
        attended: 9,
        total: 10,
        targetPercent: 75.0,
      );
      expect(summary.percentage, closeTo(90.0, 0.01));
      expect(summary.canSkip, 2);
      expect(summary.needToAttend, 0);
    });

    test('calculates needToAttend when below target', () {
      // 6 / 10 = 60%, target 75% => (6 + k)/(10 + k) >= 0.75 => k = 6 (12/16 = 75%)
      final summary = summarizeAttendance(
        attended: 6,
        total: 10,
        targetPercent: 75.0,
      );
      expect(summary.percentage, closeTo(60.0, 0.01));
      expect(summary.canSkip, 0);
      expect(summary.needToAttend, 6);
    });

    test('handles zero total safely', () {
      final summary = summarizeAttendance(
        attended: 0,
        total: 0,
        targetPercent: 75.0,
      );
      expect(summary.percentage, 0.0);
      expect(summary.canSkip, 0);
      expect(summary.needToAttend, 1);
    });
  });

  group('Hash chain verification', () {
    ProofRecord buildSealed(String id, String prevHash, {int minutes = 45}) {
      final draft = ProofRecord(
        id: id,
        dateKey: '2026-12-07',
        slotId: 'slot_1',
        subjectId: 'sub_1',
        subjectName: 'Physics',
        slotStartMinutes: 540,
        slotEndMinutes: 600,
        timestamp: DateTime.utc(2026, 12, 7, 9, 10),
        lat: 28.5450,
        lng: 77.1926,
        accuracyMeters: 12.0,
        distanceFromZoneMeters: 42.5,
        zoneName: 'Main Campus',
        source: ProofSource.scheduledCheck,
        isMocked: false,
        minutesOnCampus: minutes,
        status: SlotStatus.present,
        previousHash: prevHash,
        proofCode: '',
      );
      return draft.copyWith(proofCode: computeProofHash(draft));
    }

    test('validates unbroken chain', () {
      final r1 = buildSealed('r1', genesisHash);
      final r2 = buildSealed('r2', r1.proofCode);
      final result = verifyHashChain([r1, r2]);
      expect(result.isValid, isTrue);
      expect(result.checkedCount, 2);
    });

    test('detects tampering in an old record', () {
      final r1 = buildSealed('r1', genesisHash, minutes: 45);
      final r2 = buildSealed('r2', r1.proofCode);
      final tamperedR1 = r1.copyWith(minutesOnCampus: 60);
      final result = verifyHashChain([tamperedR1, r2]);
      expect(result.isValid, isFalse);
      expect(result.brokenRecordId, 'r1');
    });

    test('detects broken link', () {
      final r1 = buildSealed('r1', genesisHash);
      final r2 = buildSealed('r2', 'wrong_prev_hash');
      final result = verifyHashChain([r1, r2]);
      expect(result.isValid, isFalse);
      expect(result.brokenRecordId, 'r2');
    });
  });

  group('Timetable OCR parser', () {
    test('parses day headers, 24h/12h ranges, and subjects', () {
      const sample = '''
Monday
09:00 - 10:00 Data Structures
1:30 PM - 2:30 PM Operating Systems
Wednesday 11:00-12:00 Calculus
''';
      final parsed = parseTimetableText(sample);
      expect(parsed.length, 3);
      expect(parsed[0].dayOfWeek, 1);
      expect(parsed[0].startMinutes, 9 * 60);
      expect(parsed[0].endMinutes, 10 * 60);
      expect(parsed[0].subjectName, 'Data Structures');

      expect(parsed[1].dayOfWeek, 1);
      expect(parsed[1].startMinutes, 13 * 60 + 30);
      expect(parsed[1].endMinutes, 14 * 60 + 30);
      expect(parsed[1].subjectName, 'Operating Systems');

      expect(parsed[2].dayOfWeek, 3);
      expect(parsed[2].startMinutes, 11 * 60);
      expect(parsed[2].endMinutes, 12 * 60);
      expect(parsed[2].subjectName, 'Calculus');
    });

    test('parses Google Maps URL and coordinate strings', () {
      final fromUrl = parseCoordinatesFromText(
        'https://www.google.com/maps/place/@28.545012,77.192634,17z',
      );
      expect(fromUrl, isNotNull);
      expect(fromUrl!.lat, closeTo(28.545012, 0.0001));
      expect(fromUrl.lng, closeTo(77.192634, 0.0001));

      final fromPlain = parseCoordinatesFromText('28.5450, 77.1926');
      expect(fromPlain, isNotNull);

      final from3d4d = parseCoordinatesFromText(
        'https://www.google.com/maps/place/Campus/data=!3m1!4b1!4m6!3m5!1s0x0!8m2!3d28.545012!4d77.192634',
      );
      expect(from3d4d, isNotNull);
      expect(from3d4d!.lat, closeTo(28.545012, 0.0001));
    });

    test('exclusion zone blocks matching campus zone', () {
      const campus = CampusZone(
        id: 'z1',
        name: 'Campus',
        lat: 28.5450,
        lng: 77.1926,
        radiusMeters: 200,
      );
      const canteen = CampusZone(
        id: 'z2',
        name: 'Canteen',
        lat: 28.5450,
        lng: 77.1926,
        radiusMeters: 40,
        isExclusion: true,
      );
      expect(findMatchingZone(28.5450, 77.1926, [campus, canteen]), isNull);
      expect(
        findMatchingZone(28.5460, 77.1926, [campus, canteen])?.zone.id,
        'z1',
      );
    });
  });
}
