import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';

import '../core/hash_chain.dart';
import '../core/slot_status_logic.dart';
import '../models/app_settings.dart';
import '../models/campus_zone.dart';
import '../models/proof_record.dart';
import '../models/subject.dart';
import '../models/timetable_slot.dart';

/// Local-only persistence backed by Hive CE (works on Android and Web).
class StorageService {
  StorageService._();

  static final StorageService instance = StorageService._();

  static const String _zonesBoxName = 'zones_box';
  static const String _subjectsBoxName = 'subjects_box';
  static const String _slotsBoxName = 'slots_box';
  static const String _proofsBoxName = 'proofs_box';
  static const String _metaBoxName = 'meta_box';

  static const String _settingsKey = 'app_settings';
  static const String _activeArrivalKey = 'active_arrival_iso';
  static const String _geminiApiKey = 'gemini_api_key';
  static const String _onboardingKey = 'has_seen_onboarding';
  static const String _dirtyProofsKey = 'dirty_proofs';
  static const String _successAnimPrefix = 'success_anim_seen_';

  bool _initialized = false;
  final Set<String> _sessionSeenAnimations = <String>{};

  Future<void> init() async {
    if (_initialized) return;
    if (!kIsWeb) {
      final dir = await getApplicationDocumentsDirectory();
      Hive.init(dir.path);
    }
    await Future.wait([
      Hive.openBox<String>(_zonesBoxName),
      Hive.openBox<String>(_subjectsBoxName),
      Hive.openBox<String>(_slotsBoxName),
      Hive.openBox<String>(_proofsBoxName),
      Hive.openBox<String>(_metaBoxName),
    ]);
    _initialized = true;
  }

  Box<String> get _zonesBox => Hive.box<String>(_zonesBoxName);
  Box<String> get _subjectsBox => Hive.box<String>(_subjectsBoxName);
  Box<String> get _slotsBox => Hive.box<String>(_slotsBoxName);
  Box<String> get _proofsBox => Hive.box<String>(_proofsBoxName);
  Box<String> get _metaBox => Hive.box<String>(_metaBoxName);

  // --- Campus Zones ---

  List<CampusZone> getZones() {
    if (!_initialized) return [];
    return _zonesBox.values
        .map((s) => CampusZone.fromJson(jsonDecode(s) as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveZone(CampusZone zone) async {
    await _zonesBox.put(zone.id, jsonEncode(zone.toJson()));
  }

  Future<void> deleteZone(String id) async {
    await _zonesBox.delete(id);
  }

  // --- Subjects ---

  List<Subject> getSubjects() {
    if (!_initialized) return [];
    final list = _subjectsBox.values
        .map((s) => Subject.fromJson(jsonDecode(s) as Map<String, dynamic>))
        .toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  Future<void> saveSubject(Subject subject) async {
    await _subjectsBox.put(subject.id, jsonEncode(subject.toJson()));
  }

  Future<void> deleteSubject(String id) async {
    await _subjectsBox.delete(id);
  }

  // --- Timetable Slots ---

  List<TimetableSlot> getSlots() {
    if (!_initialized) return [];
    final list = _slotsBox.values
        .map(
          (s) => TimetableSlot.fromJson(jsonDecode(s) as Map<String, dynamic>),
        )
        .toList();
    list.sort((a, b) {
      final dayCmp = a.dayOfWeek.compareTo(b.dayOfWeek);
      if (dayCmp != 0) return dayCmp;
      return a.startMinutes.compareTo(b.startMinutes);
    });
    return list;
  }

  Future<void> saveSlot(TimetableSlot slot) async {
    await _slotsBox.put(slot.id, jsonEncode(slot.toJson()));
  }

  Future<void> deleteSlot(String id) async {
    await _slotsBox.delete(id);
  }

  // --- Settings ---

  AppSettings getSettings() {
    if (!_initialized) return const AppSettings();
    final raw = _metaBox.get(_settingsKey);
    if (raw == null) return const AppSettings();
    return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _metaBox.put(_settingsKey, jsonEncode(settings.toJson()));
  }

  // --- Active Campus Arrival (for geofence ENTER/EXIT duration) ---

  DateTime? getActiveArrival() {
    final raw = _metaBox.get(_activeArrivalKey);
    if (raw == null) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  Future<void> setActiveArrival(DateTime? arrival) async {
    if (arrival == null) {
      await _metaBox.delete(_activeArrivalKey);
    } else {
      await _metaBox.put(_activeArrivalKey, arrival.toUtc().toIso8601String());
    }
  }

  String getGeminiApiKey() {
    if (!_initialized) return '';
    return _metaBox.get(_geminiApiKey) ?? '';
  }

  Future<void> setGeminiApiKey(String key) async {
    await _metaBox.put(_geminiApiKey, key.trim());
  }

  bool hasSeenOnboarding() {
    if (!_initialized) return false;
    return _metaBox.get(_onboardingKey) == 'true';
  }

  Future<void> setHasSeenOnboarding(bool seen) async {
    if (!_initialized) return;
    await _metaBox.put(_onboardingKey, seen ? 'true' : 'false');
  }

  bool hasSeenSuccessAnimation(String recordId) {
    if (_sessionSeenAnimations.contains(recordId)) return true;
    if (!_initialized) return false;
    return _metaBox.get('$_successAnimPrefix$recordId') == 'true';
  }

  Future<void> markSuccessAnimationSeen(String recordId) async {
    _sessionSeenAnimations.add(recordId);
    if (!_initialized) return;
    await _metaBox.put('$_successAnimPrefix$recordId', 'true');
  }

  // --- Proof Records & Hash Chain ---

  /// Reloads proofs from disk only when a background isolate marked them dirty.
  Future<void> reloadProofsFromDisk({bool force = false}) async {
    if (!_initialized) return;
    if (!force) {
      if (Hive.isBoxOpen(_metaBoxName)) {
        await Hive.box<String>(_metaBoxName).close();
      }
      await Hive.openBox<String>(_metaBoxName);
      if (_metaBox.get(_dirtyProofsKey) != 'true') return;
    }
    if (Hive.isBoxOpen(_proofsBoxName)) {
      await Hive.box<String>(_proofsBoxName).close();
    }
    await Hive.openBox<String>(_proofsBoxName);
    await _metaBox.delete(_dirtyProofsKey);
  }

  Future<void> markProofsDirty() async {
    if (!_initialized) return;
    await _metaBox.put(_dirtyProofsKey, 'true');
  }

  /// Returns all proof records ordered chronologically (oldest first) so the
  /// SHA-256 hash chain can be verified from GENESIS.
  List<ProofRecord> getProofs() {
    if (!_initialized) return [];
    final list = _proofsBox.values
        .map((s) => ProofRecord.fromJson(jsonDecode(s) as Map<String, dynamic>))
        .toList();
    list.sort((a, b) {
      final tCmp = a.timestamp.compareTo(b.timestamp);
      if (tCmp != 0) return tCmp;
      return a.id.compareTo(b.id);
    });
    return list;
  }

  ProofRecord? getProofForSlot(String dateKey, String slotId) {
    final id = buildRecordId(dateKey, slotId);
    final raw = _proofsBox.get(id);
    if (raw == null) return null;
    return ProofRecord.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveRawSyncedProof(ProofRecord record) async {
    if (!_initialized) return;
    await _proofsBox.put(record.id, jsonEncode(record.toJson()));
  }

  /// Appends or replaces a proof record while preserving the SHA-256 chain.
  ///
  /// If a record for the same `(dateKey, slotId)` already exists and is NOT
  /// the latest record, we append a new chained entry only if needed; in normal
  /// operation each slot has at most one record, and existing GPS proof is
  /// never overwritten by an absent-no-proof marker.
  Future<ProofRecord> saveChainedProof(ProofRecord draft) async {
    final existing = getProofForSlot(draft.dateKey, draft.slotId);
    final all = getProofs();

    String prevHash;
    if (existing != null && all.isNotEmpty && all.last.id == existing.id) {
      prevHash = existing.previousHash;
    } else if (existing != null) {
      // Updating an older record in place would break later links in the chain,
      // so we only update portalStatus or ignore duplicate writes.
      return existing;
    } else {
      prevHash = all.isEmpty ? genesisHash : all.last.proofCode;
    }

    final withPrev = draft.copyWith(previousHash: prevHash);
    final hash = computeProofHash(withPrev);
    final sealed = withPrev.copyWith(proofCode: hash);
    await _proofsBox.put(sealed.id, jsonEncode(sealed.toJson()));
    return sealed;
  }

  Future<void> updatePortalStatus(String recordId, PortalStatus status) async {
    final raw = _proofsBox.get(recordId);
    if (raw == null) return;
    final record = ProofRecord.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final updated = record.copyWith(portalStatus: status);
    await _proofsBox.put(recordId, jsonEncode(updated.toJson()));
  }

  Future<void> updateTailDeparture(
    String recordId,
    DateTime departure,
    int minutesOnCampus,
  ) async {
    final all = getProofs();
    if (all.isEmpty || all.last.id != recordId) return;
    final tail = all.last;
    final updated = tail.copyWith(
      departureTimestamp: departure,
      minutesOnCampus: minutesOnCampus,
    );
    final sealed = updated.copyWith(proofCode: computeProofHash(updated));
    await _proofsBox.put(sealed.id, jsonEncode(sealed.toJson()));
  }

  /// Removes a proof record (e.g. reverting an accidental manual entry) and
  /// re-seals subsequent records so the SHA-256 hash chain stays valid.
  Future<void> deleteProofAndReseal(String recordId) async {
    if (!_initialized) return;
    await _proofsBox.delete(recordId);
    await _resealChain();
  }

  /// Replaces an existing proof record (e.g. editing status in History) and
  /// re-seals subsequent records so the SHA-256 hash chain stays valid.
  Future<void> replaceProofAndReseal(ProofRecord updated) async {
    if (!_initialized) return;
    await _proofsBox.put(updated.id, jsonEncode(updated.toJson()));
    await _resealChain();
  }

  Future<void> _resealChain() async {
    final all = getProofs();
    var prev = genesisHash;
    for (final r in all) {
      final linked = r.copyWith(previousHash: prev);
      final sealed = linked.copyWith(proofCode: computeProofHash(linked));
      await _proofsBox.put(sealed.id, jsonEncode(sealed.toJson()));
      prev = sealed.proofCode;
    }
  }

  // --- Backup Export / Import ---

  String exportBackupJson() {
    final payload = {
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'settings': getSettings().toJson(),
      'zones': getZones().map((z) => z.toJson()).toList(),
      'subjects': getSubjects().map((s) => s.toJson()).toList(),
      'slots': getSlots().map((s) => s.toJson()).toList(),
      'proofs': getProofs().map((p) => p.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> importBackupJson(String jsonStr) async {
    final data = jsonDecode(jsonStr) as Map<String, dynamic>;
    await Future.wait([
      _zonesBox.clear(),
      _subjectsBox.clear(),
      _slotsBox.clear(),
      _proofsBox.clear(),
    ]);

    if (data['settings'] is Map<String, dynamic>) {
      await saveSettings(
        AppSettings.fromJson(data['settings'] as Map<String, dynamic>),
      );
    }
    for (final z in (data['zones'] as List<dynamic>? ?? [])) {
      await saveZone(CampusZone.fromJson(z as Map<String, dynamic>));
    }
    for (final s in (data['subjects'] as List<dynamic>? ?? [])) {
      await saveSubject(Subject.fromJson(s as Map<String, dynamic>));
    }
    for (final s in (data['slots'] as List<dynamic>? ?? [])) {
      await saveSlot(TimetableSlot.fromJson(s as Map<String, dynamic>));
    }
    for (final p in (data['proofs'] as List<dynamic>? ?? [])) {
      final record = ProofRecord.fromJson(p as Map<String, dynamic>);
      await _proofsBox.put(record.id, jsonEncode(record.toJson()));
    }
  }

  /// Wipes all saved zones, subjects, timetable slots, proofs, and settings.
  Future<void> clearAllData() async {
    if (!_initialized) return;
    await Future.wait([
      _zonesBox.clear(),
      _subjectsBox.clear(),
      _slotsBox.clear(),
      _proofsBox.clear(),
      _metaBox.clear(),
    ]);
  }
}
