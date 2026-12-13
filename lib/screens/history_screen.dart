import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/hash_chain.dart';
import '../models/proof_record.dart';
import '../models/timetable_slot.dart';
import '../providers/app_providers.dart';
import 'proof_screen.dart';

enum _HistoryFilter { all, present, absent, manual }

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  ChainVerificationResult? _chainResult;
  _HistoryFilter _filter = _HistoryFilter.all;

  void _verify(List<ProofRecord> proofs) {
    setState(() {
      _chainResult = verifyHashChain(proofs);
    });
  }

  Future<void> _showEditRecordDialog(ProofRecord record) async {
    var status = record.status;
    final subjectCtrl = TextEditingController(text: record.subjectName);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Edit Class Record'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: subjectCtrl,
                decoration: const InputDecoration(labelText: 'Subject Name'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<SlotStatus>(
                initialValue: status,
                decoration: const InputDecoration(labelText: 'Class Status'),
                items: const [
                  DropdownMenuItem(
                    value: SlotStatus.present,
                    child: Text('Held • Present'),
                  ),
                  DropdownMenuItem(
                    value: SlotStatus.absentNoProof,
                    child: Text('Held • Absent'),
                  ),
                  DropdownMenuItem(
                    value: SlotStatus.cancelled,
                    child: Text('Not Held • Cancelled'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setLocal(() => status = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(ctx).colorScheme.error,
              ),
              onPressed: () async {
                await ref.read(proofsProvider.notifier).deleteProof(record.id);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Delete / Revert'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final updated = record.copyWith(
                  subjectName: subjectCtrl.text.trim().isEmpty
                      ? record.subjectName
                      : subjectCtrl.text.trim(),
                  status: status,
                  source: status == record.status &&
                          subjectCtrl.text.trim() == record.subjectName
                      ? record.source
                      : ProofSource.manual,
                );
                await ref.read(proofsProvider.notifier).replaceProof(updated);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final proofs = ref.watch(proofsProvider);
    final reversed = proofs.reversed.where((p) {
      return switch (_filter) {
        _HistoryFilter.all => true,
        _HistoryFilter.present => p.status == SlotStatus.present,
        _HistoryFilter.absent => p.status == SlotStatus.absentNoProof,
        _HistoryFilter.manual => p.source == ProofSource.manual,
      };
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Proof Hash Chain (${proofs.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _verify(proofs),
                      icon: const Icon(Icons.verified_user_outlined),
                      label: const Text('Verify chain'),
                    ),
                  ],
                ),
                if (_chainResult != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        _chainResult!.isValid
                            ? Icons.check_circle
                            : Icons.warning,
                        color:
                            _chainResult!.isValid ? Colors.green : Colors.red,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _chainResult!.isValid
                              ? 'Chain valid (${_chainResult!.checkedCount} records verified).'
                              : _chainResult!.reason ?? 'Chain tampered!',
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final f in _HistoryFilter.values)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(switch (f) {
                      _HistoryFilter.all => 'All',
                      _HistoryFilter.present => 'Present',
                      _HistoryFilter.absent => 'Absent',
                      _HistoryFilter.manual => 'Manual',
                    }),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (reversed.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No past class records yet.'),
            ),
          )
        else
          ...reversed.map((record) {
            final timeRange =
                '${TimetableSlot.formatMinutes(record.slotStartMinutes)}–'
                '${TimetableSlot.formatMinutes(record.slotEndMinutes)}';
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
                            record.subjectName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        Text(record.dateKey),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          tooltip: 'Edit record',
                          onPressed: () => _showEditRecordDialog(record),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$timeRange • ${record.status.label}'
                      '${record.source == ProofSource.manual ? ' (MANUAL)' : ''}',
                    ),
                    if (record.hasPortalDispute) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.flag, color: Colors.red),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Dispute: show your proof',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ProofScreen(record: record),
                                ),
                              ),
                              child: const Text('Proof'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('University portal:'),
                        SegmentedButton<PortalStatus>(
                          segments: const [
                            ButtonSegment(
                              value: PortalStatus.unmarked,
                              label: Text('—'),
                            ),
                            ButtonSegment(
                              value: PortalStatus.present,
                              label: Text('P'),
                            ),
                            ButtonSegment(
                              value: PortalStatus.absent,
                              label: Text('A'),
                            ),
                          ],
                          selected: {record.portalStatus},
                          onSelectionChanged: (sel) {
                            ref
                                .read(proofsProvider.notifier)
                                .setPortalStatus(record.id, sel.first);
                          },
                        ),
                      ],
                    ),
                    if (record.status == SlotStatus.present) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ProofScreen(record: record),
                            ),
                          ),
                          icon: const Icon(Icons.badge_outlined),
                          label: const Text('Open proof card'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
