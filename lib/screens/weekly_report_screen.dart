import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../core/slot_status_logic.dart';
import '../models/proof_record.dart';
import '../providers/app_providers.dart';

class WeeklyReportScreen extends ConsumerWidget {
  const WeeklyReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    final startKey = formatDateKey(monday);
    final endKey = formatDateKey(sunday);

    final subjects = ref.watch(subjectsProvider);
    final proofs = ref.watch(proofsProvider);
    final weekProofs = proofs
        .where(
          (p) =>
              p.dateKey.compareTo(startKey) >= 0 &&
              p.dateKey.compareTo(endKey) <= 0,
        )
        .toList();

    final disputes = weekProofs.where((p) => p.hasPortalDispute).toList();

    String buildReportText() {
      final buf = StringBuffer()
        ..writeln('PresentMe Weekly Report ($startKey to $endKey)');
      for (final s in subjects) {
        final sp = weekProofs.where((p) => p.subjectId == s.id).toList();
        if (sp.isEmpty) continue;
        final present = sp.where((p) => p.status == SlotStatus.present).length;
        final absent =
            sp.where((p) => p.status == SlotStatus.absentNoProof).length;
        buf.writeln('• ${s.name}: $present present, $absent absent');
      }
      if (disputes.isNotEmpty) {
        buf.writeln('\nPortal Mismatches (${disputes.length}):');
        for (final d in disputes) {
          buf.writeln(
            '• ${d.dateKey} ${d.subjectName}: Portal=A, GPS Proof=${d.proofCode.substring(0, 12)}...',
          );
        }
      }
      return buf.toString();
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            title: const Text('This Week'),
            subtitle: Text('$startKey to $endKey'),
            trailing: FilledButton.icon(
              onPressed: () => SharePlus.instance.share(
                ShareParams(text: buildReportText()),
              ),
              icon: const Icon(Icons.share),
              label: const Text('Share'),
            ),
          ),
        ),
        if (disputes.isNotEmpty)
          Card(
            color: Colors.red.withValues(alpha: 0.12),
            child: ListTile(
              leading: const Icon(Icons.flag, color: Colors.red),
              title: Text(
                '${disputes.length} Portal Mismatch(es) This Week',
                style: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: const Text(
                'Open History to view and share your GPS proof cards.',
              ),
            ),
          ),
        const SizedBox(height: 8),
        if (weekProofs.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No classes recorded this week yet.'),
            ),
          )
        else
          ...subjects.map((s) {
            final sp = weekProofs.where((p) => p.subjectId == s.id).toList();
            if (sp.isEmpty) return const SizedBox.shrink();
            final present =
                sp.where((p) => p.status == SlotStatus.present).length;
            final absent =
                sp.where((p) => p.status == SlotStatus.absentNoProof).length;
            final cancelled =
                sp.where((p) => p.status == SlotStatus.cancelled).length;
            return Card(
              child: ListTile(
                title: Text(s.name),
                subtitle: Text(
                  'Present: $present • Absent: $absent'
                  '${cancelled > 0 ? ' • Cancelled: $cancelled' : ''}',
                ),
              ),
            );
          }),
      ],
    );
  }
}
