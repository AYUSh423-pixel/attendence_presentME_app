import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Wraps an existing rectangular attendance [Card] and plays a one-time
/// 5-stage confirmation sequence ONLY when [shouldTrigger] becomes true
/// (class officially ended + backend/record confirmed PRESENT + not yet seen).
class AttendanceSuccessCard extends StatefulWidget {
  const AttendanceSuccessCard({
    super.key,
    required this.recordId,
    required this.shouldTrigger,
    required this.onMarkSeen,
    required this.child,
    this.onCompleted,
    this.wrapInCard = true,
    this.borderRadius = 20,
  });

  final String? recordId;
  final bool shouldTrigger;
  final VoidCallback onMarkSeen;
  final VoidCallback? onCompleted;
  final Widget child;
  final bool wrapInCard;
  final double borderRadius;

  @override
  State<AttendanceSuccessCard> createState() => _AttendanceSuccessCardState();
}

class _AttendanceSuccessCardState extends State<AttendanceSuccessCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _started = false;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2250),
    )..addStatusListener(_handleStatus);

    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeStart());
  }

  @override
  void didUpdateWidget(covariant AttendanceSuccessCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.recordId != widget.recordId) {
      _started = false;
      _completed = false;
      _ctrl.reset();
    }
    if (widget.shouldTrigger && !_started && !_completed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeStart());
    }
  }

  void _maybeStart() {
    if (!mounted || _started || _completed || !widget.shouldTrigger) return;
    _started = true;
    widget.onMarkSeen();

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _ctrl.value = 0.72;
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        if (!mounted || _completed) return;
        _completed = true;
        widget.onCompleted?.call();
      });
      return;
    }

    _ctrl.forward(from: 0);
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_completed) {
      _completed = true;
      if (mounted) {
        widget.onCompleted?.call();
      }
    }
  }

  @override
  void dispose() {
    _ctrl.removeStatusListener(_handleStatus);
    _ctrl.dispose();
    super.dispose();
  }

  Widget _surface(Widget? child) {
    if (widget.wrapInCard) {
      return Card(clipBehavior: Clip.antiAlias, child: child);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_started && !widget.shouldTrigger) {
      return widget.wrapInCard ? Card(child: widget.child) : widget.child;
    }

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final t = _ctrl.value;
        if (!_started || t == 0) {
          return widget.wrapInCard ? Card(child: child) : (child ?? const SizedBox.shrink());
        }

        // Stage 2: Smooth black fill expansion (0.00 -> 0.26)
        final fillProgress = Curves.easeInOutCubic.transform(
          (t / 0.26).clamp(0.0, 1.0),
        );

        // Stage 3: White checkmark pop (0.25 -> 0.46)
        final checkRaw = ((t - 0.25) / 0.21).clamp(0.0, 1.0);
        final checkDraw = Curves.easeOutCubic.transform(checkRaw);
        final checkScale = lerpDouble(
          0.78,
          1.0,
          Curves.easeOutBack.transform(checkRaw),
        )!;
        final checkOpacity = (checkRaw * 2.2).clamp(0.0, 1.0);

        // Stage 4: Confirmation typography (0.40 -> 0.58)
        final textRaw = ((t - 0.40) / 0.18).clamp(0.0, 1.0);
        final textProgress = Curves.easeOutCubic.transform(textRaw);

        // Stage 5: Smooth fade + subtle shrink before History transition (0.84 -> 1.00)
        final exitRaw = ((t - 0.84) / 0.16).clamp(0.0, 1.0);
        final exitCurve = Curves.easeInOutCubic.transform(exitRaw);
        final cardOpacity = 1.0 - exitCurve;
        final cardScale = lerpDouble(1.0, 0.95, exitCurve)!;

        return Opacity(
          opacity: cardOpacity,
          child: Transform.scale(
            scale: cardScale,
            child: _surface(
              Stack(
                children: [
                  // Stage 1: Original rectangular card preserves exact dimensions
                  Opacity(
                    opacity: (1.0 - (fillProgress * 1.15)).clamp(0.0, 1.0),
                    child: child,
                  ),
                  // Stage 2: Expanding deep black fill inside card bounds
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _BlackFillPainter(progress: fillProgress),
                      ),
                    ),
                  ),
                  // Stage 3 & 4: Crisp white checkmark + Confirmation text
                  if (checkOpacity > 0)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Opacity(
                                  opacity: checkOpacity,
                                  child: Transform.scale(
                                    scale: checkScale,
                                    child: Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.22,
                                          ),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: CustomPaint(
                                        painter: _CheckmarkPainter(
                                          progress: checkDraw,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Opacity(
                                  opacity: textProgress,
                                  child: Transform.translate(
                                    offset: Offset(0, 8 * (1 - textProgress)),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text(
                                          'Attendance Confirmed',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'You were marked present.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.68,
                                            ),
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ],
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
                ],
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _BlackFillPainter extends CustomPainter {
  const _BlackFillPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final paint = Paint()..color = const Color(0xFF000000);

    if (progress >= 0.999) {
      canvas.drawRect(Offset.zero & size, paint);
      return;
    }

    // Smooth radial expansion from center-bottom to fill the entire rectangle.
    final center = Offset(size.width * 0.5, size.height * 0.58);
    final maxRadius =
        (Offset(size.width, size.height) - Offset.zero).distance * 0.78;
    canvas.drawCircle(center, maxRadius * progress, paint);
  }

  @override
  bool shouldRepaint(covariant _BlackFillPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _CheckmarkPainter extends CustomPainter {
  const _CheckmarkPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final p1 = Offset(size.width * 0.27, size.height * 0.52);
    final p2 = Offset(size.width * 0.44, size.height * 0.68);
    final p3 = Offset(size.width * 0.74, size.height * 0.35);

    final path = Path()..moveTo(p1.dx, p1.dy);
    if (progress < 0.42) {
      final seg = (progress / 0.42).clamp(0.0, 1.0);
      path.lineTo(
        lerpDouble(p1.dx, p2.dx, seg)!,
        lerpDouble(p1.dy, p2.dy, seg)!,
      );
    } else {
      path.lineTo(p2.dx, p2.dy);
      final seg = ((progress - 0.42) / 0.58).clamp(0.0, 1.0);
      path.lineTo(
        lerpDouble(p2.dx, p3.dx, seg)!,
        lerpDouble(p2.dy, p3.dy, seg)!,
      );
    }

    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CheckmarkPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
