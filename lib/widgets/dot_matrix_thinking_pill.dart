import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Dark capsule pill with an animated 7x7 LED dot-matrix on the left and a
/// sweeping character-highlight shimmer across the label on the right.
class DotMatrixThinkingPill extends StatefulWidget {
  const DotMatrixThinkingPill({
    super.key,
    this.label = 'Analyzing timetable',
  });

  final String label;

  @override
  State<DotMatrixThinkingPill> createState() => _DotMatrixThinkingPillState();
}

class _DotMatrixThinkingPillState extends State<DotMatrixThinkingPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _ctrl.stop();
      _ctrl.value = 0.45;
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return RepaintBoundary(
      child: Center(
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 20, 10),
          decoration: BoxDecoration(
            color: const Color(0xFF111214),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.12),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.42),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 34,
                height: 34,
                child: CustomPaint(
                  painter: _DotMatrixPainter(
                    anim: _ctrl,
                    reducedMotion: reduce,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              AnimatedBuilder(
                animation: _ctrl,
                builder: (context, child) {
                  final sweep = reduce ? 0.5 : _ctrl.value;
                  final center = -0.3 + sweep * 1.6;
                  return ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) {
                      return LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        stops: [
                          (center - 0.25).clamp(0.0, 1.0),
                          center.clamp(0.0, 1.0),
                          (center + 0.25).clamp(0.0, 1.0),
                        ],
                        colors: const [
                          Color(0xFF7E8088),
                          Colors.white,
                          Color(0xFF7E8088),
                        ],
                      ).createShader(bounds);
                    },
                    child: child,
                  );
                },
                child: Text(
                  widget.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DotMatrixPainter extends CustomPainter {
  _DotMatrixPainter({required this.anim, required this.reducedMotion})
      : super(repaint: anim);

  final Animation<double> anim;
  final bool reducedMotion;

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 7;
    final cell = size.width / grid;
    final t = reducedMotion ? 0.45 : anim.value;
    final rad = t * math.pi * 2.0;

    for (var row = 0; row < grid; row++) {
      for (var col = 0; col < grid; col++) {
        final nx = (col - 3) / 3.0;
        final ny = (row - 3) / 3.0;
        final dist = math.sqrt(nx * nx + ny * ny);
        final wave1 = math.sin(dist * 3.8 - rad * 2.0);
        final wave2 = math.sin((col + row) * 0.85 + rad);
        final intensity = ((wave1 * 0.65 + wave2 * 0.35) + 1.0) * 0.5;

        final center = Offset((col + 0.5) * cell, (row + 0.5) * cell);
        final dotR = cell * (0.18 + intensity * 0.14);

        final color = intensity > 0.78
            ? Color.lerp(AppTheme.lime, Colors.white, (intensity - 0.78) / 0.22)!
            : AppTheme.lime.withValues(alpha: 0.12 + intensity * 0.72);

        if (intensity > 0.65) {
          canvas.drawCircle(
            center,
            dotR * 1.9,
            Paint()..color = AppTheme.lime.withValues(alpha: 0.16 * intensity),
          );
        }

        canvas.drawCircle(center, dotR, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotMatrixPainter old) =>
      old.reducedMotion != reducedMotion;
}
