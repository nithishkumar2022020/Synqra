import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/scholar_theme.dart';

/// Controls whether continuous motion loops should run in the current widget tree.
/// Automatically respects OS reduced-motion preferences and settles cleanly under
/// `TestWidgetsFlutterBinding` (unless [ScholarMotionScope.forceAnimate] is enabled)
/// so `tester.pumpAndSettle()` never hangs in deterministic widget suites.
class ScholarMotionScope extends InheritedWidget {
  final bool forceAnimate;

  const ScholarMotionScope({
    super.key,
    required this.forceAnimate,
    required super.child,
  });

  static bool shouldAnimate(BuildContext context) {
    final override =
        context.dependOnInheritedWidgetOfExactType<ScholarMotionScope>();
    if (override != null) return override.forceAnimate;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) return false;
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    if (bindingName.contains('Test')) return false;
    return true;
  }

  @override
  bool updateShouldNotify(ScholarMotionScope oldWidget) =>
      oldWidget.forceAnimate != forceAnimate;
}

// =============================================================================
// 1. SYNQRA LOGO MARK ("The Provenance Folio Aperture")
// =============================================================================

/// Vector architectural emblem for SYNQRA Scholar:
/// A ruled archival folio with a folded top-right corner, a 2.5px emerald
/// verification spine on the left, subtle manuscript rule lines, and an S-curve
/// Bezier provenance arc linking a PDF span anchor `[■]` (bottom-left) through
/// a central crosshair reticle to a verified claim node `[■]` (top-right).
class SynqraLogoMark extends StatelessWidget {
  final double size;
  final double drawProgress;
  final double? scanProgress;
  final bool monochrome;

  const SynqraLogoMark({
    super.key,
    this.size = 24,
    this.drawProgress = 1.0,
    this.scanProgress,
    this.monochrome = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: SynqraLogoPainter(
              canvasBg: p.surface,
              borderStrong: p.borderStrong,
              ruleSubtle: p.border,
              ink: p.ink,
              emerald: p.supported,
              cyan: p.provenance,
              drawProgress: drawProgress.clamp(0.0, 1.0),
              scanProgress: scanProgress,
              monochrome: monochrome,
            ),
          ),
        ),
      ),
    );
  }
}

class SynqraLogoPainter extends CustomPainter {
  final Color canvasBg;
  final Color borderStrong;
  final Color ruleSubtle;
  final Color ink;
  final Color emerald;
  final Color cyan;
  final double drawProgress;
  final double? scanProgress;
  final bool monochrome;
  final bool includeTileBackground;

  const SynqraLogoPainter({
    required this.canvasBg,
    required this.borderStrong,
    required this.ruleSubtle,
    required this.ink,
    required this.emerald,
    required this.cyan,
    this.drawProgress = 1.0,
    this.scanProgress,
    this.monochrome = false,
    this.includeTileBackground = true,
  });

  double _seg(double start, double end) {
    if (drawProgress <= start) return 0.0;
    if (drawProgress >= end) return 1.0;
    return Curves.easeOutCubic.transform(
      (drawProgress - start) / (end - start),
    );
  }

  void _drawPartialPath(Canvas canvas, Path path, Paint paint, double t) {
    if (t <= 0) return;
    if (t >= 0.999) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final metric in path.computeMetrics()) {
      final sub = metric.extractPath(0, metric.length * t);
      canvas.drawPath(sub, paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final ox = (size.width - s) / 2;
    final oy = (size.height - s) / 2;
    canvas.save();
    canvas.translate(ox, oy);

    final strokeBase = math.max(1.1, s * 0.052);
    final thinStroke = math.max(0.8, s * 0.028);
    final pad = s * 0.07;
    final w = s - pad * 2;
    final h = s - pad * 2;
    final fold = s * 0.20;
    final r = math.min(6.0, s * 0.08);

    final monoFg = monochrome ? const Color(0xFFFFFFFF) : ink;
    final spineColor = monochrome ? monoFg : emerald;
    final arcStart = monochrome ? monoFg : emerald;
    final arcEnd = monochrome ? monoFg : cyan;
    final frameColor =
        monochrome ? monoFg.withValues(alpha: 0.88) : borderStrong;

    // Phase A (0.00 -> 0.40): Folio perimeter + folded manuscript corner
    final frameT = _seg(0.0, 0.40);
    final folioPath =
        Path()
          ..moveTo(pad + r, pad)
          ..lineTo(pad + w - fold, pad)
          ..lineTo(pad + w, pad + fold)
          ..lineTo(pad + w, pad + h - r)
          ..quadraticBezierTo(pad + w, pad + h, pad + w - r, pad + h)
          ..lineTo(pad + r, pad + h)
          ..quadraticBezierTo(pad, pad + h, pad, pad + h - r)
          ..lineTo(pad, pad + r)
          ..quadraticBezierTo(pad, pad, pad + r, pad)
          ..close();

    if (includeTileBackground && !monochrome && frameT > 0) {
      canvas.drawPath(
        folioPath,
        Paint()
          ..color = canvasBg.withValues(alpha: frameT)
          ..style = PaintingStyle.fill,
      );
    }

    _drawPartialPath(
      canvas,
      folioPath,
      Paint()
        ..color = frameColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeBase
        ..strokeJoin = StrokeJoin.miter,
      frameT,
    );

    // Folded dog-ear L-seam
    if (frameT > 0.35) {
      final foldT = _seg(0.20, 0.48);
      final seam =
          Path()
            ..moveTo(pad + w - fold, pad)
            ..lineTo(pad + w - fold, pad + fold)
            ..lineTo(pad + w, pad + fold);
      _drawPartialPath(
        canvas,
        seam,
        Paint()
          ..color = frameColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = thinStroke,
        foldT,
      );
    }

    // Subtle horizontal manuscript rules + coordinate meridian
    final rulesT = _seg(0.18, 0.55);
    if (rulesT > 0 && s >= 22) {
      final rulePaint =
          Paint()
            ..color = (monochrome ? monoFg.withValues(alpha: 0.28) : ruleSubtle)
                .withValues(alpha: (monochrome ? 0.28 : 0.75) * rulesT)
            ..strokeWidth = math.max(0.75, s * 0.022);
      for (final frac in const [0.34, 0.52, 0.70]) {
        final y = pad + h * frac;
        final rightEnd = pad + w * (frac < 0.4 ? 0.66 : 0.82);
        canvas.drawLine(
          Offset(pad + w * 0.20, y),
          Offset(pad + w * 0.20 + (rightEnd - (pad + w * 0.20)) * rulesT, y),
          rulePaint,
        );
      }
    }

    // Phase B (0.22 -> 0.58): Left 2.5px Emerald Verification Spine
    final spineT = _seg(0.22, 0.58);
    if (spineT > 0) {
      final spineTop = pad + r * 0.6;
      final spineBottom = pad + h - r * 0.6;
      canvas.drawLine(
        Offset(pad + strokeBase * 0.65, spineTop),
        Offset(
          pad + strokeBase * 0.65,
          spineTop + (spineBottom - spineTop) * spineT,
        ),
        Paint()
          ..color = spineColor
          ..strokeWidth = math.max(1.8, s * 0.075)
          ..strokeCap = StrokeCap.square,
      );
    }

    // Phase C (0.34 -> 0.82): S-Curve Bezier Provenance Arc + Anchor Squares
    final arcT = _seg(0.34, 0.82);
    final p0 = Offset(pad + w * 0.27, pad + h * 0.74);
    final p1 = Offset(pad + w * 0.63, pad + h * 0.34);
    if (arcT > 0) {
      final arcPath =
          Path()
            ..moveTo(p0.dx, p0.dy)
            ..cubicTo(
              pad + w * 0.27,
              pad + h * 0.45,
              pad + w * 0.63,
              pad + h * 0.61,
              p1.dx,
              p1.dy,
            );
      final arcPaint =
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.4, s * 0.068)
            ..strokeCap = StrokeCap.square
            ..shader = ui.Gradient.linear(p0, p1, [arcStart, arcEnd]);
      _drawPartialPath(canvas, arcPath, arcPaint, arcT);

      // Bottom-left PDF Span square node [■]
      final nodeHalf = math.max(1.8, s * 0.078);
      final bottomRect = Rect.fromCenter(
        center: p0,
        width: nodeHalf * 2,
        height: nodeHalf * 2,
      );
      canvas.drawRect(
        bottomRect,
        Paint()..color = monochrome ? const Color(0xFF000000) : canvasBg,
      );
      canvas.drawRect(
        bottomRect,
        Paint()
          ..color = arcStart
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, s * 0.048),
      );

      // Top-right Verified Claim square node [■]
      if (arcT > 0.72) {
        final nodeScale = _seg(0.72, 0.94);
        final topRect = Rect.fromCenter(
          center: p1,
          width: nodeHalf * 2.05 * nodeScale,
          height: nodeHalf * 2.05 * nodeScale,
        );
        canvas.drawRect(topRect, Paint()..color = arcEnd);
      }
    }

    // Phase D (0.68 -> 1.00): Precision Focal Crosshair Reticle
    final reticleT = _seg(0.68, 1.0);
    if (reticleT > 0 && s >= 28) {
      final center = Offset(pad + w * 0.49, pad + h * 0.52);
      final tick = s * 0.065 * reticleT;
      final reticlePaint =
          Paint()
            ..color = monoFg.withValues(alpha: 0.85 * reticleT)
            ..strokeWidth = math.max(0.9, s * 0.028);
      canvas.drawLine(
        Offset(center.dx - tick, center.dy),
        Offset(center.dx + tick, center.dy),
        reticlePaint,
      );
      canvas.drawLine(
        Offset(center.dx, center.dy - tick),
        Offset(center.dx, center.dy + tick),
        reticlePaint,
      );
    }

    // Optional live laser scan sweep across the folio
    if (scanProgress != null) {
      final sp = scanProgress!.clamp(0.0, 1.0);
      final scanY = pad + strokeBase + (h - strokeBase * 2) * sp;
      canvas.drawLine(
        Offset(pad + strokeBase, scanY),
        Offset(pad + w - strokeBase, scanY),
        Paint()
          ..color = arcEnd.withValues(alpha: 0.85)
          ..strokeWidth = math.max(1.2, s * 0.042),
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SynqraLogoPainter oldDelegate) =>
      oldDelegate.drawProgress != drawProgress ||
      oldDelegate.scanProgress != scanProgress ||
      oldDelegate.canvasBg != canvasBg ||
      oldDelegate.emerald != emerald ||
      oldDelegate.cyan != cyan ||
      oldDelegate.monochrome != monochrome;
}

/// Renders 1024x1024 PNG icon assets (`launcher_icon.png`,
/// `adaptive_foreground.png`, and `adaptive_monochrome.png`) directly from
/// [SynqraLogoPainter] so native OS home-screen icons match the in-app mark.
Future<void> generateSynqraLauncherPngs(String imageDirPath) async {
  final dir = Directory(imageDirPath);
  if (!dir.existsSync()) {
    dir.createSync(recursive: true);
  }

  Future<void> writePng({
    required String filename,
    required int dimension,
    required void Function(Canvas canvas, Size size) draw,
  }) async {
    final recorder = ui.PictureRecorder();
    final size = Size(dimension.toDouble(), dimension.toDouble());
    final canvas = Canvas(recorder, Offset.zero & size);
    draw(canvas, size);
    final picture = recorder.endRecording();
    final img = await picture.toImage(dimension, dimension);
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    File(
      '${dir.path}/$filename',
    ).writeAsBytesSync(byteData!.buffer.asUint8List(), flush: true);
  }

  const dark = ScholarPalette.dark;

  // 1. Full 1024x1024 Launcher Icon (Obsidian #060A12 field + Architectural Folio)
  await writePng(
    filename: 'launcher_icon.png',
    dimension: 1024,
    draw: (canvas, size) {
      canvas.drawRect(Offset.zero & size, Paint()..color = dark.canvas);
      // Subtle outer coordinate grid ticks
      final gridPaint =
          Paint()
            ..color = dark.border.withValues(alpha: 0.55)
            ..strokeWidth = 3;
      canvas.drawLine(const Offset(512, 48), const Offset(512, 132), gridPaint);
      canvas.drawLine(
        const Offset(512, 892),
        const Offset(512, 976),
        gridPaint,
      );
      canvas.drawLine(const Offset(48, 512), const Offset(132, 512), gridPaint);
      canvas.drawLine(
        const Offset(892, 512),
        const Offset(976, 512),
        gridPaint,
      );

      canvas.save();
      canvas.translate(152, 152);
      const SynqraLogoPainter(
        canvasBg: Color(0xFF0C121E),
        borderStrong: Color(0xFF586C8C),
        ruleSubtle: Color(0xFF1A253A),
        ink: Color(0xFFF8FAFC),
        emerald: Color(0xFF10B981),
        cyan: Color(0xFF22D3EE),
      ).paint(canvas, const Size(720, 720));
      canvas.restore();
    },
  );

  // 2. Android Adaptive Foreground (safe-zone 66% centered inside 1024x1024)
  await writePng(
    filename: 'adaptive_foreground.png',
    dimension: 1024,
    draw: (canvas, _) {
      canvas.save();
      canvas.translate(212, 212);
      const SynqraLogoPainter(
        canvasBg: Color(0xFF0C121E),
        borderStrong: Color(0xFF586C8C),
        ruleSubtle: Color(0xFF1A253A),
        ink: Color(0xFFF8FAFC),
        emerald: Color(0xFF10B981),
        cyan: Color(0xFF22D3EE),
      ).paint(canvas, const Size(600, 600));
      canvas.restore();
    },
  );

  // 3. Android 13+ Monochrome Themed Icon (white alpha mask inside safe zone)
  await writePng(
    filename: 'adaptive_monochrome.png',
    dimension: 1024,
    draw: (canvas, _) {
      canvas.save();
      canvas.translate(212, 212);
      const SynqraLogoPainter(
        canvasBg: Colors.transparent,
        borderStrong: Colors.white,
        ruleSubtle: Colors.white54,
        ink: Colors.white,
        emerald: Colors.white,
        cyan: Colors.white,
        monochrome: true,
        includeTileBackground: false,
      ).paint(canvas, const Size(600, 600));
      canvas.restore();
    },
  );
}

// =============================================================================
// 2. ARCHITECTURAL COLD-BOOT CALIBRATION OVERLAY
// =============================================================================

/// Orchestrates a single disciplined cold-boot sequence on app startup:
/// traces the Provenance Folio mark, calibrates subsystem readiness, and
/// dissolves cleanly into the studio workspace without blocking tests.
class ScholarBootOverlay extends StatefulWidget {
  static final ValueNotifier<int> replayNotifier = ValueNotifier<int>(0);

  /// Triggers the cold-boot calibration sequence again on demand.
  static void replay() => replayNotifier.value++;

  final Widget child;
  final bool isAppInitialized;
  final bool forcePlayInTests;

  const ScholarBootOverlay({
    super.key,
    required this.child,
    required this.isAppInitialized,
    this.forcePlayInTests = false,
  });

  @override
  State<ScholarBootOverlay> createState() => _ScholarBootOverlayState();
}

class _ScholarBootOverlayState extends State<ScholarBootOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _dismissed = false;

  bool _isUnderWidgetTest() {
    if (widget.forcePlayInTests) return false;
    return WidgetsBinding.instance.runtimeType.toString().contains('Test');
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1550),
    );
    ScholarBootOverlay.replayNotifier.addListener(_handleReplay);

    if (_isUnderWidgetTest()) {
      _dismissed = true;
      _controller.value = 1.0;
    } else {
      _startSequence();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disable && !_dismissed && !widget.forcePlayInTests) {
      setState(() => _dismissed = true);
    }
  }

  void _handleReplay() {
    if (!mounted) return;
    setState(() => _dismissed = false);
    _controller.forward(from: 0.0).whenComplete(() {
      if (mounted) setState(() => _dismissed = true);
    });
  }

  void _startSequence() {
    _controller.forward(from: 0.0).whenComplete(() {
      if (mounted) {
        setState(() => _dismissed = true);
      }
    });
  }

  void _skipNow() {
    _controller.stop();
    setState(() => _dismissed = true);
  }

  @override
  void dispose() {
    ScholarBootOverlay.replayNotifier.removeListener(_handleReplay);
    _controller.dispose();
    super.dispose();
  }

  String _stageCaption(double t) {
    if (t < 0.36) {
      return '[01/03] Mounting local keystore & editorial tokens';
    }
    if (t < 0.72) {
      return '[02/03] Calibrating pgvector + tsvector RRF index';
    }
    return widget.isAppInitialized
        ? r'[03/03] W3C traceparent & $0.00 pool calibrated'
        : '[03/03] Synchronizing workspace state…';
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return widget.child;

    final p = ScholarPalette.of(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            final exitT =
                t <= 0.84
                    ? 0.0
                    : Curves.easeInOutCubic.transform((t - 0.84) / 0.16);
            final opacity = (1.0 - exitT).clamp(0.0, 1.0);
            final drawT = (t / 0.78).clamp(0.0, 1.0);
            final textReveal = Curves.easeOutCubic.transform(
              ((t - 0.24) / 0.42).clamp(0.0, 1.0),
            );
            final barProgress = Curves.easeInOutCubic.transform(
              (t / 0.86).clamp(0.0, 1.0),
            );

            return Opacity(
              opacity: opacity,
              child: Material(
                key: const Key('scholar_boot_overlay'),
                color: p.canvas,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                '[SYNQRA · COLD BOOT]',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ScholarTypography.mono(
                                  color: p.inkSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: 'Skip boot sequence',
                              child: TextButton(
                                key: const Key('btn_skip_boot'),
                                onPressed: _skipNow,
                                style: TextButton.styleFrom(
                                  foregroundColor: p.inkSecondary,
                                  minimumSize: const Size(48, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      ScholarTheme.radiusSm,
                                    ),
                                    side: BorderSide(color: p.border),
                                  ),
                                ),
                                child: Text(
                                  'Skip',
                                  style: ScholarTypography.mono(
                                    color: p.inkSecondary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 360),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SynqraLogoMark(
                                  size: 84,
                                  drawProgress: drawT,
                                  scanProgress:
                                      (t > 0.45 && t < 0.86)
                                          ? ((t - 0.45) / 0.41)
                                          : null,
                                ),
                                const SizedBox(height: 22),
                                Opacity(
                                  opacity: textReveal,
                                  child: Transform.translate(
                                    offset: Offset(0, (1.0 - textReveal) * 8),
                                    child: Column(
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.baseline,
                                          textBaseline: TextBaseline.alphabetic,
                                          children: [
                                            Text(
                                              'Synqra',
                                              style: ScholarTypography.display(
                                                color: p.ink,
                                                fontSize: 30,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Scholar',
                                              style: ScholarTypography.mono(
                                                color: p.supported,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Verifiable scientific synthesis & page-level provenance',
                                          textAlign: TextAlign.center,
                                          style: ScholarTypography.sans(
                                            color: p.inkSecondary,
                                            fontSize: 12.5,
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
                        const Spacer(),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 380),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(
                                  ScholarTheme.radiusMd,
                                ),
                                border: Border.all(color: p.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          _stageCaption(t),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: ScholarTypography.mono(
                                            color: p.ink,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '[${(barProgress * 100).round()}%]',
                                        style: ScholarTypography.mono(
                                          color: p.supported,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(2),
                                    child: SizedBox(
                                      height: 3,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          ColoredBox(color: p.surfaceSubtle),
                                          FractionallySizedBox(
                                            alignment: Alignment.centerLeft,
                                            widthFactor: barProgress,
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    p.supported,
                                                    p.provenance,
                                                  ],
                                                ),
                                              ),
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
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

// =============================================================================
// 3. ARCHITECTURAL LOADING GLYPH & LIVE OPERATION STAGE CARDS
// =============================================================================

/// Precision 16x16 inline folio-laser indicator that replaces generic Material
/// `CircularProgressIndicator` spinners across all SYNQRA buttons and headers.
class ScholarLaserGlyph extends StatefulWidget {
  final double size;
  final Color? color;

  const ScholarLaserGlyph({super.key, this.size = 16, this.color});

  @override
  State<ScholarLaserGlyph> createState() => _ScholarLaserGlyphState();
}

class _ScholarLaserGlyphState extends State<ScholarLaserGlyph>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      value: 0.45,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  void _syncAnimation() {
    if (ScholarMotionScope.shouldAnimate(context)) {
      if (!_controller.isAnimating) {
        _controller.repeat(reverse: true);
      }
    } else {
      if (_controller.isAnimating) {
        _controller.stop();
      }
      _controller.value = 0.45;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final fg = widget.color ?? p.supported;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _LaserGlyphPainter(
                  color: fg,
                  phase: _controller.value,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LaserGlyphPainter extends CustomPainter {
  final Color color;
  final double phase;

  const _LaserGlyphPainter({required this.color, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bracket = w * 0.28;
    final framePaint =
        Paint()
          ..color = color.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.35;

    // 4 architectural corner brackets
    final corners =
        Path()
          ..moveTo(0, bracket)
          ..lineTo(0, 0)
          ..lineTo(bracket, 0)
          ..moveTo(w - bracket, 0)
          ..lineTo(w, 0)
          ..lineTo(w, bracket)
          ..moveTo(0, h - bracket)
          ..lineTo(0, h)
          ..lineTo(bracket, h)
          ..moveTo(w - bracket, h)
          ..lineTo(w, h)
          ..lineTo(w, h - bracket);
    canvas.drawPath(corners, framePaint);

    // Subtle interior page lines
    final rulePaint =
        Paint()
          ..color = color.withValues(alpha: 0.28)
          ..strokeWidth = 1.0;
    for (final frac in const [0.32, 0.52, 0.72]) {
      canvas.drawLine(
        Offset(w * 0.22, h * frac),
        Offset(w * 0.78, h * frac),
        rulePaint,
      );
    }

    // Sweeping horizontal laser bar
    final y = h * (0.18 + 0.64 * phase);
    canvas.drawLine(
      Offset(w * 0.12, y),
      Offset(w * 0.88, y),
      Paint()
        ..color = color
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(covariant _LaserGlyphPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.color != color;
}

enum ScholarLoadingVariant {
  pdfScan,
  constellationRadar,
  provenanceStream,
  synthesisPipeline,
}

/// Rich architectural loading banner rendered during PDF ingestion, federated
/// scholarly discovery, SSE grounded token streaming, and multi-agent synthesis.
class ScholarLoadingStageCard extends StatefulWidget {
  final ScholarLoadingVariant variant;
  final String title;
  final String subtitle;
  final String badge;

  const ScholarLoadingStageCard({
    super.key,
    required this.variant,
    required this.title,
    required this.subtitle,
    required this.badge,
  });

  @override
  State<ScholarLoadingStageCard> createState() =>
      _ScholarLoadingStageCardState();
}

class _ScholarLoadingStageCardState extends State<ScholarLoadingStageCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
      value: 0.42,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ScholarMotionScope.shouldAnimate(context)) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = 0.42;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      label: '${widget.title}. ${widget.subtitle}',
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
          border: Border.all(color: p.borderStrong),
        ),
        clipBehavior: Clip.antiAlias,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: p.provenance, width: 2.5)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: RepaintBoundary(
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          return CustomPaint(
                            painter: _LoadingSchematicPainter(
                              variant: widget.variant,
                              phase: _controller.value,
                              palette: p,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            widget.title,
                            style: ScholarTypography.sans(
                              color: p.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: p.provenanceSoft,
                              borderRadius: BorderRadius.circular(
                                ScholarTheme.radiusSm,
                              ),
                              border: Border.all(
                                color: p.provenance.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              widget.badge,
                              style: ScholarTypography.mono(
                                color: p.provenance,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.subtitle,
                        style: ScholarTypography.sans(
                          color: p.inkSecondary,
                          fontSize: 12,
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

class _LoadingSchematicPainter extends CustomPainter {
  final ScholarLoadingVariant variant;
  final double phase;
  final ScholarPalette palette;

  const _LoadingSchematicPainter({
    required this.variant,
    required this.phase,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bgRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(ScholarTheme.radiusSm),
    );
    canvas.drawRRect(bgRect, Paint()..color = palette.surfaceSubtle);
    canvas.drawRRect(
      bgRect,
      Paint()
        ..color = palette.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    switch (variant) {
      case ScholarLoadingVariant.pdfScan:
        final page = Rect.fromLTWH(w * 0.22, h * 0.14, w * 0.56, h * 0.72);
        canvas.drawRect(
          page,
          Paint()
            ..color = palette.borderStrong
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        for (final frac in const [0.30, 0.46, 0.62, 0.74]) {
          canvas.drawLine(
            Offset(w * 0.30, h * frac),
            Offset(w * 0.70, h * frac),
            Paint()
              ..color = palette.inkSecondary.withValues(alpha: 0.45)
              ..strokeWidth = 1.1,
          );
        }
        final pingPong = phase < 0.5 ? phase * 2 : (1.0 - phase) * 2;
        final scanY = h * (0.18 + 0.64 * pingPong);
        canvas.drawLine(
          Offset(w * 0.16, scanY),
          Offset(w * 0.84, scanY),
          Paint()
            ..color = palette.supported
            ..strokeWidth = 1.8,
        );
      case ScholarLoadingVariant.constellationRadar:
        final c = Offset(w / 2, h / 2);
        final r = w * 0.34;
        canvas.drawCircle(
          c,
          r,
          Paint()
            ..color = palette.borderStrong
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
        final angle = phase * math.pi * 2;
        final tip = Offset(
          c.dx + math.cos(angle) * r,
          c.dy + math.sin(angle) * r,
        );
        canvas.drawLine(
          c,
          tip,
          Paint()
            ..color = palette.provenance
            ..strokeWidth = 1.6,
        );
        for (var i = 0; i < 4; i++) {
          final a = (i * math.pi / 2) + math.pi / 4;
          final pt = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
          final lit = ((angle - a).abs() % (math.pi * 2)) < 0.9;
          canvas.drawRect(
            Rect.fromCenter(center: pt, width: 4.5, height: 4.5),
            Paint()..color = lit ? palette.supported : palette.inkSecondary,
          );
        }
      case ScholarLoadingVariant.provenanceStream:
        for (var i = 0; i < 4; i++) {
          final wave =
              0.28 +
              0.52 * (0.5 + 0.5 * math.sin((phase * math.pi * 2) - i * 0.9));
          final x = w * (0.22 + i * 0.185);
          final barH = h * wave;
          canvas.drawLine(
            Offset(x, (h - barH) / 2),
            Offset(x, (h + barH) / 2),
            Paint()
              ..color = i.isEven ? palette.supported : palette.provenance
              ..strokeWidth = 2.6
              ..strokeCap = StrokeCap.square,
          );
        }
      case ScholarLoadingVariant.synthesisPipeline:
        final y = h / 2;
        canvas.drawLine(
          Offset(w * 0.16, y),
          Offset(w * 0.84, y),
          Paint()
            ..color = palette.borderStrong
            ..strokeWidth = 1.2,
        );
        final activeStep = (phase * 4).floor() % 4;
        for (var i = 0; i < 4; i++) {
          final x = w * (0.16 + i * 0.226);
          final active = i <= activeStep;
          canvas.drawRect(
            Rect.fromCenter(center: Offset(x, y), width: 6, height: 6),
            Paint()..color = active ? palette.supported : palette.surface,
          );
          canvas.drawRect(
            Rect.fromCenter(center: Offset(x, y), width: 6, height: 6),
            Paint()
              ..color = active ? palette.supported : palette.borderStrong
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.1,
          );
        }
    }
  }

  @override
  bool shouldRepaint(covariant _LoadingSchematicPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.variant != variant;
}

// =============================================================================
// 4. EDGE CASES & SAD-PATH ANIMATIONS
// =============================================================================

enum ScholarEdgeKind {
  authRejected,
  networkOffline,
  rateLimit429,
  emptyFilterCluster,
  emptyCorpus,
  emptyInquiryThread,
  unverifiedClaimSpan,
  manuscriptQuarantined,
  emptyVaultKeys,
  emptyTraceBuffer,
}

/// One-shot damped horizontal attention shudder triggered when an error or
/// rejection state appears or changes — answers failure physically without
/// looping forever.
class ScholarAttentionShake extends StatefulWidget {
  final Object? triggerKey;
  final Widget child;

  const ScholarAttentionShake({
    super.key,
    required this.triggerKey,
    required this.child,
  });

  @override
  State<ScholarAttentionShake> createState() => _ScholarAttentionShakeState();
}

class _ScholarAttentionShakeState extends State<ScholarAttentionShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          widget.triggerKey != null &&
          ScholarMotionScope.shouldAnimate(context)) {
        _controller.forward(from: 0.0);
      }
    });
  }

  @override
  void didUpdateWidget(covariant ScholarAttentionShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerKey != null &&
        widget.triggerKey != oldWidget.triggerKey &&
        ScholarMotionScope.shouldAnimate(context)) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        final dx =
            (t <= 0.0 || t >= 1.0)
                ? 0.0
                : math.sin(t * math.pi * 3.0) * (1.0 - t) * 5.5;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

/// Custom-painted architectural vignette for every SYNQRA edge case & sad path.
class ScholarEdgeSchematic extends StatefulWidget {
  final ScholarEdgeKind kind;
  final double size;

  const ScholarEdgeSchematic({super.key, required this.kind, this.size = 44});

  @override
  State<ScholarEdgeSchematic> createState() => _ScholarEdgeSchematicState();
}

class _ScholarEdgeSchematicState extends State<ScholarEdgeSchematic>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
      value: 0.5,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ScholarMotionScope.shouldAnimate(context)) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = 0.5;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _EdgeSchematicPainter(
                  kind: widget.kind,
                  phase: _controller.value,
                  palette: p,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _EdgeSchematicPainter extends CustomPainter {
  final ScholarEdgeKind kind;
  final double phase;
  final ScholarPalette palette;

  const _EdgeSchematicPainter({
    required this.kind,
    required this.phase,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final accent = switch (kind) {
      ScholarEdgeKind.authRejected ||
      ScholarEdgeKind.manuscriptQuarantined => palette.contradicted,
      ScholarEdgeKind.networkOffline ||
      ScholarEdgeKind.rateLimit429 ||
      ScholarEdgeKind.unverifiedClaimSpan => palette.partial,
      ScholarEdgeKind.emptyFilterCluster ||
      ScholarEdgeKind.emptyCorpus ||
      ScholarEdgeKind.emptyInquiryThread => palette.provenance,
      ScholarEdgeKind.emptyVaultKeys ||
      ScholarEdgeKind.emptyTraceBuffer => palette.supported,
    };

    final bgRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(ScholarTheme.radiusSm),
    );
    canvas.drawRRect(
      bgRect,
      Paint()..color = accent.withValues(alpha: 0.08 + 0.06 * phase),
    );
    canvas.drawRRect(
      bgRect,
      Paint()
        ..color = accent.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    final stroke =
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.square;

    switch (kind) {
      case ScholarEdgeKind.authRejected:
        // Fractured key shaft + pulsing crimson lock gate
        final lockRect = Rect.fromCenter(
          center: Offset(w * 0.66, h * 0.54),
          width: w * 0.28,
          height: h * 0.34,
        );
        canvas.drawRect(lockRect, stroke);
        final keyX = w * (0.16 + 0.07 * phase);
        canvas.drawLine(
          Offset(keyX, h * 0.54),
          Offset(keyX + w * 0.22, h * 0.54),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.47, h * 0.36),
          Offset(w * 0.47, h * 0.72),
          Paint()
            ..color = palette.contradicted
            ..strokeWidth = 1.8,
        );

      case ScholarEdgeKind.networkOffline:
        // Severed primary link [■] --X-- [■] with upper bypass arc
        final left = Offset(w * 0.18, h * 0.62);
        final right = Offset(w * 0.82, h * 0.62);
        canvas.drawRect(
          Rect.fromCenter(center: left, width: 6, height: 6),
          stroke,
        );
        canvas.drawRect(
          Rect.fromCenter(center: right, width: 6, height: 6),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.26, h * 0.62),
          Offset(w * 0.41, h * 0.62),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.59, h * 0.62),
          Offset(w * 0.74, h * 0.62),
          stroke,
        );
        // X break
        canvas.drawLine(
          Offset(w * 0.45, h * 0.54),
          Offset(w * 0.55, h * 0.70),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.55, h * 0.54),
          Offset(w * 0.45, h * 0.70),
          stroke,
        );
        // Reroute arc above
        final bypass =
            Path()
              ..moveTo(left.dx, left.dy - 4)
              ..quadraticBezierTo(
                w * 0.5,
                h * (0.14 + 0.06 * phase),
                right.dx,
                right.dy - 4,
              );
        canvas.drawPath(
          bypass,
          Paint()
            ..color = palette.supported.withValues(alpha: 0.45 + 0.45 * phase)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3,
        );

      case ScholarEdgeKind.rateLimit429:
        // 85% gate deflecting path from upper [429] bar to lower healthy slot
        canvas.drawLine(
          Offset(w * 0.54, h * 0.18),
          Offset(w * 0.54, h * 0.82),
          Paint()
            ..color = palette.partial
            ..strokeWidth = 1.4,
        );
        final deflect =
            Path()
              ..moveTo(w * 0.16, h * 0.34)
              ..lineTo(w * 0.48, h * 0.34)
              ..lineTo(w * 0.62, h * 0.68)
              ..lineTo(w * 0.84, h * 0.68);
        canvas.drawPath(
          deflect,
          Paint()
            ..color = palette.supported
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
        final dotX = w * (0.18 + 0.64 * phase);
        final dotY = dotX < w * 0.48 ? h * 0.34 : h * 0.68;
        canvas.drawRect(
          Rect.fromCenter(center: Offset(dotX, dotY), width: 4.5, height: 4.5),
          Paint()..color = palette.ink,
        );

      case ScholarEdgeKind.emptyFilterCluster:
        // Radar sector scanning an empty orbital quadrant
        final c = Offset(w * 0.5, h * 0.5);
        canvas.drawCircle(
          c,
          w * 0.32,
          Paint()
            ..color = palette.borderStrong
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
        final sweepStart = -math.pi * 0.75 + phase * 0.8;
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: w * 0.32),
          sweepStart,
          0.75,
          true,
          Paint()..color = palette.provenance.withValues(alpha: 0.28),
        );

      case ScholarEdgeKind.emptyCorpus:
        // Open architectural folio with pulsing corner drop brackets
        final inset = w * (0.22 - 0.03 * phase);
        final rect = Rect.fromLTWH(inset, inset, w - inset * 2, h - inset * 2);
        canvas.drawRect(rect, stroke);
        canvas.drawLine(
          Offset(w * 0.5, h * 0.36),
          Offset(w * 0.5, h * 0.64),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.36, h * 0.5),
          Offset(w * 0.64, h * 0.5),
          stroke,
        );

      case ScholarEdgeKind.emptyInquiryThread:
        // Dormant provenance bridge awaiting first question
        final p0 = Offset(w * 0.20, h * 0.68);
        final p1 = Offset(w * 0.80, h * 0.32);
        canvas.drawRect(
          Rect.fromCenter(center: p0, width: 6, height: 6),
          stroke,
        );
        canvas.drawRect(
          Rect.fromCenter(center: p1, width: 6, height: 6),
          stroke,
        );
        final mid = Offset.lerp(p0, p1, 0.25 + 0.5 * phase)!;
        canvas.drawLine(
          p0,
          p1,
          Paint()
            ..color = palette.borderStrong
            ..strokeWidth = 1.1,
        );
        canvas.drawCircle(mid, 3.2, Paint()..color = palette.provenance);

      case ScholarEdgeKind.unverifiedClaimSpan:
        // Severed citation tether [clm] -- ? -- [   ]
        canvas.drawRect(
          Rect.fromLTWH(w * 0.14, h * 0.36, w * 0.22, h * 0.28),
          stroke,
        );
        canvas.drawRect(
          Rect.fromLTWH(w * 0.64, h * 0.36, w * 0.22, h * 0.28),
          Paint()
            ..color = palette.inkSecondary.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1,
        );
        canvas.drawLine(
          Offset(w * 0.38, h * 0.5),
          Offset(w * 0.46, h * 0.5),
          stroke,
        );
        canvas.drawCircle(
          Offset(w * 0.53, h * 0.5),
          2.2 + phase * 1.2,
          Paint()..color = palette.partial,
        );

      case ScholarEdgeKind.manuscriptQuarantined:
        // Crimson quarantine gate bars across manuscript folio
        final doc = Rect.fromLTWH(w * 0.22, h * 0.16, w * 0.56, h * 0.68);
        canvas.drawRect(doc, stroke);
        for (final yFrac in const [0.36, 0.52, 0.68]) {
          canvas.drawLine(
            Offset(w * 0.16, h * yFrac),
            Offset(w * 0.84, h * yFrac),
            Paint()
              ..color = palette.contradicted.withValues(
                alpha: 0.55 + 0.35 * phase,
              )
              ..strokeWidth = 1.5,
          );
        }

      case ScholarEdgeKind.emptyVaultKeys:
        // Shielded zero-write local perimeter
        final shield =
            Path()
              ..moveTo(w * 0.5, h * 0.18)
              ..lineTo(w * 0.78, h * 0.30)
              ..lineTo(w * 0.78, h * 0.56)
              ..lineTo(w * 0.5, h * 0.82)
              ..lineTo(w * 0.22, h * 0.56)
              ..lineTo(w * 0.22, h * 0.30)
              ..close();
        canvas.drawPath(shield, stroke);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.48),
          2.5 + phase * 1.4,
          Paint()..color = palette.supported,
        );

      case ScholarEdgeKind.emptyTraceBuffer:
        // Idle W3C oscilloscope baseline with traveling pulse blip
        final midY = h * 0.54;
        final pulseX = w * (0.18 + 0.64 * phase);
        final trace =
            Path()
              ..moveTo(w * 0.12, midY)
              ..lineTo(math.max(w * 0.12, pulseX - 5), midY)
              ..lineTo(pulseX, h * 0.28)
              ..lineTo(math.min(w * 0.88, pulseX + 5), h * 0.72)
              ..lineTo(math.min(w * 0.88, pulseX + 9), midY)
              ..lineTo(w * 0.88, midY);
        canvas.drawPath(trace, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _EdgeSchematicPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.kind != kind;
}

/// Unified sad-path alert banner with one-shot attention shudder, animated
/// schematic vignette, screen-reader `liveRegion`, and optional dismiss button.
class ScholarSadPathBanner extends StatelessWidget {
  final ScholarEdgeKind kind;
  final String message;
  final String? tag;
  final VoidCallback? onDismiss;
  final bool warningTone;

  const ScholarSadPathBanner({
    super.key,
    required this.kind,
    required this.message,
    this.tag,
    this.onDismiss,
    this.warningTone = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final fg = warningTone ? p.partial : p.contradicted;
    final bg = warningTone ? p.partialSoft : p.contradictedSoft;

    return ScholarAttentionShake(
      triggerKey: message,
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
            border: Border.all(color: fg.withValues(alpha: 0.65), width: 1),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: fg, width: 2.5)),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                10,
                8,
                onDismiss != null ? 4 : 12,
                8,
              ),
              child: Row(
                children: [
                  ScholarEdgeSchematic(kind: kind, size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (tag != null) ...[
                          Text(
                            tag!,
                            style: ScholarTypography.mono(
                              color: fg,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                        ],
                        Text(
                          message,
                          style: ScholarTypography.sans(
                            color: warningTone ? p.ink : fg,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onDismiss != null)
                    IconButton(
                      tooltip: 'Dismiss notice',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      onPressed: onDismiss,
                      icon: Icon(Icons.close, size: 16, color: fg),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
