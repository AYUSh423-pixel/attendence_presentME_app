import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/slot_status_logic.dart';
import '../models/proof_record.dart';
import '../models/timetable_slot.dart';
import '../theme/app_theme.dart';
import 'attendance_success_card.dart';
import 'presentme_progress.dart';

enum TimetableManualAction { present, absent, cancelled, revert }

class ScatteredSlotEntry {
  const ScatteredSlotEntry({
    required this.slot,
    required this.subjectName,
    required this.subjectCode,
    required this.status,
    required this.record,
    required this.isLive,
    required this.isNextUp,
    required this.isFutureDay,
    required this.shouldTriggerSuccess,
    required this.onMarkSuccessSeen,
    required this.onSuccessCompleted,
    required this.onCheckIn,
    required this.onShowProof,
    required this.onManualAction,
  });

  final TimetableSlot slot;
  final String subjectName;
  final String subjectCode;
  final SlotStatus status;
  final ProofRecord? record;
  final bool isLive;
  final bool isNextUp;
  final bool isFutureDay;
  final bool shouldTriggerSuccess;
  final VoidCallback onMarkSuccessSeen;
  final VoidCallback onSuccessCompleted;
  final VoidCallback onCheckIn;
  final VoidCallback onShowProof;
  final ValueChanged<TimetableManualAction> onManualAction;
}

/// Apple-inspired interactive timetable card deck.
///
/// Collapsed: Displays ONE prominent front card (live, next upcoming, or most
/// recently completed class) with remaining classes tucked neatly behind it.
/// Tapping anywhere on the front card smoothly unfolds the deck into a clean
/// vertical list; tapping again (or Collapse) smoothly tucks them back.
class ScatteredTimetableDeck extends StatefulWidget {
  const ScatteredTimetableDeck({
    super.key,
    required this.entries,
    required this.checkingIn,
  });

  final List<ScatteredSlotEntry> entries;
  final bool checkingIn;

  @override
  State<ScatteredTimetableDeck> createState() => _ScatteredTimetableDeckState();
}

class _ScatteredTimetableDeckState extends State<ScatteredTimetableDeck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _expanded = false;
  bool _frontPressed = false;
  bool _frontHovered = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 540),
      reverseDuration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _toggleDeck() {
    if (widget.entries.length <= 1 && !_expanded) {
      // Single class: still allow toggling details cleanly.
    }
    HapticFeedback.selectionClick();
    setState(() => _expanded = !_expanded);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _ctrl.value = _expanded ? 1.0 : 0.0;
    } else if (_expanded) {
      _ctrl.forward();
    } else {
      _ctrl.reverse();
    }
  }

  List<ScatteredSlotEntry> _prioritize(List<ScatteredSlotEntry> raw) {
    if (raw.length <= 1) return raw;
    var priorityIdx = raw.indexWhere((e) => e.isLive);
    if (priorityIdx == -1) {
      priorityIdx = raw.indexWhere((e) => e.isNextUp);
    }
    if (priorityIdx == -1) {
      // All classes completed -> highlight the most recently completed class.
      priorityIdx = raw.length - 1;
    }
    if (priorityIdx == 0) return raw;
    return <ScatteredSlotEntry>[
      raw[priorityIdx],
      ...raw.sublist(0, priorityIdx),
      ...raw.sublist(priorityIdx + 1),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final ordered = _prioritize(widget.entries);
    if (ordered.isEmpty) return const SizedBox.shrink();

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final front = ordered.first;
    final rest = ordered.sublist(1);
    final tuckedPreviewCount = math.min(rest.length, 3);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            const springCurve = Cubic(0.22, 1.0, 0.36, 1.0);
            final t = springCurve.transform(_ctrl.value);
            final stackPreviewOpacity = (1.0 - (t * 2.1)).clamp(0.0, 1.0);
            final stackBottomPad =
                tuckedPreviewCount * 10.0 * (1.0 - t);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Front prioritized card + tucked layers behind it
                Padding(
                  padding: EdgeInsets.only(bottom: stackBottomPad),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (tuckedPreviewCount > 0 && stackPreviewOpacity > 0.01)
                        for (var layer = tuckedPreviewCount;
                            layer >= 1;
                            layer--)
                          Positioned(
                            left: layer * 7.0,
                            right: layer * 7.0,
                            top: layer * 10.0 * (1.0 - t * 0.4),
                            bottom: -layer * 10.0 * (1.0 - t * 0.4),
                            child: IgnorePointer(
                              child: Opacity(
                                opacity: stackPreviewOpacity *
                                    (1.0 - layer * 0.16).clamp(0.4, 1.0),
                                child: _TuckedCardLayer(layer: layer),
                              ),
                            ),
                          ),
                      Focus(
                        onKeyEvent: (_, event) {
                          if (event is KeyDownEvent &&
                              (event.logicalKey == LogicalKeyboardKey.enter ||
                                  event.logicalKey ==
                                      LogicalKeyboardKey.space)) {
                            _toggleDeck();
                            return KeyEventResult.handled;
                          }
                          return KeyEventResult.ignored;
                        },
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          onEnter: (_) => setState(() => _frontHovered = true),
                          onExit: (_) => setState(() => _frontHovered = false),
                          child: GestureDetector(
                            onTapDown: (_) =>
                                setState(() => _frontPressed = true),
                            onTapCancel: () =>
                                setState(() => _frontPressed = false),
                            onTapUp: (_) =>
                                setState(() => _frontPressed = false),
                            onTap: _toggleDeck,
                            child: AnimatedScale(
                              scale: _frontPressed
                                  ? 0.985
                                  : (_frontHovered ? 1.01 : 1.0),
                              duration: reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 160),
                              curve: Curves.easeOutCubic,
                              child: AttendanceSuccessCard(
                                key: ValueKey<String>(front.slot.id),
                                recordId: front.record?.id,
                                shouldTrigger: front.shouldTriggerSuccess,
                                wrapInCard: false,
                                borderRadius: 22,
                                onMarkSeen: front.onMarkSuccessSeen,
                                onCompleted: front.onSuccessCompleted,
                                child: _DeckSubjectCard(
                                  entry: front,
                                  isFront: true,
                                  isExpandedDeck: _expanded,
                                  expandProgress: t,
                                  remainingCount: rest.length,
                                  checkingIn: widget.checkingIn,
                                  onToggleCollapse: _toggleDeck,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Unfolding vertical list for remaining classes
                if (rest.isNotEmpty)
                  ...List.generate(rest.length, (i) {
                    final item = rest[i];
                    final start = (i * 0.07).clamp(0.0, 0.42);
                    final end = (start + 0.70).clamp(0.0, 1.0);
                    final st = const Cubic(0.22, 1.0, 0.36, 1.0).transform(
                      ((t - start) / (end - start)).clamp(0.0, 1.0),
                    );
                    if (st <= 0.005) return const SizedBox.shrink();

                    return ClipRect(
                      child: Align(
                        alignment: Alignment.topCenter,
                        heightFactor: st,
                        child: Opacity(
                          opacity: st,
                          child: Transform.translate(
                            offset: Offset(0, -18 * (1.0 - st)),
                            child: Transform.scale(
                              scale: 0.94 + (0.06 * st),
                              alignment: Alignment.topCenter,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: AttendanceSuccessCard(
                                  key: ValueKey<String>(item.slot.id),
                                  recordId: item.record?.id,
                                  shouldTrigger: item.shouldTriggerSuccess,
                                  wrapInCard: false,
                                  borderRadius: 20,
                                  onMarkSeen: item.onMarkSuccessSeen,
                                  onCompleted: item.onSuccessCompleted,
                                  child: _DeckSubjectCard(
                                    entry: item,
                                    isFront: false,
                                    isExpandedDeck: true,
                                    expandProgress: st,
                                    remainingCount: 0,
                                    checkingIn: widget.checkingIn,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TuckedCardLayer extends StatelessWidget {
  const _TuckedCardLayer({required this.layer});

  final int layer;

  @override
  Widget build(BuildContext context) {
    final shades = [
      const Color(0xFF1A1D14),
      const Color(0xFF151810),
      const Color(0xFF11130D),
    ];
    final bg = shades[(layer - 1).clamp(0, shades.length - 1)];

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppTheme.lime.withValues(alpha: 0.14 - (layer * 0.03)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.40),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
    );
  }
}

class _DeckSubjectCard extends StatelessWidget {
  const _DeckSubjectCard({
    required this.entry,
    required this.isFront,
    required this.isExpandedDeck,
    required this.expandProgress,
    required this.remainingCount,
    required this.checkingIn,
    this.onToggleCollapse,
  });

  final ScatteredSlotEntry entry;
  final bool isFront;
  final bool isExpandedDeck;
  final double expandProgress;
  final int remainingCount;
  final bool checkingIn;
  final VoidCallback? onToggleCollapse;

  static const Color _warmWhite = Color(0xFFF5F5EE);
  static const Color _mutedOlive = Color(0xFFA5A697);
  static const Color _oliveMain = Color(0xFF4C5222);

  @override
  Widget build(BuildContext context) {
    final highlighted = entry.isLive || entry.isNextUp || isFront;
    final hasCode = entry.subjectCode.trim().isNotEmpty;
    final teacher = entry.slot.teacherName.trim();
    final block = entry.slot.block.trim();
    final room = entry.slot.roomNumber.trim();
    final locationParts = <String>[
      if (block.isNotEmpty) 'Block $block',
      if (room.isNotEmpty) 'Room $room',
    ];
    final locationText = locationParts.join(' • ');
    final rec = entry.record;

    final radius = isFront ? 22.0 : 20.0;
    final nowMins = minutesSinceMidnight(DateTime.now());
    final slotDuration = (entry.slot.endMinutes - entry.slot.startMinutes)
        .clamp(1, 1440);
    final elapsedMins = (nowMins - entry.slot.startMinutes)
        .clamp(0, slotDuration);
    final remainingMins = (entry.slot.endMinutes - nowMins).clamp(0, 1440);
    final liveFraction = elapsedMins / slotDuration;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: highlighted ? 0.50 : 0.32),
            blurRadius: highlighted ? 22 : 12,
            offset: Offset(0, highlighted ? 10 : 4),
          ),
          if (highlighted)
            BoxShadow(
              color: AppTheme.lime.withValues(alpha: 0.08),
              blurRadius: 18,
              spreadRadius: -4,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: highlighted
                    ? [
                        const Color(0xFF2B311E).withValues(alpha: 0.86),
                        const Color(0xFF151811).withValues(alpha: 0.90),
                      ]
                    : [
                        const Color(0xFF1E2118).withValues(alpha: 0.84),
                        const Color(0xFF12140F).withValues(alpha: 0.90),
                      ],
              ),
              border: Border.all(
                color: highlighted
                    ? AppTheme.lime.withValues(alpha: isFront ? 0.45 : 0.30)
                    : AppTheme.lime.withValues(alpha: 0.12),
                width: highlighted ? 1.2 : 1.0,
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 18,
                  right: 18,
                  height: 1,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            AppTheme.lime.withValues(
                              alpha: highlighted ? 0.42 : 0.20,
                            ),
                            Colors.white.withValues(alpha: 0.14),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
              Container(
                width: highlighted ? 4.5 : 3.0,
                color: highlighted
                    ? AppTheme.lime
                    : _oliveMain.withValues(alpha: 0.7),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(isFront ? 18 : 15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          if (entry.isLive)
                            const _MicroBadge(
                              label: 'LIVE NOW',
                              bg: AppTheme.lime,
                              fg: AppTheme.obsidian,
                            )
                          else if (entry.isNextUp)
                            _MicroBadge(
                              label: 'NEXT UP',
                              bg: AppTheme.lime.withValues(alpha: 0.16),
                              fg: AppTheme.lime,
                              borderColor: AppTheme.lime.withValues(alpha: 0.4),
                            )
                          else if (isFront)
                            _MicroBadge(
                              label: 'LATEST',
                              bg: Colors.white.withValues(alpha: 0.08),
                              fg: _warmWhite,
                              borderColor: AppTheme.borderDark,
                            ),
                          if (hasCode) ...[
                            if (entry.isLive || entry.isNextUp || isFront)
                              const SizedBox(width: 6),
                            Flexible(
                              child: _MicroBadge(
                                label: entry.subjectCode.trim().toUpperCase(),
                                bg: Colors.white.withValues(alpha: 0.06),
                                fg: _mutedOlive,
                                borderColor: AppTheme.borderDark,
                              ),
                            ),
                          ],
                          const Spacer(),
                          _StatusPill(status: entry.status, record: rec),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        entry.subjectName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _warmWhite,
                          fontSize: isFront ? 18 : 15.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.history_rounded,
                            size: 14,
                            color: _mutedOlive,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            entry.slot.formattedTimeRange,
                            style: const TextStyle(
                              color: _mutedOlive,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          if (locationText.isNotEmpty) ...[
                            const Text(
                              '  •  ',
                              style: TextStyle(color: _mutedOlive),
                            ),
                            Expanded(
                              child: Text(
                                locationText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _mutedOlive,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (teacher.isNotEmpty && (!isFront || isExpandedDeck)) ...[
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(
                              Icons.person_outline,
                              size: 14,
                              color: AppTheme.lime.withValues(alpha: 0.8),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                teacher,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _warmWhite,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (entry.isLive) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: PresentMeProgressBar(
                                value: liveFraction,
                                height: 7,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '$remainingMins min left',
                              style: const TextStyle(
                                color: AppTheme.lime,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ],
                      // Actions visible when expanded (or single-card expanded)
                      if (isExpandedDeck || !isFront) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (rec != null)
                              FilledButton.tonalIcon(
                                onPressed: entry.onShowProof,
                                icon: const Icon(
                                  Icons.verified_outlined,
                                  size: 17,
                                ),
                                label: const Text('Show proof'),
                              ),
                            if (!entry.isFutureDay &&
                                entry.status != SlotStatus.present &&
                                entry.status != SlotStatus.cancelled)
                              FilledButton.icon(
                                onPressed: checkingIn ? null : entry.onCheckIn,
                                icon: const Icon(Icons.my_location, size: 17),
                                label: const Text('Check in now'),
                              ),
                            PopupMenuButton<TimetableManualAction>(
                              onSelected: entry.onManualAction,
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: TimetableManualAction.present,
                                  child: Text('I was there (MANUAL)'),
                                ),
                                const PopupMenuItem(
                                  value: TimetableManualAction.absent,
                                  child: Text('I was absent (MANUAL)'),
                                ),
                                const PopupMenuItem(
                                  value: TimetableManualAction.cancelled,
                                  child: Text('Class cancelled (MANUAL)'),
                                ),
                                if (rec != null)
                                  const PopupMenuItem(
                                    value: TimetableManualAction.revert,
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
                      // 1-tap Check in now directly on the collapsed front card
                      if (isFront &&
                          !isExpandedDeck &&
                          !entry.isFutureDay &&
                          entry.status != SlotStatus.present &&
                          entry.status != SlotStatus.cancelled) ...[
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: checkingIn ? null : entry.onCheckIn,
                          icon: const Icon(Icons.my_location, size: 17),
                          label: const Text('Check in now'),
                        ),
                      ],
                      // Front card hint footer ("4 more classes" / "Tap to collapse")
                      if (isFront && remainingCount > 0) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.lime.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: AppTheme.lime.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Text(
                                isExpandedDeck
                                    ? 'Tap card to collapse'
                                    : '$remainingCount more ${remainingCount == 1 ? 'class' : 'classes'} • Tap to unfold',
                                style: const TextStyle(
                                  color: AppTheme.lime,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Spacer(),
                            AnimatedRotation(
                              turns: isExpandedDeck ? 0.25 : 0.0,
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              child: const Icon(
                                Icons.chevron_right,
                                size: 18,
                                color: AppTheme.lime,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        ],
      ),
    ),
    ),
    ),
    );
  }
}

class _MicroBadge extends StatelessWidget {
  const _MicroBadge({
    required this.label,
    required this.bg,
    required this.fg,
    this.borderColor,
  });

  final String label;
  final Color bg;
  final Color fg;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: fg,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status, this.record});

  final SlotStatus status;
  final ProofRecord? record;

  @override
  Widget build(BuildContext context) {
    final (Color color, String label) = switch (status) {
      SlotStatus.upcoming => (const Color(0xFFA5A697), 'Upcoming'),
      SlotStatus.inProgress => (AppTheme.lime, 'Live'),
      SlotStatus.present => (
        const Color(0xFF7BE495),
        record?.source == ProofSource.manual ? 'Present (M)' : 'Present',
      ),
      SlotStatus.absentNoProof => (
        const Color(0xFFFF6B6B),
        record?.source == ProofSource.manual ? 'Absent (M)' : 'Absent',
      ),
      SlotStatus.cancelled => (const Color(0xFF8C9088), 'Cancelled'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
