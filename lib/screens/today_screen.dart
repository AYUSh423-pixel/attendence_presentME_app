import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../core/attendance_math.dart';
import '../core/geo_utils.dart';
import '../core/hash_chain.dart';
import '../core/slot_status_logic.dart';
import '../models/proof_record.dart';
import '../models/timetable_slot.dart';
import '../providers/app_providers.dart';
import '../services/storage_service.dart';
import '../widgets/liquid_progress_card.dart';
import '../widgets/timetable_subject_card.dart';
import 'import_timetable_screen.dart';
import 'proof_screen.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key, this.onNavigateToHistory});

  final VoidCallback? onNavigateToHistory;

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  bool _checkingIn = false;
  Timer? _clockTimer;
  final Set<String> _activeAnimationIds = <String>{};
  int? _selectedWeekday;

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkInNow(
    TimetableSlot slot,
    String subjectName,
    DateTime targetDate,
  ) async {
    final zones = ref.read(zonesProvider);
    if (zones.isEmpty) {
      _showMsg('Add a campus zone in Setup first.');
      return;
    }

    setState(() => _checkingIn = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showMsg('Turn on GPS / Location Services on your device first.', isError: true);
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        _showMsg('Location permission denied.');
        return;
      }

      final pos = await Geolocator.getCurrentPosition();
      if (pos.isMocked) {
        _showMsg(
          'Warning: Mocked GPS detected! Mocked readings are never accepted as proof.',
          isError: true,
        );
        return;
      }

      final exclusion = findExclusionZone(pos.latitude, pos.longitude, zones);
      if (exclusion != null) {
        _showMsg(
          'Inside exclusion zone (${exclusion.zone.name}) — attendance not recorded.',
          isError: true,
        );
        return;
      }

      final match = findMatchingZone(pos.latitude, pos.longitude, zones);
      if (match == null) {
        _showMsg('Outside all campus zones. Move closer to campus to check in.');
        return;
      }

      final now = DateTime.now();
      final dateKey = formatDateKey(targetDate);
      final duration = (slot.endMinutes - slot.startMinutes).clamp(1, 600);
      final record = ProofRecord(
        id: buildRecordId(dateKey, slot.id),
        dateKey: dateKey,
        slotId: slot.id,
        subjectId: slot.subjectId,
        subjectName: subjectName,
        slotStartMinutes: slot.startMinutes,
        slotEndMinutes: slot.endMinutes,
        timestamp: now,
        arrivalTimestamp: now,
        lat: pos.latitude,
        lng: pos.longitude,
        accuracyMeters: pos.accuracy,
        distanceFromZoneMeters: match.distanceMeters,
        zoneName: match.zone.name,
        source: ProofSource.scheduledCheck,
        isMocked: false,
        minutesOnCampus: duration,
        status: SlotStatus.present,
        previousHash: genesisHash,
        proofCode: '',
      );

      await ref.read(proofsProvider.notifier).saveProof(record);
      _showMsg('GPS proof saved for $subjectName (${match.zone.name}).');
    } catch (e) {
      _showMsg('Location check failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _checkingIn = false);
    }
  }

  Future<void> _handleManualAction(
    TimetableSlot slot,
    String subjectName,
    DateTime targetDate,
    TimetableManualAction action,
  ) async {
    final dateKey = formatDateKey(targetDate);
    final recordId = buildRecordId(dateKey, slot.id);

    if (action == TimetableManualAction.revert) {
      await ref.read(proofsProvider.notifier).deleteProof(recordId);
      _showMsg('Reverted $subjectName to automatic detection.');
      return;
    }

    final status = switch (action) {
      TimetableManualAction.present => SlotStatus.present,
      TimetableManualAction.absent => SlotStatus.absentNoProof,
      TimetableManualAction.cancelled => SlotStatus.cancelled,
      TimetableManualAction.revert => SlotStatus.upcoming,
    };

    final now = DateTime.now();
    final record = ProofRecord(
      id: recordId,
      dateKey: dateKey,
      slotId: slot.id,
      subjectId: slot.subjectId,
      subjectName: subjectName,
      slotStartMinutes: slot.startMinutes,
      slotEndMinutes: slot.endMinutes,
      timestamp: now,
      source: ProofSource.manual,
      isMocked: false,
      minutesOnCampus: 0,
      status: status,
      previousHash: genesisHash,
      proofCode: '',
    );

    final existing =
        ref.read(storageServiceProvider).getProofForSlot(dateKey, slot.id);
    if (existing != null) {
      await ref.read(proofsProvider.notifier).replaceProof(record);
    } else {
      await ref.read(proofsProvider.notifier).saveProof(record);
    }

    final label = switch (action) {
      TimetableManualAction.present => 'Present (MANUAL, no GPS proof)',
      TimetableManualAction.absent => 'Absent (MANUAL)',
      TimetableManualAction.cancelled => 'Cancelled (MANUAL)',
      TimetableManualAction.revert => '',
    };
    _showMsg('Marked $subjectName as $label.');
  }

  void _showMsg(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  ({DateTime date, List<TimetableSlot> slots, bool isFuture}) _resolveDisplayDay(
    DateTime now,
    List<TimetableSlot> allSlots,
    Map<String, ProofRecord> proofMap,
  ) {
    final nowMins = minutesSinceMidnight(now);
    final todayKey = formatDateKey(now);
    final remainingToday = allSlots.where((s) {
      if (s.dayOfWeek != now.weekday) return false;
      if (s.endMinutes >= nowMins) return true;
      final rec = proofMap[buildRecordId(todayKey, s.id)];
      if (rec != null && rec.status == SlotStatus.present) {
        return _activeAnimationIds.contains(rec.id) ||
            !StorageService.instance.hasSeenSuccessAnimation(rec.id);
      }
      return false;
    }).toList();

    if (remainingToday.isNotEmpty) {
      return (date: now, slots: remainingToday, isFuture: false);
    }

    // All classes for today have finished (or none today) -> show next day's upcoming classes.
    for (var offset = 1; offset <= 7; offset++) {
      final nextDate = DateTime(now.year, now.month, now.day).add(
        Duration(days: offset),
      );
      final nextSlots = allSlots
          .where((s) => s.dayOfWeek == nextDate.weekday)
          .toList();
      if (nextSlots.isNotEmpty) {
        return (date: nextDate, slots: nextSlots, isFuture: true);
      }
    }

    return (date: now, slots: const <TimetableSlot>[], isFuture: false);
  }

  ({DateTime date, List<TimetableSlot> slots, bool isFuture})
      _resolveSelectedWeekday(
    DateTime now,
    List<TimetableSlot> allSlots,
    int weekday,
  ) {
    final diff = (weekday - now.weekday + 7) % 7;
    final targetDate = DateTime(now.year, now.month, now.day).add(
      Duration(days: diff),
    );
    final daySlots = allSlots.where((s) => s.dayOfWeek == weekday).toList();
    return (date: targetDate, slots: daySlots, isFuture: diff > 0);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final subjects = ref.watch(subjectsProvider);
    final slots = ref.watch(slotsProvider);
    final proofs = ref.watch(proofsProvider);
    final settings = ref.watch(settingsProvider);

    final subjectById = {for (final s in subjects) s.id: s};
    final proofMap = {for (final p in proofs) p.id: p};

    final autoDisplay = _resolveDisplayDay(now, slots, proofMap);
    final display = _selectedWeekday == null
        ? autoDisplay
        : _resolveSelectedWeekday(now, slots, _selectedWeekday!);
    final displayKey = formatDateKey(display.date);

    final nonCancelled =
        proofs.where((p) => p.status != SlotStatus.cancelled).toList();
    final attended =
        nonCancelled.where((p) => p.status == SlotStatus.present).length;
    final overall = summarizeAttendance(
      attended: attended,
      total: nonCancelled.length,
      targetPercent: settings.targetPercentage,
    );

    final overallTheme = nonCancelled.isEmpty || overall.percentage >= 80
        ? LiquidProgressTheme.green
        : (overall.percentage >= 75
              ? LiquidProgressTheme.orange
              : LiquidProgressTheme.red);

    TimetableSlot? liveSlot;
    for (final s in display.slots) {
      final r = proofMap[buildRecordId(displayKey, s.id)];
      if (computeSlotStatus(
            slot: s,
            date: display.date,
            now: now,
            record: r,
          ) ==
          SlotStatus.inProgress) {
        liveSlot = s;
        break;
      }
    }

    final activeWeekday = display.date.weekday;
    final nowMins = minutesSinceMidnight(now);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (kIsWeb)
          Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: const ListTile(
              leading: Icon(Icons.web),
              title: Text('Web Dashboard Mode'),
              subtitle: Text(
                'Background geofencing & scheduled checks are disabled on Web. '
                'You can view history, stats, proofs, manual entries, and import backups.',
              ),
            ),
          ),
        LiquidProgressCard(
          title: 'Overall Attendance',
          subtitle: nonCancelled.isEmpty
              ? 'No recorded classes yet'
              : '$attended / ${nonCancelled.length} classes',
          progress: nonCancelled.isEmpty ? 0 : overall.percentage,
          theme: overallTheme,
          targetPercent: 75,
          phaseSeed: 0.4,
          speedMultiplier: 1.0,
        ),
        if (liveSlot != null) ...[
          const SizedBox(height: 10),
          Builder(
            builder: (context) {
              final s = liveSlot!;
              final duration = (s.endMinutes - s.startMinutes).clamp(1, 1440);
              final elapsed = (nowMins - s.startMinutes).clamp(0, duration);
              final remaining = (s.endMinutes - nowMins).clamp(0, 1440);
              final subjName =
                  subjectById[s.subjectId]?.name ?? 'Live Lecture';
              return LiquidProgressCard(
                title: subjName,
                subtitle: '$remaining MIN LEFT',
                progress: (elapsed / duration) * 100.0,
                theme: LiquidProgressTheme.blue,
                phaseSeed: 2.7,
                speedMultiplier: 1.15,
              );
            },
          ),
        ],
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var day = 1; day <= 6; day++) ...[
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(TimetableSlot.dayName(day)),
                    selected: activeWeekday == day &&
                        (_selectedWeekday != null ||
                            display.date.weekday == day),
                    onSelected: (_) => setState(() {
                      _selectedWeekday =
                          (_selectedWeekday == day) ? null : day;
                    }),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          display.isFuture
              ? 'Next Up (${TimetableSlot.dayName(display.date.weekday)}, $displayKey)'
              : 'Today (${TimetableSlot.dayName(display.date.weekday)}, $displayKey)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (display.slots.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    slots.isEmpty
                        ? 'No timetable added yet.'
                        : 'No classes scheduled for ${TimetableSlot.dayName(display.date.weekday)}.',
                  ),
                  if (slots.isEmpty) ...[
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ImportTimetableScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Scan Timetable Photo'),
                    ),
                  ],
                ],
              ),
            ),
          )
        else
          ScatteredTimetableDeck(
            checkingIn: _checkingIn,
            entries: List.generate(display.slots.length, (i) {
              final slot = display.slots[i];
              final subj = subjectById[slot.subjectId];
              final subjName = subj?.name ?? 'Unknown Subject';
              final subjCode = subj?.code ?? '';
              final record = proofMap[buildRecordId(displayKey, slot.id)];
              final status = computeSlotStatus(
                slot: slot,
                date: display.date,
                now: now,
                record: record,
              );

              final slotDay = DateTime(
                display.date.year,
                display.date.month,
                display.date.day,
              );
              final todayDay = DateTime(now.year, now.month, now.day);
              final hasClassEnded =
                  slotDay.isBefore(todayDay) ||
                  (slotDay.isAtSameMomentAs(todayDay) &&
                      minutesSinceMidnight(now) > slot.endMinutes);
              final isPresentConfirmed =
                  record != null && status == SlotStatus.present;
              final shouldTriggerSuccess =
                  hasClassEnded &&
                  isPresentConfirmed &&
                  !StorageService.instance.hasSeenSuccessAnimation(record.id);

              final isLive = status == SlotStatus.inProgress;
              final hasLiveSlot = display.slots.any((s) {
                final r = proofMap[buildRecordId(displayKey, s.id)];
                return computeSlotStatus(
                      slot: s,
                      date: display.date,
                      now: now,
                      record: r,
                    ) ==
                    SlotStatus.inProgress;
              });
              final firstUpcomingIdx = display.slots.indexWhere((s) {
                final r = proofMap[buildRecordId(displayKey, s.id)];
                return computeSlotStatus(
                      slot: s,
                      date: display.date,
                      now: now,
                      record: r,
                    ) ==
                    SlotStatus.upcoming;
              });
              final isNextUp = !hasLiveSlot && i == firstUpcomingIdx;

              return ScatteredSlotEntry(
                slot: slot,
                subjectName: subjName,
                subjectCode: subjCode,
                status: status,
                record: record,
                isLive: isLive,
                isNextUp: isNextUp,
                isFutureDay: display.isFuture,
                shouldTriggerSuccess: shouldTriggerSuccess,
                onMarkSuccessSeen: () {
                  if (record == null) return;
                  _activeAnimationIds.add(record.id);
                  StorageService.instance.markSuccessAnimationSeen(record.id);
                },
                onSuccessCompleted: () {
                  if (record != null) {
                    _activeAnimationIds.remove(record.id);
                  }
                  if (mounted) {
                    setState(() {});
                    widget.onNavigateToHistory?.call();
                  }
                },
                onCheckIn: () => _checkInNow(slot, subjName, display.date),
                onShowProof: () {
                  if (record == null) return;
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProofScreen(record: record),
                    ),
                  );
                },
                onManualAction: (action) => _handleManualAction(
                  slot,
                  subjName,
                  display.date,
                  action,
                ),
              );
            }),
          ),
      ],
    );
  }
}
