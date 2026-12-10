import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/app_providers.dart';
import '../services/background_service.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  final _importCtrl = TextEditingController();
  bool _importing = false;

  @override
  void dispose() {
    _importCtrl.dispose();
    super.dispose();
  }

  Future<void> _exportJson() async {
    final jsonStr = ref.read(storageServiceProvider).exportBackupJson();
    final bytes = Uint8List.fromList(utf8.encode(jsonStr));
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            bytes,
            mimeType: 'application/json',
            name: 'presentme_backup.json',
          ),
        ],
        subject: 'PresentMe Backup',
      ),
    );
  }

  Future<void> _copyJson() async {
    final jsonStr = ref.read(storageServiceProvider).exportBackupJson();
    await Clipboard.setData(ClipboardData(text: jsonStr));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Backup JSON copied to clipboard.')),
    );
  }

  Future<void> _importJson() async {
    final raw = _importCtrl.text.trim();
    if (raw.isEmpty) return;
    setState(() => _importing = true);
    try {
      await ref.read(storageServiceProvider).importBackupJson(raw);
      ref.read(zonesProvider.notifier).refresh();
      ref.read(subjectsProvider.notifier).refresh();
      ref.read(slotsProvider.notifier).refresh();
      ref.read(settingsProvider.notifier).refresh();
      ref.read(proofsProvider.notifier).refresh();
      await BackgroundService.instance.syncGeofencesAndSchedule();
      if (!mounted) return;
      _importCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup imported successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invalid backup JSON: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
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
                    'Export Everything',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Exports campus zones, subjects, timetable, settings, and '
                    'your hash-chained proof records as JSON.',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _exportJson,
                          icon: const Icon(Icons.file_upload_outlined),
                          label: const Text('Export JSON file'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _copyJson,
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Restore from JSON',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Paste an exported PresentMe JSON backup below to restore '
                    'your data (replaces current local data).',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _importCtrl,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: '{"version": 1, ...}',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _importing ? null : _importJson,
                      icon: const Icon(Icons.restore),
                      label: Text(
                        _importing ? 'Importing...' : 'Import Backup',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
