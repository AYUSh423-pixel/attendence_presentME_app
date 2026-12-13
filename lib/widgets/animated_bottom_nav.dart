import 'dart:async';
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class AnimatedBottomNavItem {
  const AnimatedBottomNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Apple-inspired floating glass navigation dock in PresentMe's olive & lime
/// palette. Starts collapsed (5 icons only) and smoothly expands horizontally
/// on tap/click to reveal labels, hover states, and active-pill transitions.
class AnimatedBottomNav extends StatefulWidget {
  const AnimatedBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.items = defaultItems,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<AnimatedBottomNavItem> items;

  static const Color _oliveMain = Color(0xFF4C5222);
  static const Color _oliveDark = Color(0xFF2B2E1B);
  static const Color _glassDark = Color(0xFF171912);
  static const Color _mutedText = Color(0xFFA5A697);
  static const Color _offWhite = Color(0xFFF5F5EE);

  static const List<AnimatedBottomNavItem> defaultItems = [
    AnimatedBottomNavItem(
      icon: Icons.calendar_today_outlined,
      selectedIcon: Icons.calendar_today_rounded,
      label: 'Today',
    ),
    AnimatedBottomNavItem(
      icon: Icons.history_outlined,
      selectedIcon: Icons.history_rounded,
      label: 'History',
    ),
    AnimatedBottomNavItem(
      icon: Icons.bar_chart_outlined,
      selectedIcon: Icons.bar_chart_rounded,
      label: 'Stats',
    ),
    AnimatedBottomNavItem(
      icon: Icons.description_outlined,
      selectedIcon: Icons.description_rounded,
      label: 'Report',
    ),
    AnimatedBottomNavItem(
      icon: Icons.tune_outlined,
      selectedIcon: Icons.tune_rounded,
      label: 'Setup',
    ),
  ];

  @override
  State<AnimatedBottomNav> createState() => _AnimatedBottomNavState();
}

class _AnimatedBottomNavState extends State<AnimatedBottomNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _expandCtrl;
  bool _expanded = false;
  int? _hoveredIndex;
  Timer? _collapseTimer;

  @override
  void initState() {
    super.initState();
    _expandCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      reverseDuration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _collapseTimer?.cancel();
    _expandCtrl.dispose();
    super.dispose();
  }

  void _expand() {
    _collapseTimer?.cancel();
    if (_expanded) return;
    setState(() => _expanded = true);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _expandCtrl.value = 1.0;
    } else {
      _expandCtrl.forward();
    }
  }

  void _collapse() {
    _collapseTimer?.cancel();
    if (!_expanded && _hoveredIndex == null) return;
    setState(() {
      _expanded = false;
      _hoveredIndex = null;
    });
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _expandCtrl.value = 0.0;
    } else {
      _expandCtrl.reverse();
    }
  }

  void _scheduleCollapse() {
    _collapseTimer?.cancel();
    _collapseTimer = Timer(const Duration(milliseconds: 480), _collapse);
  }

  void _handleItemTap(int index) {
    _collapseTimer?.cancel();
    if (!_expanded) {
      _expand();
      return;
    }
    widget.onDestinationSelected(index);
    // On touch/click after selecting, keep brief feedback then collapse smoothly
    // unless hovered on desktop.
    if (_hoveredIndex == null) {
      _collapseTimer = Timer(const Duration(milliseconds: 220), _collapse);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final count = widget.items.length;
    final safeIndex = widget.selectedIndex.clamp(0, count - 1);
    final pillDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 320);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
        child: LayoutBuilder(
          builder: (context, viewport) {
            final maxAvail = viewport.maxWidth;
            final collapsedWidth = (maxAvail < 270 ? maxAvail : 256.0);
            final expandedWidth = maxAvail.clamp(collapsedWidth, 500.0);

            return Center(
              heightFactor: 1,
              child: TapRegion(
                onTapOutside: (_) => _collapse(),
                child: MouseRegion(
                  onEnter: (_) => _collapseTimer?.cancel(),
                  onExit: (_) {
                    if (mounted) setState(() => _hoveredIndex = null);
                    if (_expanded) _scheduleCollapse();
                  },
                  child: AnimatedBuilder(
                    animation: _expandCtrl,
                    builder: (context, _) {
                      final t = Curves.easeOutCubic.transform(
                        _expandCtrl.value,
                      );
                      final width = lerpDouble(
                        collapsedWidth,
                        expandedWidth,
                        t,
                      )!;
                      final height = lerpDouble(56, 66, t)!;
                      final labelT = ((t - 0.25) / 0.75).clamp(0.0, 1.0);

                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (!_expanded) {
                            _expand();
                          }
                        },
                        child: Container(
                          width: width,
                          height: height,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.50),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                              BoxShadow(
                                color: AnimatedBottomNav._oliveMain
                                    .withValues(alpha: 0.16),
                                blurRadius: 16,
                                spreadRadius: -2,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(
                                sigmaX: 22,
                                sigmaY: 22,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      AnimatedBottomNav._oliveDark
                                          .withValues(alpha: 0.84),
                                      AnimatedBottomNav._glassDark
                                          .withValues(alpha: 0.88),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: AppTheme.lime.withValues(
                                      alpha: _expanded ? 0.22 : 0.15,
                                    ),
                                    width: 1,
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    // Subtle upper-edge glass reflection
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
                                                  alpha: 0.28,
                                                ),
                                                Colors.white.withValues(
                                                  alpha: 0.16,
                                                ),
                                                Colors.transparent,
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Sliding active olive/lime capsule
                                    LayoutBuilder(
                                      builder: (context, inner) {
                                        final slotW = inner.maxWidth / count;
                                        return Stack(
                                          children: [
                                            AnimatedPositioned(
                                              duration: pillDuration,
                                              curve: Curves.easeOutCubic,
                                              left: safeIndex * slotW,
                                              top: 0,
                                              bottom: 0,
                                              width: slotW,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topLeft,
                                                    end: Alignment.bottomRight,
                                                    colors: [
                                                      AnimatedBottomNav
                                                          ._oliveMain
                                                          .withValues(
                                                            alpha: 0.65,
                                                          ),
                                                      AppTheme.lime.withValues(
                                                        alpha: 0.16,
                                                      ),
                                                    ],
                                                  ),
                                                  border: Border.all(
                                                    color: AppTheme.lime
                                                        .withValues(
                                                          alpha: 0.30,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Row(
                                              children: List.generate(count, (
                                                i,
                                              ) {
                                                return Expanded(
                                                  child: _DockItem(
                                                    item: widget.items[i],
                                                    selected: i == safeIndex,
                                                    hovered:
                                                        _expanded &&
                                                        _hoveredIndex == i,
                                                    expanded: _expanded,
                                                    labelProgress: labelT,
                                                    reduceMotion: reduceMotion,
                                                    onHoverChanged: (hovering) {
                                                      if (!_expanded) return;
                                                      setState(() {
                                                        _hoveredIndex =
                                                            hovering ? i : null;
                                                      });
                                                    },
                                                    onTap: () =>
                                                        _handleItemTap(i),
                                                  ),
                                                );
                                              }),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.item,
    required this.selected,
    required this.hovered,
    required this.expanded,
    required this.labelProgress,
    required this.reduceMotion,
    required this.onHoverChanged,
    required this.onTap,
  });

  final AnimatedBottomNavItem item;
  final bool selected;
  final bool hovered;
  final bool expanded;
  final double labelProgress;
  final bool reduceMotion;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hoverDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    final iconColor = selected
        ? AppTheme.lime
        : (hovered
              ? AnimatedBottomNav._offWhite
              : AnimatedBottomNav._mutedText);

    final labelColor = selected
        ? AppTheme.lime
        : (hovered
              ? AnimatedBottomNav._offWhite
              : AnimatedBottomNav._mutedText);

    final scale = hovered
        ? 1.14
        : (selected ? 1.06 : 1.0);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: Semantics(
        button: true,
        selected: selected,
        label: item.label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            splashColor: AppTheme.lime.withValues(alpha: 0.14),
            highlightColor: AppTheme.lime.withValues(alpha: 0.06),
            onTap: onTap,
            child: AnimatedContainer(
              duration: hoverDuration,
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: (hovered && !selected)
                    ? AppTheme.lime.withValues(alpha: 0.09)
                    : Colors.transparent,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedScale(
                      scale: scale,
                      duration: hoverDuration,
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        selected ? item.selectedIcon : item.icon,
                        size: 20,
                        color: iconColor,
                      ),
                    ),
                    if (labelProgress > 0.01)
                      ClipRect(
                        child: Align(
                          alignment: Alignment.topCenter,
                          heightFactor: labelProgress,
                          child: Opacity(
                            opacity: labelProgress,
                            child: Transform.translate(
                              offset: Offset(0, 4 * (1 - labelProgress)),
                              child: Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    height: 1.1,
                                    fontWeight: (selected || hovered)
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: labelColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
