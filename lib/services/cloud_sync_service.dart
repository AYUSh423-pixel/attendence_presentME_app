import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../models/campus_zone.dart';
import '../models/proof_record.dart';
import '../models/subject.dart';
import '../models/timetable_slot.dart';
import 'storage_service.dart';

/// Handles Supabase Auth, consent profile, and bidirectional cloud sync.
class CloudSyncService {
  CloudSyncService._();

  static final CloudSyncService instance = CloudSyncService._();

  bool _initialized = false;

  bool get isEnabled => _initialized && AppConfig.isSupabaseConfigured;

  SupabaseClient get _client => Supabase.instance.client;

  User? get currentUser => isEnabled ? _client.auth.currentUser : null;

  Future<void> init() async {
    if (!AppConfig.isSupabaseConfigured || _initialized) return;
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
    _initialized = true;
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _client.auth.signInWithPassword(email: email, password: password);
    await pullAllToLocal();
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String university,
    required bool mlTrainingConsent,
  }) async {
    final res = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'university': university,
        'ml_training_consent': mlTrainingConsent,
      },
    );
    // Returns true if immediately signed in (session active); false if email
    // confirmation is required before signing in.
    return res.session != null;
  }

  Future<void> signOut() async {
    if (!isEnabled) return;
    await _client.auth.signOut();
  }

  Future<void> resetPassword(String email) async {
    if (!isEnabled) return;
    await _client.auth.resetPasswordForEmail(email);
  }

  Future<void> verifyRecoveryOtpAndUpdatePassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    if (!isEnabled) return;
    await _client.auth.verifyOTP(
      email: email,
      token: token,
      type: OtpType.recovery,
    );
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  /// Stores uploaded timetable screenshots in private Supabase Storage.
  Future<void> uploadTimetableImage(Uint8List bytes, String mimeType) async {
    final user = currentUser;
    if (!isEnabled || user == null) return;
    final ext = mimeType.contains('png') ? 'png' : 'jpg';
    final path =
        '${user.id}/timetable_${DateTime.now().millisecondsSinceEpoch}.$ext';
    try {
      await _client.storage.from('timetables').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: mimeType, upsert: true),
          );
    } catch (_) {
      // Bucket may not be created yet; do not block AI timetable extraction.
    }
  }

  Future<void> deleteAccountAndData() async {
    if (!isEnabled || currentUser == null) return;
    await _client.rpc('delete_my_account');
    await StorageService.instance.clearAllData();
    await _client.auth.signOut();
  }

  Future<void> pushAllFromLocal() async {
    final user = currentUser;
    if (!isEnabled || user == null) return;
    final storage = StorageService.instance;
    final uid = user.id;

    final zones = storage.getZones();
    if (zones.isNotEmpty) {
      await _client.from('campus_zones').upsert(
        zones
            .map(
              (z) => {
                'user_id': uid,
                'id': z.id,
                'name': z.name,
                'lat': z.lat,
                'lng': z.lng,
                'radius_meters': z.radiusMeters,
                'is_exclusion': z.isExclusion,
              },
            )
            .toList(),
      );
    }

    final subjects = storage.getSubjects();
    if (subjects.isNotEmpty) {
      await _client.from('subjects').upsert(
        subjects
            .map(
              (s) => {
                'user_id': uid,
                'id': s.id,
                'name': s.name,
                'code': s.code,
              },
            )
            .toList(),
      );
    }

    final slots = storage.getSlots();
    if (slots.isNotEmpty) {
      await _client.from('timetable_slots').upsert(
        slots
            .map(
              (s) => {
                'user_id': uid,
                'id': s.id,
                'day_of_week': s.dayOfWeek,
                'start_minutes': s.startMinutes,
                'end_minutes': s.endMinutes,
                'subject_id': s.subjectId,
                'teacher_name': s.teacherName,
                'block': s.block,
                'room_number': s.roomNumber,
              },
            )
            .toList(),
      );
    }

    final proofs = storage.getProofs();
    if (proofs.isNotEmpty) {
      await _client.from('proof_records').upsert(
        proofs
            .map(
              (p) => {
                'user_id': uid,
                'id': p.id,
                'date_key': p.dateKey,
                'slot_id': p.slotId,
                'subject_id': p.subjectId,
                'subject_name': p.subjectName,
                'slot_start_minutes': p.slotStartMinutes,
                'slot_end_minutes': p.slotEndMinutes,
                'timestamp_utc': p.timestamp.toUtc().toIso8601String(),
                'arrival_utc': p.arrivalTimestamp?.toUtc().toIso8601String(),
                'departure_utc': p.departureTimestamp?.toUtc().toIso8601String(),
                'lat': p.lat,
                'lng': p.lng,
                'accuracy_meters': p.accuracyMeters,
                'distance_from_zone_meters': p.distanceFromZoneMeters,
                'zone_name': p.zoneName,
                'source': p.source.name,
                'is_mocked': p.isMocked,
                'minutes_on_campus': p.minutesOnCampus,
                'status': p.status.name,
                'portal_status': p.portalStatus.name,
                'previous_hash': p.previousHash,
                'proof_code': p.proofCode,
              },
            )
            .toList(),
      );
    }
  }

  Future<void> pullAllToLocal() async {
    final user = currentUser;
    if (!isEnabled || user == null) return;
    final storage = StorageService.instance;
    final uid = user.id;

    final zonesData = await _client
        .from('campus_zones')
        .select()
        .eq('user_id', uid);
    for (final z in zonesData) {
      await storage.saveZone(
        CampusZone(
          id: z['id'] as String,
          name: z['name'] as String,
          lat: (z['lat'] as num).toDouble(),
          lng: (z['lng'] as num).toDouble(),
          radiusMeters: (z['radius_meters'] as num).toDouble(),
          isExclusion: (z['is_exclusion'] as bool?) ?? false,
        ),
      );
    }

    final subjectsData = await _client
        .from('subjects')
        .select()
        .eq('user_id', uid);
    for (final s in subjectsData) {
      await storage.saveSubject(
        Subject(
          id: s['id'] as String,
          name: s['name'] as String,
          code: (s['code'] as String?) ?? '',
        ),
      );
    }

    final slotsData = await _client
        .from('timetable_slots')
        .select()
        .eq('user_id', uid);
    for (final s in slotsData) {
      await storage.saveSlot(
        TimetableSlot(
          id: s['id'] as String,
          dayOfWeek: (s['day_of_week'] as num).toInt(),
          startMinutes: (s['start_minutes'] as num).toInt(),
          endMinutes: (s['end_minutes'] as num).toInt(),
          subjectId: s['subject_id'] as String,
          teacherName: (s['teacher_name'] as String?) ?? '',
          block: (s['block'] as String?) ?? '',
          roomNumber: (s['room_number'] as String?) ?? '',
        ),
      );
    }

    final proofsData = await _client
        .from('proof_records')
        .select()
        .eq('user_id', uid);
    for (final p in proofsData) {
      await storage.saveRawSyncedProof(
        ProofRecord(
          id: p['id'] as String,
          dateKey: p['date_key'] as String,
          slotId: p['slot_id'] as String,
          subjectId: p['subject_id'] as String,
          subjectName: p['subject_name'] as String,
          slotStartMinutes: (p['slot_start_minutes'] as num).toInt(),
          slotEndMinutes: (p['slot_end_minutes'] as num).toInt(),
          timestamp: DateTime.parse(p['timestamp_utc'] as String).toLocal(),
          arrivalTimestamp: p['arrival_utc'] != null
              ? DateTime.parse(p['arrival_utc'] as String).toLocal()
              : null,
          departureTimestamp: p['departure_utc'] != null
              ? DateTime.parse(p['departure_utc'] as String).toLocal()
              : null,
          lat: (p['lat'] as num?)?.toDouble(),
          lng: (p['lng'] as num?)?.toDouble(),
          accuracyMeters: (p['accuracy_meters'] as num?)?.toDouble(),
          distanceFromZoneMeters:
              (p['distance_from_zone_meters'] as num?)?.toDouble(),
          zoneName: p['zone_name'] as String?,
          source: ProofSource.values.byName(p['source'] as String),
          isMocked: (p['is_mocked'] as bool?) ?? false,
          minutesOnCampus: (p['minutes_on_campus'] as num).toInt(),
          status: SlotStatus.values.byName(p['status'] as String),
          portalStatus: PortalStatus.values.byName(
            (p['portal_status'] as String?) ?? 'unmarked',
          ),
          previousHash: p['previous_hash'] as String,
          proofCode: p['proof_code'] as String,
        ),
      );
    }
  }
}
