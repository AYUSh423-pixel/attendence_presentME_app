import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:native_geofence/native_geofence.dart';
import 'package:workmanager/workmanager.dart';

import '../core/geo_utils.dart';
import '../core/hash_chain.dart';
import '../core/slot_status_logic.dart';
import '../models/campus_zone.dart';
import '../models/proof_record.dart';
import '../models/timetable_slot.dart';
import 'notification_service.dart';
import 'storage_service.dart';

const String taskSlotCheck = 'presentme_slot_check';
const String taskSlotEndCheck = 'presentme_slot_end_check';
const String taskDailyReschedule = 'presentme_daily_reschedule';

@pragma('vm:entry-point')
Future<void> geofenceCallback(GeofenceCallbackParams params) async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageService.instance.init();
  final storage = StorageService.instance;
  final now = DateTime.now();

  if (params.event == GeofenceEvent.enter) {
    await storage.setActiveArrival(now);
    final settings = storage.getSettings();
    final slots = storage.getSlots();
    final subjects = {for (final s in storage.getSubjects()) s.id: s.name};
    final zones = storage.getZones();
    if (zones.isEmpty) return;

    final matchingSlots = slots.where(
      (s) => isWithinSlotWindow(
        s,
        now,
        earlyMinutes: settings.geofenceEarlyMinutes,
      ),
    );
    if (matchingSlots.isEmpty) return;

    final fix = await _bestAvailableLocation(
      zones: zones,
      fallbackLocation: params.location,
    );
    if (fix == null || fix.isMocked) return;

    final zoneMatch = findMatchingZone(fix.lat, fix.lng, zones);
    if (zoneMatch == null) return;

    final dateKey = formatDateKey(now);
    for (final slot in matchingSlots) {
      final existing = storage.getProofForSlot(dateKey, slot.id);
      if (existing != null && existing.status == SlotStatus.present) continue;
      final subjectName = subjects[slot.subjectId] ?? 'Class';
      final duration = (slot.endMinutes - slot.startMinutes).clamp(1, 600);
      await storage.saveChainedProof(
        ProofRecord(
          id: buildRecordId(dateKey, slot.id),
          dateKey: dateKey,
          slotId: slot.id,
          subjectId: slot.subjectId,
          subjectName: subjectName,
          slotStartMinutes: slot.startMinutes,
          slotEndMinutes: slot.endMinutes,
          timestamp: now,
          arrivalTimestamp: now,
          lat: fix.lat,
          lng: fix.lng,
          accuracyMeters: fix.accuracy,
          distanceFromZoneMeters: zoneMatch.distanceMeters,
          zoneName: zoneMatch.zone.name,
          source: ProofSource.geofence,
          isMocked: false,
          minutesOnCampus: duration,
          status: SlotStatus.present,
          previousHash: genesisHash,
          proofCode: '',
        ),
      );
      await storage.markProofsDirty();
    }
  } else if (params.event == GeofenceEvent.exit) {
    final arrival = storage.getActiveArrival();
    await storage.setActiveArrival(null);
    if (arrival == null) return;

    final minutesOnCampus = now.difference(arrival).inMinutes.clamp(1, 600);
    final proofs = storage.getProofs();
    if (proofs.isEmpty) return;
    final tail = proofs.last;
    if (tail.dateKey == formatDateKey(now) && tail.hasGpsProof) {
      await storage.updateTailDeparture(tail.id, now, minutesOnCampus);
    }
  }
}

@pragma('vm:entry-point')
void workmanagerCallbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    await StorageService.instance.init();
    final storage = StorageService.instance;
    final now = DateTime.now();

    if (taskName == taskDailyReschedule) {
      await BackgroundService.instance.scheduleTodaySlots();
      return true;
    }

    final slotId = inputData?['slotId'] as String?;
    final dateKey = inputData?['dateKey'] as String?;
    if (slotId == null || dateKey == null) return true;

    final existing = storage.getProofForSlot(dateKey, slotId);

    if (taskName == taskSlotCheck) {
      if (existing != null &&
          (existing.status == SlotStatus.present ||
              existing.status == SlotStatus.cancelled)) {
        return true;
      }
      await _tryRecordScheduledPresent(
        storage: storage,
        slotId: slotId,
        dateKey: dateKey,
        now: now,
      );
      return true;
    }

    if (taskName == taskSlotEndCheck) {
      if (existing != null) return true;

      // Final GPS check before marking absent in case earlier checks were
      // delayed by Doze or battery optimization.
      final recorded = await _tryRecordScheduledPresent(
        storage: storage,
        slotId: slotId,
        dateKey: dateKey,
        now: now,
      );
      if (recorded) return true;

      final slot = storage.getSlots().where((s) => s.id == slotId).firstOrNull;
      if (slot == null) return true;
      final subjectName =
          storage
              .getSubjects()
              .where((s) => s.id == slot.subjectId)
              .firstOrNull
              ?.name ??
          'Class';

      await storage.saveChainedProof(
        ProofRecord(
          id: buildRecordId(dateKey, slot.id),
          dateKey: dateKey,
          slotId: slot.id,
          subjectId: slot.subjectId,
          subjectName: subjectName,
          slotStartMinutes: slot.startMinutes,
          slotEndMinutes: slot.endMinutes,
          timestamp: now,
          source: ProofSource.scheduledCheck,
          isMocked: false,
          minutesOnCampus: 0,
          status: SlotStatus.absentNoProof,
          previousHash: genesisHash,
          proofCode: '',
        ),
      );
      await storage.markProofsDirty();
      await NotificationService.instance.showMissingProofAlert(subjectName);
      return true;
    }

    return true;
  });
}

Future<bool> _tryRecordScheduledPresent({
  required StorageService storage,
  required String slotId,
  required String dateKey,
  required DateTime now,
}) async {
  final zones = storage.getZones();
  if (zones.isEmpty) return false;

  final fix = await _bestAvailableLocation(zones: zones);
  if (fix == null || fix.isMocked) return false;

  final zoneMatch = findMatchingZone(fix.lat, fix.lng, zones);
  if (zoneMatch == null) return false;

  final slot = storage.getSlots().where((s) => s.id == slotId).firstOrNull;
  if (slot == null) return false;
  final subjectName =
      storage
          .getSubjects()
          .where((s) => s.id == slot.subjectId)
          .firstOrNull
          ?.name ??
      'Class';
  final duration = (slot.endMinutes - slot.startMinutes).clamp(1, 600);

  await storage.saveChainedProof(
    ProofRecord(
      id: buildRecordId(dateKey, slot.id),
      dateKey: dateKey,
      slotId: slot.id,
      subjectId: slot.subjectId,
      subjectName: subjectName,
      slotStartMinutes: slot.startMinutes,
      slotEndMinutes: slot.endMinutes,
      timestamp: now,
      arrivalTimestamp: storage.getActiveArrival() ?? now,
      lat: fix.lat,
      lng: fix.lng,
      accuracyMeters: fix.accuracy,
      distanceFromZoneMeters: zoneMatch.distanceMeters,
      zoneName: zoneMatch.zone.name,
      source: ProofSource.scheduledCheck,
      isMocked: false,
      minutesOnCampus: duration,
      status: SlotStatus.present,
      previousHash: genesisHash,
      proofCode: '',
    ),
  );
  await storage.markProofsDirty();
  return true;
}

Future<({double lat, double lng, double accuracy, bool isMocked})?>
_bestAvailableLocation({
  required List<CampusZone> zones,
  Location? fallbackLocation,
}) async {
  try {
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 25),
      ),
    );
    return (
      lat: pos.latitude,
      lng: pos.longitude,
      accuracy: pos.accuracy,
      isMocked: pos.isMocked,
    );
  } catch (_) {
    try {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) {
        final age = DateTime.now().difference(last.timestamp);
        if (age.inMinutes <= 45) {
          return (
            lat: last.latitude,
            lng: last.longitude,
            accuracy: last.accuracy,
            isMocked: last.isMocked,
          );
        }
      }
    } catch (_) {}
  }
  if (fallbackLocation != null) {
    return (
      lat: fallbackLocation.latitude,
      lng: fallbackLocation.longitude,
      accuracy: 50.0,
      isMocked: false,
    );
  }
  return null;
}

class BackgroundService {
  BackgroundService._();

  static final BackgroundService instance = BackgroundService._();
  bool _initialized = false;

  Future<void> init() async {
    if (kIsWeb || _initialized) return;
    await NotificationService.instance.init();
    await NativeGeofenceManager.instance.initialize();
    await Workmanager().initialize(workmanagerCallbackDispatcher);
    await Workmanager().registerPeriodicTask(
      'presentme_daily_reschedule_id',
      taskDailyReschedule,
      frequency: const Duration(hours: 12),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
    _initialized = true;
  }

  Future<void> syncGeofencesAndSchedule() async {
    if (kIsWeb) return;
    await init();
    await _syncGeofences();
    await scheduleTodaySlots();
  }

  Future<void> _syncGeofences() async {
    try {
      await NativeGeofenceManager.instance.removeAllGeofences();
    } catch (_) {}

    final zones = StorageService.instance.getZones().where((z) => !z.isExclusion);
    for (final zone in zones) {
      try {
        await NativeGeofenceManager.instance.createGeofence(
          Geofence(
            id: zone.id,
            location: Location(latitude: zone.lat, longitude: zone.lng),
            radiusMeters: zone.radiusMeters,
            triggers: {GeofenceEvent.enter, GeofenceEvent.exit},
            iosSettings: const IosGeofenceSettings(initialTrigger: true),
            androidSettings: const AndroidGeofenceSettings(
              initialTriggers: {GeofenceEvent.enter},
              notificationResponsiveness: Duration(minutes: 1),
            ),
          ),
          geofenceCallback,
        );
      } catch (_) {}
    }
  }

  Future<void> scheduleTodaySlots() async {
    if (kIsWeb) return;
    final storage = StorageService.instance;
    final settings = storage.getSettings();
    final now = DateTime.now();
    final dateKey = formatDateKey(now);
    final todaySlots =
        storage.getSlots().where((s) => s.dayOfWeek == now.weekday).toList();

    for (final slot in todaySlots) {
      final startTime = DateTime(
        now.year,
        now.month,
        now.day,
        slot.startMinutes ~/ 60,
        slot.startMinutes % 60,
      );
      final midMinutes = (slot.startMinutes + slot.endMinutes) ~/ 2;
      final midTime = DateTime(
        now.year,
        now.month,
        now.day,
        midMinutes ~/ 60,
        midMinutes % 60,
      );
      final endTime = DateTime(
        now.year,
        now.month,
        now.day,
        slot.endMinutes ~/ 60,
        slot.endMinutes % 60,
      );

      final firstCheck =
          startTime.add(Duration(minutes: settings.checkDelayMinutes));
      final endCheck =
          endTime.add(Duration(minutes: settings.absentGraceMinutes));

      await _scheduleIfFuture(
        uniqueName: 'check1_${dateKey}_${slot.id}',
        taskName: taskSlotCheck,
        targetTime: firstCheck,
        now: now,
        slot: slot,
        dateKey: dateKey,
      );
      await _scheduleIfFuture(
        uniqueName: 'checkMid_${dateKey}_${slot.id}',
        taskName: taskSlotCheck,
        targetTime: midTime,
        now: now,
        slot: slot,
        dateKey: dateKey,
      );
      await _scheduleIfFuture(
        uniqueName: 'end_${dateKey}_${slot.id}',
        taskName: taskSlotEndCheck,
        targetTime: endCheck,
        now: now,
        slot: slot,
        dateKey: dateKey,
      );
    }
  }

  Future<void> _scheduleIfFuture({
    required String uniqueName,
    required String taskName,
    required DateTime targetTime,
    required DateTime now,
    required TimetableSlot slot,
    required String dateKey,
  }) async {
    final delay = targetTime.difference(now);
    if (delay.isNegative) return;
    await Workmanager().registerOneOffTask(
      uniqueName,
      taskName,
      initialDelay: delay,
      existingWorkPolicy: ExistingWorkPolicy.replace,
      outOfQuotaPolicy: OutOfQuotaPolicy.runAsNonExpeditedWorkRequest,
      foregroundServiceConfig: ForegroundServiceConfig(
        notificationTitle: 'PresentMe',
        notificationText: 'Checking campus attendance...',
        notificationChannelId: 'presentme_alerts',
        notificationChannelName: 'Attendance Alerts',
        foregroundServiceType: ForegroundServiceType.shortService,
      ),
      inputData: {
        'slotId': slot.id,
        'dateKey': dateKey,
      },
    );
  }
}
