import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Reusable Pixlpin-inspired animated pill progress bar adapted to PresentMe's
/// dark olive, lime, and warm-white visual identity.
class PresentMeProgressBar extends StatefulWidget {
  const PresentMeProgressBar({
    super.key,
    required this.value,
    this.targetFraction,
    this.isWarning = false,
    this.height = 10,
    this.animateContour = true,
  });

  /// Progress fraction in `[0.0, 1.0]`.
  final double value;

  /// Optional threshold marker in `[0.0, 1.0]` (e.g. `0.75` for 75% target).
  final double? targetFraction;

  /// Switches accent from lime-green to warm coral when below threshold.
  final bool isWarning;

  final double height;
  final bool animateContour;

  @override
  State<PresentMeProgressBar> createState() => _PresentMeProgressBarState();
}

class _PresentMeProgressBarState extends State<PresentMeProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerCtrl;

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncShimmer();
  }

  @override
  void didUpdateWidget(covariant PresentMeProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncShimmer();
  }

  void _syncShimmer() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.animateContour && widget.value > 0 && !reduce) {
      if (!_shimmerCtrl.isAnimating) _shimmerCtrl.repeat();
    } else {
      _shimmerCtrl.stop();
    }
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final clamped = widget.value.clamp(0.0, 1.0);
    final accent = widget.isWarning ? const Color(0xFFFF6B6B) : AppTheme.lime;
    final accentDeep =
        widget.isWarning ? const Color(0xFF9E3A3A) : const Color(0xFF5D6824);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: clamped),
      duration: reduce ? Duration.zero : const Duration(milliseconds: 520),
      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
      builder: (context, progress, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final trackW = constraints.maxWidth;
            final fillW = (trackW * progress).clamp(0.0, trackW);

            return Container(
              height: widget.height,
              decoration: BoxDecoration(
                color: const Color(0xFF12140E),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppTheme.borderDark.withValues(alpha: 0.9),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Stack(
                  children: [
                    if (fillW > 0)
                      AnimatedBuilder(
                        animation: _shimmerCtrl,
                        builder: (context, _) {
                          final sweep = _shimmerCtrl.value;
                          return Container(
                            width: fillW,
                            height: widget.height,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              gradient: LinearGradient(
                                colors: [accentDeep, accent],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: accent.withValues(alpha: 0.25),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: (!reduce && widget.animateContour)
                                ? Align(
                                    alignment: Alignment(-1.4 + (sweep * 2.8), 0),
                                    child: Container(
                                      width: (fillW * 0.35).clamp(16.0, 48.0),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.transparent,
                                            Colors.white.withValues(alpha: 0.28),
                                            Colors.transparent,
                                          ],
                                        ),
                                      ),
                                    ),
                                  )
                                : null,
                          );
                        },
                      ),
                    if (widget.targetFraction != null)
                      Positioned(
                        left: (trackW * widget.targetFraction!.clamp(0.0, 1.0)) -
                            1,
                        top: 1,
                        bottom: 1,
                        child: Container(
                          width: 2,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5EE).withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Pixlpin-inspired dark glass task progress pill for Setup readiness & real
/// Gemini AI timetable screenshot extraction lifecycle.
class PresentMeTaskProgressPill extends StatefulWidget {
  const PresentMeTaskProgressPill({
    super.key,
    required this.title,
    required this.subtitle,
    this.progress,
    this.isActive = false,
    this.isComplete = false,
    this.isError = false,
    this.trailingLabel,
  });

  final String title;
  final String subtitle;

  /// Determinate `[0.0, 1.0]` progress. When `null` and [isActive] is true,
  /// renders an authentic indeterminate contour sweep (never fabricated %).
  final double? progress;

  final bool isActive;
  final bool isComplete;
  final bool isError;
  final String? trailingLabel;

  @override
  State<PresentMeTaskProgressPill> createState() =>
      _PresentMeTaskProgressPillState();
}

class _PresentMeTaskProgressPillState extends State<PresentMeTaskProgressPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant PresentMeTaskProgressPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.isActive && !reduce) {
      if (!_pulseCtrl.isAnimating) _pulseCtrl.repeat(reverse: true);
    } else {
      _pulseCtrl.stop();
      _pulseCtrl.value = 0.0;
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.isError
        ? const Color(0xFFFF6B6B)
        : (widget.isComplete ? const Color(0xFF7BE495) : AppTheme.lime);

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF23281A).withValues(alpha: 0.88),
                const Color(0xFF141610).withValues(alpha: 0.92),
              ],
            ),
            border: Border.all(
              color: widget.isActive || widget.isComplete
                  ? accent.withValues(alpha: 0.34)
                  : AppTheme.borderDark,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.36),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  AnimatedBuilder(
                    animation: _pulseCtrl,
                    builder: (context, _) {
                      final glow = widget.isActive
                          ? 0.35 + (0.65 * _pulseCtrl.value)
                          : 0.9;
                      return Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent.withValues(alpha: glow),
                          boxShadow: widget.isActive
                              ? [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.45 * glow),
                                    blurRadius: 8,
                                  ),
                                ]
                              : null,
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        color: Color(0xFFF5F5EE),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (widget.trailingLabel != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: accent.withValues(alpha: 0.30)),
                      ),
                      child: Text(
                        widget.trailingLabel!,
                        style: TextStyle(
                          color: accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                widget.subtitle,
                style: const TextStyle(
                  color: Color(0xFFA5A697),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 10),
              if (widget.progress != null)
                PresentMeProgressBar(
                  value: widget.progress!,
                  isWarning: widget.isError,
                  height: 8,
                  animateContour: widget.isActive || !widget.isComplete,
                )
              else if (widget.isActive)
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 7,
                    backgroundColor: const Color(0xFF12140E),
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
