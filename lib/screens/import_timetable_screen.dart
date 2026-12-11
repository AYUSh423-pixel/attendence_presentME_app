import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/timetable_parser.dart';
import '../models/subject.dart';
import '../models/timetable_slot.dart';
import '../providers/app_providers.dart';
import '../services/ai_timetable_service.dart';
import '../services/cloud_sync_service.dart';

class ImportTimetableScreen extends ConsumerStatefulWidget {
  const ImportTimetableScreen({super.key, this.onTimetableChanged});

  final Future<void> Function()? onTimetableChanged;

  @override
  ConsumerState<ImportTimetableScreen> createState() =>
      _ImportTimetableScreenState();
}

class _ImportTimetableScreenState extends ConsumerState<ImportTimetableScreen> {
  final _textCtrl = TextEditingController();
  List<ParsedTimetableEntry> _entries = [];
  bool _scanning = false;
  bool _saving = false;

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndExtractWithAi() async {
    setState(() => _scanning = true);
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1800,
        maxHeight: 1800,
      );
      if (image == null) return;

      final bytes = await image.readAsBytes();
      final lower = image.name.toLowerCase();
      final mime = lower.endsWith('.png') ? 'image/png' : 'image/jpeg';

      await CloudSyncService.instance.uploadTimetableImage(bytes, mime);
      final extracted = await AiTimetableService.extractFromImage(
        imageBytes: bytes,
        mimeType: mime,
      );

      if (!mounted) return;
      setState(() => _entries = extracted);
      if (extracted.isEmpty) {
        _showMsg('AI could not find class slots in that image.');
      }
    } catch (e) {
      _showMsg('AI extraction failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  void _parseText() {
    setState(() {
      _entries = parseTimetableText(_textCtrl.text);
    });
  }

  Future<void> _importSelected() async {
    final chosen = _entries.where((e) => e.selected).toList();
    if (chosen.isEmpty) return;

    setState(() => _saving = true);
    try {
      final existingSubjects = ref.read(subjectsProvider);
      final byName = {
        for (final s in existingSubjects) s.name.toLowerCase(): s,
      };
      var seq = DateTime.now().millisecondsSinceEpoch;

      for (final entry in chosen) {
        final key = entry.subjectName.trim().toLowerCase();
        var subject = byName[key];
        if (subject == null) {
          subject = Subject(
            id: 'sub_${seq++}',
            name: entry.subjectName.trim(),
          );
          await ref.read(subjectsProvider.notifier).addOrUpdate(subject);
          byName[key] = subject;
        }

        await ref.read(slotsProvider.notifier).addOrUpdate(
              TimetableSlot(
                id: 'slot_${seq++}',
                dayOfWeek: entry.dayOfWeek,
                startMinutes: entry.startMinutes,
                endMinutes: entry.endMinutes,
                subjectId: subject.id,
                teacherName: entry.teacherName,
                block: entry.block,
                roomNumber: entry.roomNumber,
              ),
            );
      }

      await widget.onTimetableChanged?.call();
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Imported ${chosen.length} timetable slot(s).'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Import Timetable Screenshot')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Timetable Scanner',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Upload a screenshot of your university timetable. PresentMe '
                    'automatically extracts subjects, days, times, teachers, '
                    'blocks, and room numbers.',
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _scanning ? null : _pickAndExtractWithAi,
                      icon: const Icon(Icons.auto_awesome),
                      label: Text(
                        _scanning
                            ? 'Reading timetable with AI...'
                            : 'Upload Screenshot & Extract',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ExpansionTile(
            title: const Text('Or paste timetable text manually'),
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    TextField(
                      controller: _textCtrl,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'Monday\n09:00 - 10:00 Data Structures',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _parseText,
                      icon: const Icon(Icons.auto_fix_high),
                      label: const Text('Parse Pasted Text'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_entries.isNotEmpty) ...[
            Text(
              'Detected Slots (${_entries.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ...List.generate(_entries.length, (i) {
              final e = _entries[i];
              final timeRange =
                  '${TimetableSlot.formatMinutes(e.startMinutes)} – '
                  '${TimetableSlot.formatMinutes(e.endMinutes)}';
              return Card(
                child: CheckboxListTile(
                  value: e.selected,
                  onChanged: (v) {
                    setState(() {
                      _entries[i] = e.copyWith(selected: v ?? false);
                    });
                  },
                  title: Text(e.subjectName),
                  subtitle: Text(
                    '${TimetableSlot.dayName(e.dayOfWeek)} • $timeRange'
                    '${e.teacherName.isNotEmpty ? ' • ${e.teacherName}' : ''}'
                    '${e.block.isNotEmpty ? ' • Block ${e.block}' : ''}'
                    '${e.roomNumber.isNotEmpty ? ' • Room ${e.roomNumber}' : ''}',
                  ),
                  secondary: DropdownButton<int>(
                    value: e.dayOfWeek,
                    underline: const SizedBox.shrink(),
                    items: List.generate(
                      7,
                      (d) => DropdownMenuItem(
                        value: d + 1,
                        child: Text(TimetableSlot.dayName(d + 1)),
                      ),
                    ),
                    onChanged: (d) {
                      if (d != null) {
                        setState(() {
                          _entries[i] = e.copyWith(dayOfWeek: d);
                        });
                      }
                    },
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _saving ? null : _importSelected,
              icon: const Icon(Icons.check),
              label: Text(_saving ? 'Importing...' : 'Import Selected Slots'),
            ),
          ],
        ],
      ),
    );
  }
}
