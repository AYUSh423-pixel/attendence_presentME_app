import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/attendance_math.dart';
import '../models/proof_record.dart';
import '../providers/app_providers.dart';
import '../widgets/liquid_progress_card.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  // Preview-only per-subject simulation: (extraAttended, extraTotal)
  final Map<String, ({int addAttended, int addTotal})> _preview = {};

  void _setPreview(String subjectId, int addAttended, int addTotal) {
    setState(() {
      final cur = _preview[subjectId];
      if (cur != null &&
          cur.addAttended == addAttended &&
          cur.addTotal == addTotal) {
        _preview.remove(subjectId);
      } else {
        _preview[subjectId] = (addAttended: addAttended, addTotal: addTotal);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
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
        const SizedBox(height: 10),
        ...List.generate(subjects.length, (i) {
          final subject = subjects[i];
          final relevant = proofs
              .where(
                (p) =>
                    p.subjectId == subject.id &&
                    p.status != SlotStatus.cancelled,
              )
              .toList();
          final baseAttended =
              relevant.where((p) => p.status == SlotStatus.present).length;
          final sim = _preview[subject.id];
          final simAttended = baseAttended + (sim?.addAttended ?? 0);
          final simTotal = relevant.length + (sim?.addTotal ?? 0);

          final summary = summarizeAttendance(
            attended: simAttended,
            total: simTotal,
            targetPercent: settings.targetPercentage,
          );

          final theme = summary.total == 0 || summary.percentage >= 80
              ? LiquidProgressTheme.green
              : (summary.percentage >= 75
                    ? LiquidProgressTheme.orange
                    : LiquidProgressTheme.red);

          final subtitle = summary.total == 0
              ? 'NO CLASSES YET'
              : (summary.percentage >= settings.targetPercentage
                    ? 'SAFE: SKIP ${summary.canSkip}'
                    : 'NEED ${summary.needToAttend} MORE');

          final isSkip1 = sim?.addAttended == 0 && sim?.addTotal == 1;
          final isSkip2 = sim?.addAttended == 0 && sim?.addTotal == 2;
          final isAttend1 = sim?.addAttended == 1 && sim?.addTotal == 1;

          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LiquidProgressCard(
                  title: subject.name,
                  subtitle: sim != null ? 'PREVIEW • $subtitle' : subtitle,
                  progress: summary.total == 0 ? 0 : summary.percentage,
                  theme: theme,
                  targetPercent: 75,
                  phaseSeed: (i * 1.37) + 0.5,
                  speedMultiplier: 0.9 + ((i % 4) * 0.12),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    ChoiceChip(
                      label: const Text('+1 Skip'),
                      selected: isSkip1,
                      onSelected: (_) => _setPreview(subject.id, 0, 1),
                    ),
                    ChoiceChip(
                      label: const Text('+2 Skip'),
                      selected: isSkip2,
                      onSelected: (_) => _setPreview(subject.id, 0, 2),
                    ),
                    ChoiceChip(
                      label: const Text('+1 Attend'),
                      selected: isAttend1,
                      onSelected: (_) => _setPreview(subject.id, 1, 1),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
