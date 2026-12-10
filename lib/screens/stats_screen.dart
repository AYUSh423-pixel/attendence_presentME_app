import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/attendance_math.dart';
import '../models/proof_record.dart';
import '../providers/app_providers.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(subjectsProvider);
    final proofs = ref.watch(proofsProvider);
    final settings = ref.watch(settingsProvider);

    if (subjects.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Add subjects in Setup to see attendance stats.'),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Target: ${settings.targetPercentage.round()}%',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        ...subjects.map((subject) {
          final relevant = proofs
              .where(
                (p) =>
                    p.subjectId == subject.id &&
                    p.status != SlotStatus.cancelled,
              )
              .toList();
          final attended =
              relevant.where((p) => p.status == SlotStatus.present).length;
          final summary = summarizeAttendance(
            attended: attended,
            total: relevant.length,
            targetPercent: settings.targetPercentage,
          );
          final onTrack =
              summary.total == 0 || summary.percentage >= settings.targetPercentage;
          final barColor = onTrack ? Colors.green : Colors.red;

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
                          subject.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        summary.total == 0
                            ? '--%'
                            : '${summary.percentage.toStringAsFixed(1)}%',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: barColor,
                                ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: summary.total == 0
                        ? 0
                        : (summary.percentage / 100.0).clamp(0.0, 1.0),
                    color: barColor,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    summary.total == 0
                        ? 'No classes recorded yet.'
                        : onTrack
                            ? 'Attended ${summary.attended}/${summary.total} • '
                                'Can skip ${summary.canSkip} more classes'
                            : 'Attended ${summary.attended}/${summary.total} • '
                                'Attend next ${summary.needToAttend} to reach '
                                '${settings.targetPercentage.round()}%',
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
