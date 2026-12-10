import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_settings.dart';
import '../models/campus_zone.dart';
import '../models/proof_record.dart';
import '../models/subject.dart';
import '../models/timetable_slot.dart';
import '../services/storage_service.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService.instance;
});

class ZonesNotifier extends Notifier<List<CampusZone>> {
  @override
  List<CampusZone> build() => ref.watch(storageServiceProvider).getZones();

  Future<void> addOrUpdate(CampusZone zone) async {
    await ref.read(storageServiceProvider).saveZone(zone);
    state = ref.read(storageServiceProvider).getZones();
  }

  Future<void> remove(String id) async {
    await ref.read(storageServiceProvider).deleteZone(id);
    state = ref.read(storageServiceProvider).getZones();
  }

  void refresh() {
    state = ref.read(storageServiceProvider).getZones();
  }
}

final zonesProvider =
    NotifierProvider<ZonesNotifier, List<CampusZone>>(ZonesNotifier.new);

class SubjectsNotifier extends Notifier<List<Subject>> {
  @override
  List<Subject> build() => ref.watch(storageServiceProvider).getSubjects();

  Future<void> addOrUpdate(Subject subject) async {
    await ref.read(storageServiceProvider).saveSubject(subject);
    state = ref.read(storageServiceProvider).getSubjects();
  }

  Future<void> remove(String id) async {
    await ref.read(storageServiceProvider).deleteSubject(id);
    state = ref.read(storageServiceProvider).getSubjects();
  }

  void refresh() {
    state = ref.read(storageServiceProvider).getSubjects();
  }
}

final subjectsProvider =
    NotifierProvider<SubjectsNotifier, List<Subject>>(SubjectsNotifier.new);

class SlotsNotifier extends Notifier<List<TimetableSlot>> {
  @override
  List<TimetableSlot> build() => ref.watch(storageServiceProvider).getSlots();

  Future<void> addOrUpdate(TimetableSlot slot) async {
    await ref.read(storageServiceProvider).saveSlot(slot);
    state = ref.read(storageServiceProvider).getSlots();
  }

  Future<void> remove(String id) async {
    await ref.read(storageServiceProvider).deleteSlot(id);
    state = ref.read(storageServiceProvider).getSlots();
  }

  void refresh() {
    state = ref.read(storageServiceProvider).getSlots();
  }
}

final slotsProvider =
    NotifierProvider<SlotsNotifier, List<TimetableSlot>>(SlotsNotifier.new);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(storageServiceProvider).getSettings();

  Future<void> update(AppSettings settings) async {
    await ref.read(storageServiceProvider).saveSettings(settings);
    state = settings;
  }

  void refresh() {
    state = ref.read(storageServiceProvider).getSettings();
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

class ProofsNotifier extends Notifier<List<ProofRecord>> {
  @override
  List<ProofRecord> build() => ref.watch(storageServiceProvider).getProofs();

  Future<ProofRecord> saveProof(ProofRecord draft) async {
    final sealed = await ref.read(storageServiceProvider).saveChainedProof(draft);
    state = ref.read(storageServiceProvider).getProofs();
    return sealed;
  }

  Future<void> setPortalStatus(String recordId, PortalStatus status) async {
    await ref.read(storageServiceProvider).updatePortalStatus(recordId, status);
    state = ref.read(storageServiceProvider).getProofs();
  }

  Future<void> deleteProof(String recordId) async {
    await ref.read(storageServiceProvider).deleteProofAndReseal(recordId);
    state = ref.read(storageServiceProvider).getProofs();
  }

  Future<void> replaceProof(ProofRecord updated) async {
    await ref.read(storageServiceProvider).replaceProofAndReseal(updated);
    state = ref.read(storageServiceProvider).getProofs();
  }

  void refresh() {
    state = ref.read(storageServiceProvider).getProofs();
  }

  Future<void> reloadFromDisk() async {
    await ref.read(storageServiceProvider).reloadProofsFromDisk();
    state = ref.read(storageServiceProvider).getProofs();
  }
}

final proofsProvider =
    NotifierProvider<ProofsNotifier, List<ProofRecord>>(ProofsNotifier.new);
