import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/geo_utils.dart';
import '../models/app_settings.dart';
import '../models/campus_zone.dart';
import '../models/subject.dart';
import '../models/timetable_slot.dart';
import '../providers/app_providers.dart';
import '../services/cloud_sync_service.dart';
import '../widgets/liquid_progress_card.dart';
import 'import_timetable_screen.dart';
import 'map_zone_picker_screen.dart' deferred as map_picker;
import 'onboarding_screen.dart';
import 'permissions_screen.dart';
import 'terms_privacy_screen.dart' deferred as terms_page;

class SetupScreen extends ConsumerWidget {
  const SetupScreen({
    super.key,
    this.onTimetableChanged,
    this.onOpenBackup,
    this.onSignedOut,
  });

  final Future<void> Function()? onTimetableChanged;
  final VoidCallback? onOpenBackup;
  final VoidCallback? onSignedOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zones = ref.watch(zonesProvider);
    final subjects = ref.watch(subjectsProvider);
    final slots = ref.watch(slotsProvider);
    final settings = ref.watch(settingsProvider);
    final subjectMap = {for (final s in subjects) s.id: s};

    final hasZone = zones.isNotEmpty;
    final hasTimetable = subjects.isNotEmpty && slots.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SetupLiquidProgressCard(
          hasTimetable: hasTimetable,
          hasZone: hasZone,
        ),
        if (CloudSyncService.instance.isEnabled)
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_circle_outlined),
              title: Text(
                CloudSyncService.instance.currentUser?.email ?? 'Signed in',
              ),
              subtitle: const Text('Cloud sync & ML training dataset enabled'),
              trailing: TextButton(
                onPressed: () async {
                  await CloudSyncService.instance.signOut();
                  onSignedOut?.call();
                },
                child: const Text('Sign Out'),
              ),
            ),
          ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.play_circle_outline),
            title: const Text('Replay intro'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => OnboardingScreen(
                  onLogin: () => Navigator.pop(context),
                  onCreateAccount: () => Navigator.pop(context),
                ),
              ),
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.policy_outlined),
            title: const Text('Terms & Privacy Policy'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await terms_page.loadLibrary();
              if (!context.mounted) return;
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => terms_page.TermsPrivacyScreen(),
                ),
              );
            },
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.shield_outlined),
            title: const Text('Permissions Health-Check'),
            subtitle: Text(
              kIsWeb
                  ? 'Background tracking is disabled on Web'
                  : 'Check location, notifications & battery settings',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PermissionsScreen(),
              ),
            ),
          ),
        ),
        if (onOpenBackup != null)
          Card(
            child: ListTile(
              leading: const Icon(Icons.import_export),
              title: const Text('Backup & Restore (JSON)'),
              subtitle: const Text('Export or import zones, timetable & proofs'),
              trailing: const Icon(Icons.chevron_right),
              onTap: onOpenBackup,
            ),
          ),
        const SizedBox(height: 12),
        _SectionHeader(
          title: 'Campus Zones (${zones.length})',
          onAdd: () => _showZoneDialog(context, ref),
        ),
        if (zones.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No campus zones yet. Tap + to add one.'),
            ),
          )
        else
          ...zones.map(
            (z) => Card(
              child: ListTile(
                leading: Icon(
                  z.isExclusion
                      ? Icons.block
                      : Icons.location_on_outlined,
                  color: z.isExclusion ? Colors.red : null,
                ),
                title: Text(z.name),
                subtitle: Text(
                  '${z.isExclusion ? 'EXCLUSION • ' : ''}'
                  'Radius ${z.radiusMeters.round()} m',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.map_outlined),
                      tooltip: 'Open in Google Maps',
                      onPressed: () => launchUrl(
                        googleMapsUri(z.lat, z.lng),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Edit zone',
                      onPressed: () => _showZoneDialog(context, ref, existing: z),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Delete zone',
                      onPressed: () async {
                        await ref.read(zonesProvider.notifier).remove(z.id);
                        await onTimetableChanged?.call();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        _SectionHeader(
          title: 'Subjects (${subjects.length})',
          onAdd: () => _showSubjectDialog(context, ref),
        ),
        if (subjects.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No subjects yet. Tap + to add one.'),
            ),
          )
        else
          ...subjects.map(
            (s) => Card(
              child: ListTile(
                leading: const Icon(Icons.book_outlined),
                title: Text(s.name),
                subtitle: s.code.isEmpty ? null : Text(s.code),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Edit subject',
                      onPressed: () =>
                          _showSubjectDialog(context, ref, existing: s),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Delete subject',
                      onPressed: () =>
                          ref.read(subjectsProvider.notifier).remove(s.id),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        _SectionHeader(
          title: 'Weekly Timetable (${slots.length})',
          onAdd: subjects.isEmpty
              ? null
              : () => _showSlotDialog(context, ref, subjects),
        ),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ImportTimetableScreen(
                onTimetableChanged: onTimetableChanged,
              ),
            ),
          ),
          icon: const Icon(Icons.screenshot_outlined),
          label: const Text('Import Timetable from Screenshot'),
        ),
        if (subjects.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Add at least one subject before adding class slots.'),
            ),
          )
        else if (slots.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No timetable slots yet. Tap + to add a class.'),
            ),
          )
        else
          ...slots.map((slot) {
            final subjName = subjectMap[slot.subjectId]?.name ?? 'Unknown';
            final details = slot.detailsSummary;
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Text(TimetableSlot.dayName(slot.dayOfWeek)),
                ),
                title: Text(subjName),
                subtitle: Text(
                  details.isEmpty
                      ? slot.formattedTimeRange
                      : '${slot.formattedTimeRange}\n$details',
                ),
                isThreeLine: details.isNotEmpty,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Edit slot',
                      onPressed: () => _showSlotDialog(
                        context,
                        ref,
                        subjects,
                        existing: slot,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Delete slot',
                      onPressed: () async {
                        await ref.read(slotsProvider.notifier).remove(slot.id);
                        await onTimetableChanged?.call();
                      },
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 12),
        Text(
          'Attendance & Grace Settings',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        _SettingsCard(
          settings: settings,
          onChanged: (updated) async {
            await ref.read(settingsProvider.notifier).update(updated);
            await onTimetableChanged?.call();
          },
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            side: BorderSide(color: Theme.of(context).colorScheme.error),
          ),
          onPressed: () => _confirmClearAll(context, ref),
          icon: const Icon(Icons.delete_forever_outlined),
          label: const Text('Delete All Data'),
        ),
      ],
    );
  }

  Future<void> _confirmClearAll(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete All Data?'),
        content: const Text(
          'This will permanently erase all campus zones, subjects, timetable '
          'slots, attendance proofs, and settings on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (CloudSyncService.instance.isEnabled &&
        CloudSyncService.instance.currentUser != null) {
      await CloudSyncService.instance.deleteAccountAndData();
      onSignedOut?.call();
    } else {
      await ref.read(storageServiceProvider).clearAllData();
    }
    ref.read(zonesProvider.notifier).refresh();
    ref.read(subjectsProvider.notifier).refresh();
    ref.read(slotsProvider.notifier).refresh();
    ref.read(settingsProvider.notifier).refresh();
    ref.read(proofsProvider.notifier).refresh();
    await onTimetableChanged?.call();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All PresentMe data deleted.')),
      );
    }
  }

  Future<void> _showZoneDialog(
    BuildContext context,
    WidgetRef ref, {
    CampusZone? existing,
  }) async {
    final nameCtrl = TextEditingController(
      text: existing?.name ?? 'Main Campus',
    );
    final mapsCtrl = TextEditingController(
      text: existing != null
          ? '${existing.lat.toStringAsFixed(6)}, ${existing.lng.toStringAsFixed(6)}'
          : '',
    );
    final radiusCtrl = TextEditingController(
      text: (existing?.radiusMeters.round() ?? 150).toString(),
    );
    double? lat = existing?.lat;
    double? lng = existing?.lng;
    var isExclusion = existing?.isExclusion ?? false;
    var fetching = false;
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null ? 'Add Campus Zone' : 'Edit Campus Zone'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Zone Name (e.g. Academic Block A)',
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: fetching
                        ? null
                        : () async {
                            setLocal(() {
                              fetching = true;
                              errorMsg = null;
                            });
                            try {
                              var perm = await Geolocator.checkPermission();
                              if (perm == LocationPermission.denied) {
                                perm = await Geolocator.requestPermission();
                              }
                              if (perm == LocationPermission.denied ||
                                  perm == LocationPermission.deniedForever) {
                                setLocal(() {
                                  errorMsg = 'Location permission denied.';
                                  fetching = false;
                                });
                                return;
                              }
                              final pos = await Geolocator.getCurrentPosition();
                              if (pos.isMocked) {
                                setLocal(() {
                                  errorMsg =
                                      'Mocked location detected! Disable mock GPS.';
                                  fetching = false;
                                });
                                return;
                              }
                              lat = pos.latitude;
                              lng = pos.longitude;
                              mapsCtrl.text =
                                  '${lat!.toStringAsFixed(6)}, ${lng!.toStringAsFixed(6)}';
                            } catch (e) {
                              setLocal(() => errorMsg = 'GPS error: $e');
                            } finally {
                              setLocal(() => fetching = false);
                            }
                          },
                    icon: const Icon(Icons.my_location),
                    label: Text(
                      fetching ? 'Getting GPS...' : 'Use my current location',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await map_picker.loadLibrary();
                      if (!ctx.mounted) return;
                      final picked = await Navigator.of(ctx).push<Map<String, dynamic>>(
                        MaterialPageRoute<Map<String, dynamic>>(
                          builder: (_) => map_picker.MapZonePickerScreen(
                            initialLat: lat,
                            initialLng: lng,
                            initialRadius:
                                double.tryParse(radiusCtrl.text.trim()) ??
                                    150.0,
                            initialIsExclusion: isExclusion,
                            existingZones: ref.read(zonesProvider),
                          ),
                        ),
                      );
                      if (picked != null) {
                        setLocal(() {
                          lat = (picked['lat'] as num).toDouble();
                          lng = (picked['lng'] as num).toDouble();
                          isExclusion = picked['isExclusion'] as bool;
                          radiusCtrl.text =
                              (picked['radiusMeters'] as num).round().toString();
                          mapsCtrl.text =
                              '${lat!.toStringAsFixed(6)}, ${lng!.toStringAsFixed(6)}';
                          errorMsg = null;
                        });
                      }
                    },
                    icon: const Icon(Icons.map),
                    label: const Text('Pick on In-App Map'),
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Exclusion Zone (Canteen / Hostel)'),
                  value: isExclusion,
                  onChanged: (v) => setLocal(() => isExclusion = v),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final uri = (lat != null && lng != null)
                          ? googleMapsUri(lat!, lng!)
                          : Uri.parse('https://www.google.com/maps');
                      launchUrl(uri, mode: LaunchMode.externalApplication);
                    },
                    icon: const Icon(Icons.map_outlined),
                    label: Text(
                      lat != null
                          ? 'Verify Pin in Google Maps'
                          : 'Open Google Maps to Pick Pin',
                    ),
                  ),
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    errorMsg!,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: mapsCtrl,
                  decoration: InputDecoration(
                    labelText: 'Paste Google Maps link or coordinates',
                    hintText: 'https://maps.app.goo.gl/... or 28.54, 77.19',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.link),
                      tooltip: 'Resolve Maps link',
                      onPressed: () async {
                        setLocal(() {
                          fetching = true;
                          errorMsg = null;
                        });
                        final resolved = await resolveGoogleMapsLink(
                          mapsCtrl.text.trim(),
                        );
                        setLocal(() {
                          fetching = false;
                          if (resolved != null) {
                            lat = resolved.lat;
                            lng = resolved.lng;
                            mapsCtrl.text =
                                '${resolved.lat.toStringAsFixed(6)}, ${resolved.lng.toStringAsFixed(6)}';
                          } else {
                            errorMsg = kIsWeb
                                ? 'On Web, paste full @lat,lng URL or use Pick on In-App Map.'
                                : 'Could not extract coordinates from that link.';
                          }
                        });
                      },
                    ),
                  ),
                  onChanged: (val) async {
                    final parsed = parseCoordinatesFromText(val);
                    if (parsed != null) {
                      setLocal(() {
                        lat = parsed.lat;
                        lng = parsed.lng;
                        errorMsg = null;
                      });
                    } else if (val.contains('http') && !kIsWeb) {
                      final resolved = await resolveGoogleMapsLink(val.trim());
                      if (resolved != null) {
                        setLocal(() {
                          lat = resolved.lat;
                          lng = resolved.lng;
                          mapsCtrl.text =
                              '${resolved.lat.toStringAsFixed(6)}, ${resolved.lng.toStringAsFixed(6)}';
                          errorMsg = null;
                        });
                      }
                    }
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: radiusCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Radius (meters, e.g. 60 for a block, 150 campus)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final parsed = parseCoordinatesFromText(mapsCtrl.text.trim()) ??
                    await resolveGoogleMapsLink(mapsCtrl.text.trim());
                final finalLat = parsed?.lat ?? lat;
                final finalLng = parsed?.lng ?? lng;
                final radius = double.tryParse(radiusCtrl.text.trim()) ?? 150.0;
                final name = nameCtrl.text.trim();
                if (name.isEmpty || finalLat == null || finalLng == null) {
                  setLocal(() {
                    errorMsg = 'Use current GPS or paste a Google Maps pin.';
                  });
                  return;
                }
                final zone = CampusZone(
                  id: existing?.id ??
                      'zone_${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  lat: finalLat,
                  lng: finalLng,
                  radiusMeters: radius.clamp(30.0, 2000.0),
                  isExclusion: isExclusion,
                );
                await ref.read(zonesProvider.notifier).addOrUpdate(zone);
                await onTimetableChanged?.call();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSubjectDialog(
    BuildContext context,
    WidgetRef ref, {
    Subject? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Subject' : 'Edit Subject'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Subject Name'),
            ),
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(
                labelText: 'Course Code (optional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              await ref.read(subjectsProvider.notifier).addOrUpdate(
                    Subject(
                      id: existing?.id ??
                          'sub_${DateTime.now().millisecondsSinceEpoch}',
                      name: name,
                      code: codeCtrl.text.trim(),
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showSlotDialog(
    BuildContext context,
    WidgetRef ref,
    List<Subject> subjects, {
    TimetableSlot? existing,
  }) async {
    var day = existing?.dayOfWeek ?? DateTime.now().weekday;
    var start = existing != null
        ? TimeOfDay(
            hour: existing.startMinutes ~/ 60,
            minute: existing.startMinutes % 60,
          )
        : const TimeOfDay(hour: 9, minute: 0);
    var end = existing != null
        ? TimeOfDay(
            hour: existing.endMinutes ~/ 60,
            minute: existing.endMinutes % 60,
          )
        : const TimeOfDay(hour: 10, minute: 0);
    var subjectId = existing != null &&
            subjects.any((s) => s.id == existing.subjectId)
        ? existing.subjectId
        : subjects.first.id;
    final teacherCtrl = TextEditingController(
      text: existing?.teacherName ?? '',
    );
    final blockCtrl = TextEditingController(text: existing?.block ?? '');
    final roomCtrl = TextEditingController(text: existing?.roomNumber ?? '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null ? 'Add Class Slot' : 'Edit Class Slot'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: subjectId,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: subjects
                      .map(
                        (s) =>
                            DropdownMenuItem(value: s.id, child: Text(s.name)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => subjectId = v);
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: day,
                  decoration: const InputDecoration(labelText: 'Day'),
                  items: List.generate(
                    7,
                    (i) => DropdownMenuItem(
                      value: i + 1,
                      child: Text(TimetableSlot.dayName(i + 1)),
                    ),
                  ),
                  onChanged: (v) {
                    if (v != null) setLocal(() => day = v);
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: ctx,
                            initialTime: start,
                          );
                          if (picked != null) setLocal(() => start = picked);
                        },
                        child: Text('Start: ${start.format(ctx)}'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: ctx,
                            initialTime: end,
                          );
                          if (picked != null) setLocal(() => end = picked);
                        },
                        child: Text('End: ${end.format(ctx)}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: teacherCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Teacher / Ma\'am Name (optional)',
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: blockCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Block (e.g. A)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: roomCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Class / Room No.',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final startMins = start.hour * 60 + start.minute;
                final endMins = end.hour * 60 + end.minute;
                if (endMins <= startMins) return;
                await ref.read(slotsProvider.notifier).addOrUpdate(
                      TimetableSlot(
                        id: existing?.id ??
                            'slot_${DateTime.now().millisecondsSinceEpoch}',
                        dayOfWeek: day,
                        startMinutes: startMins,
                        endMinutes: endMins,
                        subjectId: subjectId,
                        teacherName: teacherCtrl.text.trim(),
                        block: blockCtrl.text.trim(),
                        roomNumber: roomCtrl.text.trim(),
                      ),
                    );
                await onTimetableChanged?.call();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onAdd});

  final String title;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        IconButton.filledTonal(
          onPressed: onAdd,
          icon: const Icon(Icons.add),
          tooltip: 'Add',
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.settings, required this.onChanged});

  final AppSettings settings;
  final ValueChanged<AppSettings> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Target attendance: ${settings.targetPercentage.round()}%'),
            Slider(
              value: settings.targetPercentage,
              min: 50,
              max: 95,
              divisions: 9,
              label: '${settings.targetPercentage.round()}%',
              onChanged: (v) =>
                  onChanged(settings.copyWith(targetPercentage: v)),
            ),
            Text(
              'Check delay after slot start: ${settings.checkDelayMinutes} min',
            ),
            Slider(
              value: settings.checkDelayMinutes.toDouble(),
              min: 5,
              max: 25,
              divisions: 4,
              label: '${settings.checkDelayMinutes} min',
              onChanged: (v) =>
                  onChanged(settings.copyWith(checkDelayMinutes: v.round())),
            ),
            Text(
              'Geofence early window: ${settings.geofenceEarlyMinutes} min',
            ),
            Slider(
              value: settings.geofenceEarlyMinutes.toDouble(),
              min: 5,
              max: 30,
              divisions: 5,
              label: '${settings.geofenceEarlyMinutes} min',
              onChanged: (v) =>
                  onChanged(settings.copyWith(geofenceEarlyMinutes: v.round())),
            ),
          ],
        ),
      ),
    );
  }
}

class _SetupLiquidProgressCard extends StatefulWidget {
  const _SetupLiquidProgressCard({
    required this.hasTimetable,
    required this.hasZone,
  });

  final bool hasTimetable;
  final bool hasZone;

  @override
  State<_SetupLiquidProgressCard> createState() =>
      _SetupLiquidProgressCardState();
}

class _SetupLiquidProgressCardState extends State<_SetupLiquidProgressCard> {
  bool _hasBgLocation = kIsWeb;

  @override
  void initState() {
    super.initState();
    _checkBgLocation();
  }

  Future<void> _checkBgLocation() async {
    if (kIsWeb) return;
    try {
      final granted = await Permission.locationAlways.isGranted;
      if (mounted && granted != _hasBgLocation) {
        setState(() => _hasBgLocation = granted);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final completed =
        (widget.hasTimetable ? 1 : 0) +
        (widget.hasZone ? 1 : 0) +
        (_hasBgLocation ? 1 : 0);

    // Hidden once all 3 steps are complete (3/3)
    if (completed >= 3) return const SizedBox.shrink();

    final nextStep = !widget.hasTimetable
        ? '1/3 • ADD TIMETABLE'
        : (!widget.hasZone
              ? '2/3 • ADD CAMPUS ZONE'
              : '2/3 • ALLOW BACKGROUND LOCATION');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LiquidProgressCard(
        title: 'Setup Progress',
        subtitle: nextStep,
        progress: (completed / 3.0) * 100.0,
        theme: LiquidProgressTheme.blue,
        phaseSeed: 1.9,
        speedMultiplier: 1.05,
      ),
    );
  }
}
