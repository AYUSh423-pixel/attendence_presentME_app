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
import 'proof_screen.dart';

enum _ManualAction { present, absent, cancelled, revert }

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  bool _checkingIn = false;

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
    _ManualAction action,
  ) async {
    final dateKey = formatDateKey(targetDate);
    final recordId = buildRecordId(dateKey, slot.id);

    if (action == _ManualAction.revert) {
      await ref.read(proofsProvider.notifier).deleteProof(recordId);
      _showMsg('Reverted $subjectName to automatic detection.');
      return;
    }

    final status = switch (action) {
      _ManualAction.present => SlotStatus.present,
      _ManualAction.absent => SlotStatus.absentNoProof,
      _ManualAction.cancelled => SlotStatus.cancelled,
      _ManualAction.revert => SlotStatus.upcoming,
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
      _ManualAction.present => 'Present (MANUAL, no GPS proof)',
      _ManualAction.absent => 'Absent (MANUAL)',
      _ManualAction.cancelled => 'Cancelled (MANUAL)',
      _ManualAction.revert => '',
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
  ) {
    final nowMins = minutesSinceMidnight(now);
    final remainingToday = allSlots
        .where((s) => s.dayOfWeek == now.weekday && s.endMinutes >= nowMins)
        .toList();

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

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final subjects = ref.watch(subjectsProvider);
    final slots = ref.watch(slotsProvider);
    final proofs = ref.watch(proofsProvider);
    final settings = ref.watch(settingsProvider);

    final subjectMap = {for (final s in subjects) s.id: s.name};
    final proofMap = {for (final p in proofs) p.id: p};

    final display = _resolveDisplayDay(now, slots);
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
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1B18),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF2F312B)),
            gradient: LinearGradient(
              colors: [
                const Color(0xFFE2F14C).withValues(alpha: 0.16),
                const Color(0xFF1A1B18),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Overall Attendance',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      nonCancelled.isEmpty
                          ? 'No recorded classes yet'
                          : '$attended / ${nonCancelled.length} classes • '
                              'Target ${settings.targetPercentage.round()}%',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF8C9088),
                          ),
                    ),
                  ],
                ),
              ),
              Text(
                nonCancelled.isEmpty
                    ? '--%'
                    : '${overall.percentage.toStringAsFixed(1)}%',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      color: const Color(0xFFE2F14C),
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          display.isFuture
              ? 'Next Up (${TimetableSlot.dayName(display.date.weekday)}, $displayKey)'
              : 'Today (${TimetableSlot.dayName(display.date.weekday)}, $displayKey)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (display.slots.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No classes scheduled. Add slots in Setup.'),
            ),
          )
        else
          ...display.slots.map((slot) {
            final subjName = subjectMap[slot.subjectId] ?? 'Unknown Subject';
            final record = proofMap[buildRecordId(displayKey, slot.id)];
            final status = computeSlotStatus(
              slot: slot,
              date: display.date,
              now: now,
              record: record,
            );
            final details = slot.detailsSummary;

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            subjName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        _StatusChip(status: status, record: record),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      details.isEmpty
                          ? slot.formattedTimeRange
                          : '${slot.formattedTimeRange} • $details',
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (record != null)
                          FilledButton.tonalIcon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ProofScreen(record: record),
                              ),
                            ),
                            icon: const Icon(Icons.verified_outlined),
                            label: const Text('Show proof'),
                          ),
                        if (!display.isFuture &&
                            status != SlotStatus.present &&
                            status != SlotStatus.cancelled)
                          FilledButton.icon(
                            onPressed: _checkingIn
                                ? null
                                : () => _checkInNow(
                                      slot,
                                      subjName,
                                      display.date,
                                    ),
                            icon: const Icon(Icons.my_location),
                            label: const Text('Check in now'),
                          ),
                        PopupMenuButton<_ManualAction>(
                          onSelected: (action) => _handleManualAction(
                            slot,
                            subjName,
                            display.date,
                            action,
                          ),
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: _ManualAction.present,
                              child: Text('I was there (MANUAL)'),
                            ),
                            const PopupMenuItem(
                              value: _ManualAction.absent,
                              child: Text('I was absent (MANUAL)'),
                            ),
                            const PopupMenuItem(
                              value: _ManualAction.cancelled,
                              child: Text('Class cancelled (MANUAL)'),
                            ),
                            if (record != null)
                              const PopupMenuItem(
                                value: _ManualAction.revert,
                                child: Text('Revert to Auto-Detect'),
                              ),
                          ],
                          child: const OutlinedButton(
                            onPressed: null,
                            child: Text('Manual...'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status, this.record});

  final SlotStatus status;
  final ProofRecord? record;

  @override
  Widget build(BuildContext context) {
    final (Color color, String label) = switch (status) {
      SlotStatus.upcoming => (Colors.blueGrey, 'Upcoming'),
      SlotStatus.inProgress => (Colors.orange, 'In progress'),
      SlotStatus.present => (
          Colors.green,
          record?.source == ProofSource.manual ? 'Present (MANUAL)' : 'Present',
        ),
      SlotStatus.absentNoProof => (
          Colors.red,
          record?.source == ProofSource.manual
              ? 'Absent (MANUAL)'
              : 'Absent-no proof',
        ),
      SlotStatus.cancelled => (Colors.grey, 'Cancelled'),
    };
    return Chip(
      label: Text(label),
      backgroundColor: color.withValues(alpha: 0.15),
      side: BorderSide.none,
    );
  }
}
