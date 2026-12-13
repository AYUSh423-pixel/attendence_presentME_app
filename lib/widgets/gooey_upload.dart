import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

enum GooeyUploadStage {
  idle,
  compressing, // 0 - 20%
  analyzing, // 20 - 90%
  saving, // 90 - 100%
  success, // 100% -> green flood -> checkmark -> Uploaded -> X classes found
  error,
}

/// Reusable 60fps gooey-pill upload & AI analysis indicator.
///
/// Matches the light `#EEEDE9` / white-bordered pill & `#0F8A4B` green flood
/// aesthetic even on dark screens, with a single continuous Bézier rubber
/// bulge/pinch outline, floating percentage, bubbles, and reduced-motion fallback.
class GooeyUpload extends StatefulWidget {
  const GooeyUpload({
    super.key,
    required this.stage,
    required this.progress,
    this.fileName,
    this.thumbnailBytes,
    this.classesFound,
    this.errorMessage,
    this.onTapUpload,
    this.onRetry,
    this.onCancel,
  });

  final GooeyUploadStage stage;

  /// Progress in `0.0 .. 100.0`.
  final double progress;

  final String? fileName;
  final Uint8List? thumbnailBytes;
  final int? classesFound;
  final String? errorMessage;
  final VoidCallback? onTapUpload;
  final VoidCallback? onRetry;
  final VoidCallback? onCancel;

  @override
  State<GooeyUpload> createState() => _GooeyUploadState();
}

class _GooeyUploadState extends State<GooeyUpload>
    with TickerProviderStateMixin {
  late final AnimationController _wobbleCtrl;
  late final AnimationController _successCtrl;
  late final AnimationController _progressCtrl;

  double _fromProgress = 0;
  double _toProgress = 0;
  bool _showClassesSummary = false;

  static const Color _pillFill = Color(0xFFEEEDE9);
  static const Color _greenFill = Color(0xFF0F8A4B);
  static const Color _bubbleGreen = Color(0xFF6CD49B);

  @override
  void initState() {
    super.initState();
    _fromProgress = widget.progress.clamp(0.0, 100.0);
    _toProgress = _fromProgress;

    _wobbleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _successCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      value: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncControllers();
  }

  @override
  void didUpdateWidget(covariant GooeyUpload oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.progress.clamp(0.0, 100.0);
    if ((next - _toProgress).abs() > 0.05) {
      _fromProgress = _currentProgress();
      _toProgress = next;
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (reduce) {
        _progressCtrl.value = 1.0;
      } else {
        _progressCtrl.forward(from: 0.0);
      }
    }

    if (oldWidget.stage != widget.stage) {
      if (widget.stage == GooeyUploadStage.success) {
        _showClassesSummary = false;
        _successCtrl.forward(from: 0.0);
        Future<void>.delayed(const Duration(milliseconds: 2000), () {
          if (mounted && widget.stage == GooeyUploadStage.success) {
            setState(() => _showClassesSummary = true);
          }
        });
      } else {
        _showClassesSummary = false;
        _successCtrl.reset();
      }
    }
    _syncControllers();
  }

  void _syncControllers() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final active = widget.stage == GooeyUploadStage.compressing ||
        widget.stage == GooeyUploadStage.analyzing ||
        widget.stage == GooeyUploadStage.saving;
    if (active && !reduce) {
      if (!_wobbleCtrl.isAnimating) _wobbleCtrl.repeat();
    } else if (_wobbleCtrl.isAnimating) {
      _wobbleCtrl.stop();
    }
  }

  double _currentProgress() {
    final t = Curves.easeOutCubic.transform(_progressCtrl.value);
    return lerpDouble(_fromProgress, _toProgress, t) ?? _toProgress;
  }

  @override
  void dispose() {
    _wobbleCtrl.dispose();
    _successCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  bool get _isBusy =>
      widget.stage == GooeyUploadStage.compressing ||
      widget.stage == GooeyUploadStage.analyzing ||
      widget.stage == GooeyUploadStage.saving ||
      widget.stage == GooeyUploadStage.success;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (reduce && _isBusy && widget.stage != GooeyUploadStage.success) {
      return _buildReducedMotionBar();
    }

    if (widget.stage == GooeyUploadStage.error) {
      return _buildErrorPill();
    }

    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxW = constraints.maxWidth.clamp(220.0, 380.0);

          return Center(
            child: AnimatedBuilder(
              animation: Listenable.merge([
                _wobbleCtrl,
                _progressCtrl,
                _successCtrl,
              ]),
              builder: (context, _) {
                final pct = _currentProgress().clamp(0.0, 100.0);
                final s = Curves.easeInOutCubic.transform(_successCtrl.value);
                final shrinkT = widget.stage == GooeyUploadStage.success
                    ? ((s - 0.45) / 0.55).clamp(0.0, 1.0)
                    : 0.0;
                final pillW = lerpDouble(maxW, 178.0, shrinkT)!;
                const pillH = 60.0;
                final fileXFraction = (pct / 100.0).clamp(0.08, 0.90);
                final fileCenterX = pillW * fileXFraction;

                final pctColor = pct >= 100
                    ? _greenFill
                    : (pct >= 70
                          ? const Color(0xFFD98218)
                          : const Color(0xFF7B7B82));

                final isActiveProgress =
                    widget.stage == GooeyUploadStage.compressing ||
                    widget.stage == GooeyUploadStage.analyzing ||
                    widget.stage == GooeyUploadStage.saving;

                return SizedBox(
                  width: maxW,
                  height: 112,
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      // Floating percentage above sliding file
                      if (isActiveProgress ||
                          (widget.stage == GooeyUploadStage.success &&
                              s < 0.25))
                        Positioned(
                          top: 2,
                          left: ((maxW - pillW) / 2 + fileCenterX - 24)
                              .clamp(4.0, maxW - 52.0),
                          child: Opacity(
                            opacity: widget.stage == GooeyUploadStage.success
                                ? (1.0 - s * 4.0).clamp(0.0, 1.0)
                                : 1.0,
                            child: Text(
                              '${pct.round()}%',
                              style: TextStyle(
                                color: pctColor,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),

                      // Main gooey pill
                      Positioned(
                        top: 24,
                        width: pillW,
                        height: pillH,
                        child: GestureDetector(
                          onTap: _isBusy ? null : widget.onTapUpload,
                          child: CustomPaint(
                            painter: _GooeyPillPainter(
                              stage: widget.stage,
                              progress: pct,
                              wobblePhase: _wobbleCtrl.value * math.pi * 2,
                              successProgress: s,
                              fileCenterX: fileCenterX,
                            ),
                            child: _buildPillContent(
                              pillW: pillW,
                              pillH: pillH,
                              fileCenterX: fileCenterX,
                              successProgress: s,
                            ),
                          ),
                        ),
                      ),

                      // Popping green bubbles on top-right during success
                      if (widget.stage == GooeyUploadStage.success && s > 0.55)
                        ..._buildSuccessBubbles(
                          centerX: maxW / 2 + pillW / 2 - 14,
                          t: ((s - 0.55) / 0.45).clamp(0.0, 1.0),
                        ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildPillContent({
    required double pillW,
    required double pillH,
    required double fileCenterX,
    required double successProgress,
  }) {
    if (widget.stage == GooeyUploadStage.idle) {
      return Row(
        children: [
          SizedBox(
            width: 62,
            height: pillH,
            child: const Center(
              child: CustomPaint(
                size: Size(22, 22),
                painter: _CloudUploadIconPainter(color: Color(0xFF1F2024)),
              ),
            ),
          ),
          Container(
            width: 1,
            height: 30,
            color: const Color(0xFFD6D4CE),
          ),
          const Expanded(
            child: Center(
              child: Text(
                'Upload timetable',
                style: TextStyle(
                  color: Color(0xFF1C1C1E),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (widget.stage == GooeyUploadStage.success) {
      final floodDone = successProgress >= 0.35;
      final checkT = ((successProgress - 0.32) / 0.38).clamp(0.0, 1.0);
      final labelT = ((successProgress - 0.55) / 0.45).clamp(0.0, 1.0);
      final label = _showClassesSummary && widget.classesFound != null
          ? '${widget.classesFound} classes found'
          : 'Uploaded';

      return Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (floodDone)
              SizedBox(
                width: 18,
                height: 18,
                child: CustomPaint(
                  painter: _SelfDrawCheckPainter(progress: checkT),
                ),
              )
            else
              const SizedBox(
                width: 22,
                height: 22,
                child: CustomPaint(
                  painter: _CloudUploadIconPainter(color: Colors.white),
                ),
              ),
            if (labelT > 0.05) ...[
              const SizedBox(width: 8),
              Opacity(
                opacity: labelT,
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    // Compressing / Analyzing / Saving: file card slides left->right inside pill
    final name = (widget.fileName ?? 'timetable.jpg').trim();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned(
          left: 20,
          top: 0,
          bottom: 0,
          child: Center(
            child: CustomPaint(
              size: Size(20, 20),
              painter: _CloudUploadIconPainter(color: Color(0xFF1F2024)),
            ),
          ),
        ),
        Positioned(
          left: (fileCenterX - 19).clamp(48.0, pillW - 44.0),
          top: 9,
          child: _FileBadge(thumbnailBytes: widget.thumbnailBytes),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 52),
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF1C1C1E),
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildSuccessBubbles({
    required double centerX,
    required double t,
  }) {
    final fade = (1.0 - ((t - 0.55) / 0.45).clamp(0.0, 1.0));
    return [
      Positioned(
        left: centerX - 4,
        top: 22 - (20 * t),
        child: Opacity(
          opacity: fade,
          child: Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _bubbleGreen.withValues(alpha: 0.55),
              border: Border.all(color: _greenFill, width: 1.2),
            ),
          ),
        ),
      ),
      Positioned(
        left: centerX + 9,
        top: 16 - (26 * t),
        child: Opacity(
          opacity: fade,
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _bubbleGreen.withValues(alpha: 0.45),
              border: Border.all(color: _greenFill, width: 1.0),
            ),
          ),
        ),
      ),
      Positioned(
        left: centerX - 13,
        top: 14 - (16 * t),
        child: Opacity(
          opacity: fade,
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _bubbleGreen.withValues(alpha: 0.45),
              border: Border.all(color: _greenFill, width: 1.0),
            ),
          ),
        ),
      ),
    ];
  }

  Widget _buildReducedMotionBar() {
    final pct = widget.progress.clamp(0.0, 100.0);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _pillFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.fileName ?? 'Uploading timetable...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF1C1C1E),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${pct.round()}%',
                style: const TextStyle(
                  color: Color(0xFF1C1C1E),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: pct / 100.0,
            minHeight: 6,
            borderRadius: BorderRadius.circular(999),
            color: _greenFill,
            backgroundColor: const Color(0xFFD6D4CE),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEECEC),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE53935), width: 1.6),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFC62828), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.errorMessage?.trim().isNotEmpty == true
                  ? widget.errorMessage!
                  : 'Upload failed',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF8E1B1B),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (widget.onRetry != null)
            TextButton(
              onPressed: widget.onRetry,
              child: const Text(
                'Retry',
                style: TextStyle(
                  color: Color(0xFFC62828),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (widget.onCancel != null)
            TextButton(
              onPressed: widget.onCancel,
              child: const Text(
                'Cancel',
                style: TextStyle(color: Color(0xFF5F5F66)),
              ),
            ),
        ],
      ),
    );
  }
}

class _FileBadge extends StatelessWidget {
  const _FileBadge({this.thumbnailBytes});

  final Uint8List? thumbnailBytes;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFDCDAD4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: thumbnailBytes != null
            ? Image.memory(thumbnailBytes!, fit: BoxFit.cover)
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 20,
                    height: 3,
                    margin: const EdgeInsets.only(bottom: 3),
                    color: const Color(0xFFD0CFCB),
                  ),
                  Container(
                    width: 16,
                    height: 3,
                    margin: const EdgeInsets.only(bottom: 5),
                    color: const Color(0xFFD0CFCB),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9382C),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: const Text(
                      'IMG',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 7,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _GooeyPillPainter extends CustomPainter {
  const _GooeyPillPainter({
    required this.stage,
    required this.progress,
    required this.wobblePhase,
    required this.successProgress,
    required this.fileCenterX,
  });

  final GooeyUploadStage stage;
  final double progress;
  final double wobblePhase;
  final double successProgress;
  final double fileCenterX;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height / 2;
    final active = stage == GooeyUploadStage.compressing ||
        stage == GooeyUploadStage.analyzing ||
        stage == GooeyUploadStage.saving;

    final path = Path();
    if (!active) {
      path.addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(r)),
      );
    } else {
      // Single continuous rubbery pill path: bulges around fileCenterX and
      // pinches slightly just behind it.
      final wobble = math.sin(wobblePhase * 2.0) * 1.6;
      final bulgeAmp = (9.5 + wobble).clamp(6.0, 12.0);
      final cx = fileCenterX.clamp(r + 12, size.width - r - 12);
      final pinchX = (cx - 26).clamp(r + 4, cx - 10);

      double topOffsetAt(double x) {
        final dBulge = (x - cx) / 22.0;
        final bulge = -bulgeAmp * math.exp(-dBulge * dBulge);
        final dPinch = (x - pinchX) / 14.0;
        final pinch = 2.6 * math.exp(-dPinch * dPinch);
        return bulge + pinch;
      }

      path.moveTo(r, 0);
      const segs = 40;
      final span = size.width - 2 * r;
      for (var i = 1; i <= segs; i++) {
        final x = r + (span * i / segs);
        path.lineTo(x, topOffsetAt(x));
      }
      path.arcToPoint(
        Offset(size.width - r, size.height),
        radius: Radius.circular(r),
      );
      for (var i = segs - 1; i >= 0; i--) {
        final x = r + (span * i / segs);
        path.lineTo(x, size.height - topOffsetAt(x));
      }
      path.arcToPoint(
        Offset(r, 0),
        radius: Radius.circular(r),
      );
      path.close();
    }

    // Soft ambient shadow
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.35), 10, false);

    // Light stone pill fill
    canvas.drawPath(
      path,
      Paint()..color = const Color(0xFFEEEDE9),
    );

    // Green flood from right to left on success
    if (stage == GooeyUploadStage.success) {
      final floodT = (successProgress / 0.42).clamp(0.0, 1.0);
      final floodLeft = size.width * (1.0 - Curves.easeOutCubic.transform(floodT));
      canvas.save();
      canvas.clipPath(path);
      canvas.drawRect(
        Rect.fromLTWH(floodLeft, -14, size.width - floodLeft + 4, size.height + 28),
        Paint()..color = const Color(0xFF0F8A4B),
      );
      canvas.restore();
    }

    // Crisp white outer border
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _GooeyPillPainter old) =>
      old.stage != stage ||
      old.progress != progress ||
      old.wobblePhase != wobblePhase ||
      old.successProgress != successProgress ||
      old.fileCenterX != fileCenterX;
}

class _CloudUploadIconPainter extends CustomPainter {
  const _CloudUploadIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final cloud = Path()
      ..moveTo(w * 0.30, h * 0.72)
      ..lineTo(w * 0.24, h * 0.72)
      ..cubicTo(w * 0.10, h * 0.72, w * 0.08, h * 0.50, w * 0.22, h * 0.46)
      ..cubicTo(w * 0.24, h * 0.24, w * 0.56, h * 0.20, w * 0.65, h * 0.38)
      ..cubicTo(w * 0.84, h * 0.38, w * 0.90, h * 0.72, w * 0.72, h * 0.72)
      ..lineTo(w * 0.66, h * 0.72);
    canvas.drawPath(cloud, p);

    // Upward arrow
    canvas.drawLine(
      Offset(w * 0.48, h * 0.82),
      Offset(w * 0.48, h * 0.52),
      p,
    );
    canvas.drawLine(
      Offset(w * 0.38, h * 0.62),
      Offset(w * 0.48, h * 0.52),
      p,
    );
    canvas.drawLine(
      Offset(w * 0.58, h * 0.62),
      Offset(w * 0.48, h * 0.52),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _CloudUploadIconPainter old) =>
      old.color != color;
}

class _SelfDrawCheckPainter extends CustomPainter {
  const _SelfDrawCheckPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final p1 = Offset(size.width * 0.16, size.height * 0.52);
    final p2 = Offset(size.width * 0.40, size.height * 0.76);
    final p3 = Offset(size.width * 0.84, size.height * 0.26);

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

    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SelfDrawCheckPainter old) =>
      old.progress != progress;
}
