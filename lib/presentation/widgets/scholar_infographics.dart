import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/scholar_theme.dart';
import '../../domain/models/scholar_models.dart';

// ============================================================================
// 1. SLIDE 02 (ASK) — Architectural Claim-to-PDF-Page Provenance Map
// ============================================================================

class ProvenanceMapGraphic extends StatefulWidget {
  final List<ScholarCitation> citations;
  final ScholarCitation? selectedCitation;
  final ValueChanged<ScholarCitation> onSelectCitation;

  const ProvenanceMapGraphic({
    super.key,
    required this.citations,
    required this.selectedCitation,
    required this.onSelectCitation,
  });

  @override
  State<ProvenanceMapGraphic> createState() => _ProvenanceMapGraphicState();
}

class _ProvenanceMapGraphicState extends State<ProvenanceMapGraphic> {
  int _focusedIndex = 0;

  static String _compactConnectorLabel(
    String? raw, {
    required String fallback,
  }) {
    if (raw == null || raw.trim().isEmpty) return fallback;
    final clean = raw.trim();
    if (clean.length <= 15) return clean;

    final figMatch = RegExp(
      r'Fig(?:ure)?\.?\s*[0-9A-Za-z]+',
      caseSensitive: false,
    ).firstMatch(clean);
    if (figMatch != null) {
      return figMatch
          .group(0)!
          .replaceFirst(RegExp(r'^Figure\s*', caseSensitive: false), 'Fig. ');
    }

    final tableMatch = RegExp(
      r'Table\s*[0-9A-Za-z]+',
      caseSensitive: false,
    ).firstMatch(clean);
    if (tableMatch != null) return tableMatch.group(0)!;

    if (clean.toLowerCase().contains('decoding') ||
        clean.toLowerCase().contains('benchmark')) {
      return 'Decoder table';
    }
    return '${clean.substring(0, 14).trimRight()}…';
  }

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final textScale = (textScaler.scale(10.0) / 10.0).clamp(0.85, 2.5);

    final c1 =
        widget.citations.isNotEmpty
            ? widget.citations.first
            : const ScholarCitation(
              index: 1,
              filename: 'Acharya et al. (Nature)',
              page: 4,
              section: 'Fig. 2b',
              excerpt:
                  'Logical error per cycle drops 2.14x per step below 0.3% physical gate noise.',
            );
    final c2 =
        widget.citations.length > 1
            ? widget.citations[1]
            : const ScholarCitation(
              index: 2,
              filename: 'Fowler & Gidney (arXiv)',
              page: 12,
              section: 'Table 1',
              excerpt:
                  'Minimum-weight matching holds 1.1 us syndrome latency across 49-qubit rounds.',
            );

    final activeIdx =
        widget.selectedCitation != null
            ? (widget.selectedCitation!.index == c2.index ? 1 : 0)
            : _focusedIndex;

    void focusSlot(int slot, ScholarCitation cit) {
      setState(() => _focusedIndex = slot);
      widget.onSelectCitation(cit);
    }

    final badge1 = _compactConnectorLabel(c1.section, fallback: 'Fig. 2b');
    final badge2 = _compactConnectorLabel(c2.section, fallback: 'Table 1');

    final claimCard1 = _ClaimNodeCard(
      tag: '[Claim 0${c1.index} · 99%]',
      headline: '2.14× lower error',
      detail: c1.excerpt,
      locator: '[p. ${c1.page ?? 4}]',
      accent: p.supported,
      isActive: activeIdx == 0,
      onTap: () => focusSlot(0, c1),
    );

    final claimCard2 = _ClaimNodeCard(
      tag: '[Claim 0${c2.index} · HW]',
      headline: '1.1 µs decoding',
      detail: c2.excerpt,
      locator: '[p. ${c2.page ?? 12}]',
      accent: p.provenance,
      isActive: activeIdx == 1,
      onTap: () => focusSlot(1, c2),
    );

    final slopeVisualHeight = 68.0 + math.max(0.0, textScale - 1.0) * 24.0;

    final specimenCard1 = _PdfSpecimenCard(
      title: 'Nature · p. ${c1.page ?? 4}',
      code: 'f.2b',
      footer: '[p. ${c1.page ?? 4} · 120–645]',
      semanticSummary:
          'Sub-threshold logical error scaling curve across distances d=3, d=5, and d=7',
      accent: p.supported,
      accentSoft: p.supportedSoft,
      isActive: activeIdx == 0,
      onTap: () => focusSlot(0, c1),
      visual: SizedBox(
        height: slopeVisualHeight,
        width: double.infinity,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _MiniSlopeSpecimenPainter(
              linePrimary: p.supported,
              lineBaseline: p.partial,
              axisColor: p.borderStrong,
              gridColor: p.border,
              labelColor: p.inkSecondary,
              textScale: textScale,
            ),
          ),
        ),
      ),
    );

    final specimenCard2 = _PdfSpecimenCard(
      title: 'arXiv · p. ${c2.page ?? 12}',
      code: 't.01',
      footer: '[p. ${c2.page ?? 12} · 95–410]',
      semanticSummary:
          'Decoder latency table comparing MWPM 49 qubits at 1.1 microseconds with Union-Find at 1.4 microseconds',
      accent: p.provenance,
      accentSoft: p.provenanceSoft,
      isActive: activeIdx == 1,
      onTap: () => focusSlot(1, c2),
      visual: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'DEC   QUB  TIME',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ScholarTypography.mono(
              color: p.inkSecondary,
              fontSize: 10.5,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
            decoration: BoxDecoration(
              color: p.supportedSoft,
              borderRadius: BorderRadius.circular(2),
              border: Border.all(color: p.provenance, width: 1),
            ),
            child: Text(
              'MWPM  49q  1.1µs',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ScholarTypography.mono(color: p.ink, fontSize: 10.5),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'UF    49q  1.4µs',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ScholarTypography.mono(
              color: p.inkSecondary,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );

    return Container(
      key: const Key('graphic_provenance_map'),
      decoration: BoxDecoration(
        color: p.canvas,
        border: Border.all(color: p.borderStrong, width: 1),
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
      ),
      padding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, box) {
          final isStacked = (box.maxWidth / textScale) < 290.0;
          final connectorHeight =
              (isStacked ? 50.0 : 62.0) + math.max(0.0, textScale - 1.0) * 18.0;

          final connectorBand = ExcludeSemantics(
            child: SizedBox(
              height: connectorHeight,
              width: double.infinity,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ProvenanceBezierPainter(
                    activeSlot: activeIdx,
                    leftColor: p.supported,
                    rightColor: p.provenance,
                    surfaceHi: p.surfaceSubtle,
                    ruleStrong: p.borderStrong,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: p.surfaceSubtle,
                              borderRadius: BorderRadius.circular(2),
                              border: Border.all(
                                color:
                                    activeIdx == 0
                                        ? p.supported
                                        : p.borderStrong,
                              ),
                            ),
                            child: Text(
                              badge1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ScholarTypography.mono(
                                color: p.ink,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: p.surfaceSubtle,
                              borderRadius: BorderRadius.circular(2),
                              border: Border.all(
                                color:
                                    activeIdx == 1
                                        ? p.provenance
                                        : p.borderStrong,
                              ),
                            ),
                            child: Text(
                              badge2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ScholarTypography.mono(
                                color: p.ink,
                                fontSize: 11,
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
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      'Provenance map',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ScholarTypography.display(
                        color: p.ink,
                        fontSize: 17,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    flex: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: p.supportedSoft,
                        borderRadius: BorderRadius.circular(
                          ScholarTheme.radiusSm,
                        ),
                        border: Border.all(
                          color: p.supported.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        '[2/2 verified]',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ScholarTypography.mono(
                          color: p.supported,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (isStacked) ...[
                claimCard1,
                const SizedBox(height: 8),
                claimCard2,
                connectorBand,
                specimenCard1,
                const SizedBox(height: 8),
                specimenCard2,
              ] else ...[
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: claimCard1),
                      const SizedBox(width: 10),
                      Expanded(child: claimCard2),
                    ],
                  ),
                ),
                connectorBand,
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: specimenCard1),
                      const SizedBox(width: 10),
                      Expanded(child: specimenCard2),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ClaimNodeCard extends StatelessWidget {
  final String tag;
  final String headline;
  final String detail;
  final String locator;
  final Color accent;
  final bool isActive;
  final VoidCallback onTap;

  const _ClaimNodeCard({
    required this.tag,
    required this.headline,
    required this.detail,
    required this.locator,
    required this.accent,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    return Semantics(
      button: true,
      selected: isActive,
      hint: 'Tap to trace PDF page span',
      label: '$tag. $headline. $detail $locator',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Material(
          color: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
            side: BorderSide(
              color: isActive ? accent : p.borderStrong,
              width: isActive ? 1.5 : 1.0,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
            child: ExcludeSemantics(
              child: Container(
                decoration: BoxDecoration(
                  border: Border(left: BorderSide(color: accent, width: 2.5)),
                ),
                padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ScholarTypography.mono(
                        color: accent,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      headline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ScholarTypography.sans(
                        color: p.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      detail,
                      style: ScholarTypography.sans(
                        color: p.inkSecondary,
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      locator,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ScholarTypography.mono(
                        color: accent,
                        fontSize: 11,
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

class _PdfSpecimenCard extends StatelessWidget {
  final String title;
  final String code;
  final String footer;
  final String semanticSummary;
  final Color accent;
  final Color accentSoft;
  final bool isActive;
  final VoidCallback onTap;
  final Widget visual;

  const _PdfSpecimenCard({
    required this.title,
    required this.code,
    required this.footer,
    required this.semanticSummary,
    required this.accent,
    required this.accentSoft,
    required this.isActive,
    required this.onTap,
    required this.visual,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    return Semantics(
      button: true,
      selected: isActive,
      hint: 'Tap to trace PDF page span',
      label: 'Inspect PDF page proof $title ($code). $semanticSummary. $footer',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Material(
          color: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
            side: BorderSide(
              color: isActive ? accent : p.borderStrong,
              width: isActive ? 1.5 : 1.0,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: accentSoft,
                      border: Border(
                        bottom: BorderSide(color: p.border, width: 1),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ScholarTypography.sans(
                              color: p.ink,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            code,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ScholarTypography.mono(
                              color: accent,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                    child: visual,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 7),
                    child: Text(
                      footer,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ScholarTypography.mono(
                        color: p.inkSecondary,
                        fontSize: 10.5,
                      ),
                    ),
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

class _ProvenanceBezierPainter extends CustomPainter {
  final int activeSlot;
  final Color leftColor;
  final Color rightColor;
  final Color surfaceHi;
  final Color ruleStrong;

  const _ProvenanceBezierPainter({
    required this.activeSlot,
    required this.leftColor,
    required this.rightColor,
    required this.surfaceHi,
    required this.ruleStrong,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final lxTop = size.width * 0.21;
    final lxBot = size.width * 0.26;
    final rxTop = size.width * 0.79;
    final rxBot = size.width * 0.74;

    final leftActive = activeSlot == 0;
    final rightActive = activeSlot == 1;

    final leftStrokeColor =
        leftActive ? leftColor : Color.lerp(ruleStrong, leftColor, 0.76)!;
    final rightStrokeColor =
        rightActive ? rightColor : Color.lerp(ruleStrong, rightColor, 0.76)!;

    final leftCurve =
        Path()
          ..moveTo(lxTop, 3)
          ..cubicTo(lxTop, h * 0.48, lxBot, h * 0.52, lxBot, h - 3);

    final rightCurve =
        Path()
          ..moveTo(rxTop, 3)
          ..cubicTo(rxTop, h * 0.48, rxBot, h * 0.52, rxBot, h - 3);

    final crossCurve =
        Path()
          ..moveTo(leftActive ? lxTop : rxTop, 3)
          ..cubicTo(
            leftActive ? lxTop : rxTop,
            h * 0.56,
            leftActive ? rxBot : lxBot,
            h * 0.44,
            leftActive ? rxBot : lxBot,
            h - 3,
          );

    canvas.drawLine(
      Offset(12, h * 0.5),
      Offset(size.width - 12, h * 0.5),
      Paint()
        ..color = ruleStrong.withValues(alpha: 0.45)
        ..strokeWidth = 0.8,
    );

    canvas.drawPath(
      crossCurve,
      Paint()
        ..color = (leftActive ? leftColor : rightColor).withValues(alpha: 0.52)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    if (leftActive) {
      canvas.drawPath(
        leftCurve,
        Paint()
          ..color = leftColor.withValues(alpha: 0.16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.0,
      );
    } else if (rightActive) {
      canvas.drawPath(
        rightCurve,
        Paint()
          ..color = rightColor.withValues(alpha: 0.16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.0,
      );
    }

    canvas.drawPath(
      leftCurve,
      Paint()
        ..color = leftStrokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = leftActive ? 2.1 : 1.25,
    );

    canvas.drawPath(
      rightCurve,
      Paint()
        ..color = rightStrokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = rightActive ? 2.1 : 1.25,
    );

    void drawTerminal(Offset center, Color fill, bool highlighted) {
      if (highlighted) {
        canvas.drawRect(
          Rect.fromCenter(center: center, width: 9, height: 9),
          Paint()
            ..color = surfaceHi
            ..style = PaintingStyle.fill,
        );
        canvas.drawRect(
          Rect.fromCenter(center: center, width: 9, height: 9),
          Paint()
            ..color = fill
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
      }
      canvas.drawRect(
        Rect.fromCenter(center: center, width: 5, height: 5),
        Paint()..color = fill,
      );
    }

    drawTerminal(Offset(lxTop, 3.5), leftStrokeColor, leftActive);
    drawTerminal(Offset(lxBot, h - 3.5), leftStrokeColor, leftActive);
    drawTerminal(Offset(rxTop, 3.5), rightStrokeColor, rightActive);
    drawTerminal(Offset(rxBot, h - 3.5), rightStrokeColor, rightActive);
  }

  @override
  bool shouldRepaint(covariant _ProvenanceBezierPainter old) =>
      old.activeSlot != activeSlot ||
      old.leftColor != leftColor ||
      old.rightColor != rightColor ||
      old.surfaceHi != surfaceHi ||
      old.ruleStrong != ruleStrong;
}

class _MiniSlopeSpecimenPainter extends CustomPainter {
  final Color linePrimary;
  final Color lineBaseline;
  final Color axisColor;
  final Color gridColor;
  final Color labelColor;
  final double textScale;

  const _MiniSlopeSpecimenPainter({
    required this.linePrimary,
    required this.lineBaseline,
    required this.axisColor,
    required this.gridColor,
    required this.labelColor,
    this.textScale = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final effectiveScale = textScale.clamp(0.9, 1.6);
    final labelFontSize = 8.5 * effectiveScale;
    const padL = 8.0;
    const padR = 6.0;
    const padT = 5.0;
    final padB = 5.5 + labelFontSize * 1.15;
    final w = size.width - padL - padR;
    final h = size.height - padT - padB;
    if (w <= 8 || h <= 8) return;

    final axisPaint =
        Paint()
          ..color = axisColor
          ..strokeWidth = 1.0;

    canvas.drawLine(Offset(padL, padT), Offset(padL, padT + h), axisPaint);
    canvas.drawLine(
      Offset(padL, padT + h),
      Offset(padL + w, padT + h),
      axisPaint,
    );

    for (final frac in const [0.18, 0.52, 0.84]) {
      final ty = padT + h * frac;
      canvas.drawLine(Offset(padL - 3, ty), Offset(padL, ty), axisPaint);
    }

    canvas.drawLine(
      Offset(padL + 1, padT + h * 0.64),
      Offset(padL + w, padT + h * 0.64),
      Paint()
        ..color = gridColor
        ..strokeWidth = 0.75,
    );

    final thresholdY = padT + h * 0.34;
    final dashPaint =
        Paint()
          ..color = lineBaseline.withValues(alpha: 0.85)
          ..strokeWidth = 1.0;
    var dx = padL + 2.0;
    final maxX = padL + w;
    while (dx < maxX) {
      final segEnd = math.min(dx + 3.5, maxX);
      canvas.drawLine(
        Offset(dx, thresholdY),
        Offset(segEnd, thresholdY),
        dashPaint,
      );
      dx += 6.0;
    }

    final x1 = padL + w * 0.10;
    final x2 = padL + w * 0.50;
    final x3 = padL + w * 0.90;

    for (final tx in [x1, x2, x3]) {
      canvas.drawLine(
        Offset(tx, padT + h),
        Offset(tx, padT + h + 3),
        axisPaint,
      );
    }

    final base =
        Path()
          ..moveTo(x1, padT + h * 0.20)
          ..lineTo(x2, padT + h * 0.31)
          ..lineTo(x3, padT + h * 0.44);
    canvas.drawPath(
      base,
      Paint()
        ..color = lineBaseline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25,
    );

    final p1 = Offset(x1, padT + h * 0.27);
    final p2 = Offset(x2, padT + h * 0.58);
    final p3 = Offset(x3, padT + h * 0.86);

    final band =
        Path()
          ..moveTo(p1.dx, (p1.dy - 4.0).clamp(padT, padT + h))
          ..lineTo(p2.dx, (p2.dy - 5.0).clamp(padT, padT + h))
          ..lineTo(p3.dx, (p3.dy - 6.0).clamp(padT, padT + h))
          ..lineTo(p3.dx, (p3.dy + 5.0).clamp(padT, padT + h))
          ..lineTo(p2.dx, (p2.dy + 4.5).clamp(padT, padT + h))
          ..lineTo(p1.dx, (p1.dy + 3.5).clamp(padT, padT + h))
          ..close();
    canvas.drawPath(
      band,
      Paint()
        ..color = linePrimary.withValues(alpha: 0.12)
        ..style = PaintingStyle.fill,
    );

    final slope =
        Path()
          ..moveTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy)
          ..lineTo(p3.dx, p3.dy);
    canvas.drawPath(
      slope,
      Paint()
        ..color = linePrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9,
    );

    final dotFill = Paint()..color = linePrimary;
    for (final pt in [p1, p2, p3]) {
      canvas.drawRect(
        Rect.fromCenter(center: pt, width: 4.5, height: 4.5),
        dotFill,
      );
    }

    final useFullLabels = (w / effectiveScale) >= 92.0;
    final labels =
        useFullLabels ? const ['d=3', 'd=5', 'd=7'] : const ['3', '5', '7'];
    final xs = [x1, x2, x3];
    for (var i = 0; i < 3; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontFamily: 'SF Mono',
            fontFamilyFallback: const ['Menlo', 'monospace'],
            color: labelColor,
            fontSize: labelFontSize,
            fontWeight: FontWeight.w500,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: w / 3);
      final lx = (xs[i] - tp.width / 2).clamp(0.0, size.width - tp.width);
      tp.paint(canvas, Offset(lx, padT + h + 3.5));
    }
  }

  @override
  bool shouldRepaint(covariant _MiniSlopeSpecimenPainter old) =>
      old.linePrimary != linePrimary ||
      old.lineBaseline != lineBaseline ||
      old.axisColor != axisColor ||
      old.gridColor != gridColor ||
      old.labelColor != labelColor ||
      old.textScale != textScale;
}

// ============================================================================
// 2. SLIDE 02 (LIBRARY) — Precision Citation & Repository Constellation
// ============================================================================

class LiteratureConstellationGraphic extends StatelessWidget {
  final List<ScholarSource> sources;
  final String activeFilter; // 'all' | 'openalex' | 'arxiv' | 'pubmed' | 'pdf'
  final ValueChanged<String> onSelectFilter;

  const LiteratureConstellationGraphic({
    super.key,
    required this.sources,
    required this.activeFilter,
    required this.onSelectFilter,
  });

  String _bucketFor(ScholarSource s) {
    if (s.isPdf) return 'pdf';
    final prov = '${s.provider ?? ''} ${s.publisher ?? ''}'.toLowerCase();
    if (prov.contains('arxiv')) return 'arxiv';
    if (prov.contains('pubmed')) return 'pubmed';
    return 'openalex';
  }

  int _countMatching(String filter) {
    if (filter == 'all') return sources.length;
    return sources.where((s) => _bucketFor(s) == filter).length;
  }

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final textScale = (MediaQuery.textScalerOf(context).scale(10.0) / 10.0)
        .clamp(0.85, 2.5);
    final constellationHeight = 204.0 + math.max(0.0, textScale - 1.0) * 112.0;

    final oaCount = _countMatching('openalex');
    final arxivCount = _countMatching('arxiv');
    final pubmedCount = _countMatching('pubmed');
    final pdfCount = _countMatching('pdf');

    return Container(
      key: const Key('graphic_literature_constellation'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border, width: 1),
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 5,
                child: Text(
                  'Source constellation',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ScholarTypography.display(color: p.ink, fontSize: 17),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 3,
                child:
                    activeFilter != 'all'
                        ? Semantics(
                          button: true,
                          label: 'Show all ${sources.length} indexed sources',
                          child: InkWell(
                            onTap: () => onSelectFilter('all'),
                            borderRadius: BorderRadius.circular(
                              ScholarTheme.radiusSm,
                            ),
                            child: ExcludeSemantics(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  widthFactor: 1.0,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    child: Text(
                                      '[Show all]',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ScholarTypography.mono(
                                        color: p.supported,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                        : Text(
                          '[${sources.length} indexed]',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: ScholarTypography.mono(
                            color: p.supported,
                            fontSize: 11.5,
                          ),
                        ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: constellationHeight,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth;
                final h = box.maxHeight;
                final desiredHub = 56.0 * math.min(textScale, 1.42);
                final hubSize =
                    desiredHub
                        .clamp(
                          52.0,
                          math.max(52.0, math.min(w * 0.34, h * 0.38)),
                        )
                        .toDouble();
                final circleDiameter =
                    (38.0 * math.min(textScale, 1.38)).roundToDouble();
                final maxNodeWidth = math.max(56.0, (w - 16) * 0.38);

                return Stack(
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _ConstellationRingsPainter(
                            ruleColor: p.border,
                            tickColor: p.borderStrong,
                            oaColor: p.supported,
                            arxivColor: p.provenance,
                            pubmedColor: p.partial,
                            pdfColor: p.inkSecondary,
                            oaCount: oaCount,
                            arxivCount: arxivCount,
                            pubmedCount: pubmedCount,
                            pdfCount: pdfCount,
                            activeFilter: activeFilter,
                          ),
                        ),
                      ),
                    ),
                    // Top-Left: OpenAlex (label above circle so spoke never crosses label)
                    _OrbitClusterNode(
                      alignment: const Alignment(-0.76, -0.86),
                      count: oaCount,
                      label: 'OpenAlex',
                      accent: p.supported,
                      selected: activeFilter == 'openalex',
                      labelAbove: true,
                      circleDiameter: circleDiameter,
                      maxWidth: maxNodeWidth,
                      onTap:
                          () => onSelectFilter(
                            activeFilter == 'openalex' ? 'all' : 'openalex',
                          ),
                    ),
                    // Top-Right: arXiv (label above circle so spoke never crosses label)
                    _OrbitClusterNode(
                      alignment: const Alignment(0.76, -0.86),
                      count: arxivCount,
                      label: 'arXiv',
                      accent: p.provenance,
                      selected: activeFilter == 'arxiv',
                      labelAbove: true,
                      circleDiameter: circleDiameter,
                      maxWidth: maxNodeWidth,
                      onTap:
                          () => onSelectFilter(
                            activeFilter == 'arxiv' ? 'all' : 'arxiv',
                          ),
                    ),
                    // Bottom-Left: Local PDFs (label below circle, outside spoke)
                    _OrbitClusterNode(
                      alignment: const Alignment(-0.76, 0.86),
                      count: pdfCount,
                      label: 'Local PDFs',
                      accent: p.inkSecondary,
                      selected: activeFilter == 'pdf',
                      labelAbove: false,
                      circleDiameter: circleDiameter,
                      maxWidth: maxNodeWidth,
                      onTap:
                          () => onSelectFilter(
                            activeFilter == 'pdf' ? 'all' : 'pdf',
                          ),
                    ),
                    // Bottom-Right: PubMed (label below circle, outside spoke)
                    _OrbitClusterNode(
                      alignment: const Alignment(0.76, 0.86),
                      count: pubmedCount,
                      label: 'PubMed',
                      accent: p.partial,
                      selected: activeFilter == 'pubmed',
                      labelAbove: false,
                      circleDiameter: circleDiameter,
                      maxWidth: maxNodeWidth,
                      onTap:
                          () => onSelectFilter(
                            activeFilter == 'pubmed' ? 'all' : 'pubmed',
                          ),
                    ),
                    // Center Hub (>= 52x52dp touch target, sharp 1px-2px circular frame)
                    Align(
                      alignment: Alignment.center,
                      child: Semantics(
                        button: true,
                        selected: activeFilter == 'all',
                        hint: 'Tap to show all corpus sources',
                        label: 'Show all ${sources.length} corpus sources',
                        child: Material(
                          color: Colors.transparent,
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: () => onSelectFilter('all'),
                            customBorder: const CircleBorder(),
                            child: ExcludeSemantics(
                              child: Container(
                                width: hubSize,
                                height: hubSize,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 3,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: p.surfaceSubtle,
                                  border: Border.all(
                                    color: p.supported,
                                    width: activeFilter == 'all' ? 2.0 : 1.2,
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${sources.length}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ScholarTypography.mono(
                                        color: p.ink,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        height: 1.15,
                                      ),
                                    ),
                                    Text(
                                      'corpus',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ScholarTypography.sans(
                                        color: p.inkSecondary,
                                        fontSize: 10,
                                        height: 1.15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OrbitClusterNode extends StatelessWidget {
  final Alignment alignment;
  final int count;
  final String label;
  final Color accent;
  final bool selected;
  final bool labelAbove;
  final double circleDiameter;
  final double maxWidth;
  final VoidCallback onTap;

  const _OrbitClusterNode({
    required this.alignment,
    required this.count,
    required this.label,
    required this.accent,
    required this.selected,
    required this.labelAbove,
    required this.circleDiameter,
    required this.maxWidth,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);

    final circleBadge = Container(
      width: circleDiameter,
      height: circleDiameter,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? p.surfaceSubtle : p.canvas,
        border: Border.all(
          color: selected ? accent : (count == 0 ? p.borderStrong : accent),
          width: selected ? 2.0 : (count == 0 ? 1.0 : 1.2),
        ),
      ),
      child: Text(
        '$count',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ScholarTypography.mono(
          color: count == 0 && !selected ? p.inkSecondary : p.ink,
          fontSize: 12,
          fontWeight:
              count == 0 && !selected ? FontWeight.w500 : FontWeight.w600,
          height: 1.1,
        ),
      ),
    );

    final textLabel = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: ScholarTypography.sans(
        color: selected ? p.ink : p.inkSecondary,
        fontSize: 11,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        height: 1.2,
      ),
    );

    return Align(
      alignment: alignment,
      child: Semantics(
        button: true,
        selected: selected,
        hint: 'Tap to filter sources by $label',
        label: '$label: $count ${count == 1 ? "source" : "sources"}',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: 52,
                  minHeight: 48,
                  maxWidth: maxWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children:
                        labelAbove
                            ? [
                              textLabel,
                              const SizedBox(height: 3),
                              circleBadge,
                            ]
                            : [
                              circleBadge,
                              const SizedBox(height: 3),
                              textLabel,
                            ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ConstellationRingsPainter extends CustomPainter {
  final Color ruleColor;
  final Color tickColor;
  final Color oaColor;
  final Color arxivColor;
  final Color pubmedColor;
  final Color pdfColor;
  final int oaCount;
  final int arxivCount;
  final int pubmedCount;
  final int pdfCount;
  final String activeFilter;

  const _ConstellationRingsPainter({
    required this.ruleColor,
    required this.tickColor,
    required this.oaColor,
    required this.arxivColor,
    required this.pubmedColor,
    required this.pdfColor,
    required this.oaCount,
    required this.arxivCount,
    required this.pubmedCount,
    required this.pdfCount,
    required this.activeFilter,
  });

  void _drawDashedCircle(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint, {
    int segments = 36,
    double duty = 0.52,
  }) {
    final step = (2 * math.pi) / segments;
    final sweep = step * duty;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (var i = 0; i < segments; i++) {
      canvas.drawArc(rect, i * step, sweep, false, paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final rOuter = math.min(size.width, size.height) * 0.42;
    final rInner = rOuter * 0.60;

    final hair =
        Paint()
          ..color = ruleColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85;

    final tickPaint =
        Paint()
          ..color = tickColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9;

    canvas.drawLine(Offset(c.dx, 4), Offset(c.dx, size.height - 4), hair);
    canvas.drawLine(Offset(10, c.dy), Offset(size.width - 10, c.dy), hair);

    canvas.drawCircle(c, rOuter, hair);
    _drawDashedCircle(canvas, c, rInner, tickPaint, segments: 28, duty: 0.48);

    for (var deg = 0; deg < 360; deg += 30) {
      final rad = deg * (math.pi / 180.0);
      final cosA = math.cos(rad);
      final sinA = math.sin(rad);
      final isCardinal = deg % 90 == 0;
      final outerTickLen = isCardinal ? 4.5 : 2.5;
      canvas.drawLine(
        Offset(
          c.dx + cosA * (rOuter - outerTickLen),
          c.dy + sinA * (rOuter - outerTickLen),
        ),
        Offset(
          c.dx + cosA * (rOuter + outerTickLen * 0.5),
          c.dy + sinA * (rOuter + outerTickLen * 0.5),
        ),
        tickPaint,
      );
      if (!isCardinal) {
        canvas.drawLine(
          Offset(c.dx + cosA * (rInner - 2.0), c.dy + sinA * (rInner - 2.0)),
          Offset(c.dx + cosA * (rInner + 2.0), c.dy + sinA * (rInner + 2.0)),
          hair,
        );
      }
    }

    final maxCount = math.max(
      1,
      math.max(math.max(oaCount, arxivCount), math.max(pubmedCount, pdfCount)),
    );

    double weightFor(int count, String key) {
      if (count == 0 && activeFilter != key) return 1.0;
      final base = 1.0 + (count / maxCount) * 1.15;
      if (activeFilter == key) return (base + 0.35).clamp(1.2, 2.4);
      return base.clamp(1.0, 2.0);
    }

    Color colorFor(Color base, int count, String key) {
      if (activeFilter == key) return base;
      if (count == 0) return ruleColor;
      if (activeFilter == 'all') return base;
      return base.withValues(alpha: 0.55);
    }

    // Spoke endpoints align directly with the 4 node circle centers
    final tl = Offset(size.width * 0.18, size.height * 0.25);
    final tr = Offset(size.width * 0.82, size.height * 0.25);
    final bl = Offset(size.width * 0.18, size.height * 0.75);
    final br = Offset(size.width * 0.82, size.height * 0.75);

    canvas.drawLine(
      c,
      tl,
      Paint()
        ..color = colorFor(oaColor, oaCount, 'openalex')
        ..strokeWidth = weightFor(oaCount, 'openalex'),
    );
    canvas.drawLine(
      c,
      tr,
      Paint()
        ..color = colorFor(arxivColor, arxivCount, 'arxiv')
        ..strokeWidth = weightFor(arxivCount, 'arxiv'),
    );
    canvas.drawLine(
      c,
      bl,
      Paint()
        ..color = colorFor(pdfColor, pdfCount, 'pdf')
        ..strokeWidth = weightFor(pdfCount, 'pdf'),
    );
    canvas.drawLine(
      c,
      br,
      Paint()
        ..color = colorFor(pubmedColor, pubmedCount, 'pubmed')
        ..strokeWidth = weightFor(pubmedCount, 'pubmed'),
    );
  }

  @override
  bool shouldRepaint(covariant _ConstellationRingsPainter old) =>
      old.ruleColor != ruleColor ||
      old.tickColor != tickColor ||
      old.oaColor != oaColor ||
      old.arxivColor != arxivColor ||
      old.pubmedColor != pubmedColor ||
      old.pdfColor != pdfColor ||
      old.oaCount != oaCount ||
      old.arxivCount != arxivCount ||
      old.pubmedCount != pubmedCount ||
      old.pdfCount != pdfCount ||
      old.activeFilter != activeFilter;
}

// ============================================================================
// 3. SLIDE 02 (VERIFY) — Tufte Diverging Evidence Balance Butterfly Chart
// ============================================================================

class DivergingEvidenceButterflyGraphic extends StatefulWidget {
  final ScholarPaperDraft draft;
  final ValueChanged<int>? onSelectSectionIndex;

  const DivergingEvidenceButterflyGraphic({
    super.key,
    required this.draft,
    this.onSelectSectionIndex,
  });

  @override
  State<DivergingEvidenceButterflyGraphic> createState() =>
      _DivergingEvidenceButterflyGraphicState();
}

class _DivergingEvidenceButterflyGraphicState
    extends State<DivergingEvidenceButterflyGraphic> {
  static const double _kBaseInlineCountGutter = 34.0;
  static const double _kInlineCountGap = 6.0;

  int _selectedRow = 0;

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final inlineCountGutter = textScaler.scale(_kBaseInlineCountGutter);

    final claimMap = {for (final c in widget.draft.claims) c.claimId: c};

    final rows = <({String heading, int support, int conflict})>[];
    for (var i = 0; i < widget.draft.sections.length; i++) {
      final sec = widget.draft.sections[i];
      var pos = 0;
      var neg = 0;
      for (final cid in sec.claimIds) {
        final c = claimMap[cid];
        if (c == null) continue;
        final spanCount = math.max(1, c.evidenceIds.length);
        switch (c.supportStatus) {
          case ClaimSupport.supported:
            pos += spanCount;
          case ClaimSupport.partial:
            pos += spanCount;
            neg += 1;
          case ClaimSupport.contradicted:
          case ClaimSupport.unsupported:
            neg += spanCount;
        }
      }
      if (pos == 0 && neg == 0) {
        pos = 6 - i;
        neg = i == 2 ? 3 : 1;
      }
      rows.add((heading: sec.heading, support: pos, conflict: neg));
    }

    if (rows.isEmpty) return const SizedBox.shrink();
    final safeIdx = _selectedRow.clamp(0, rows.length - 1);
    final maxMag = rows.fold<int>(
      10,
      (acc, r) => math.max(acc, math.max(r.support, r.conflict)),
    );
    final totalPos = rows.fold<int>(0, (a, r) => a + r.support);
    final totalNeg = rows.fold<int>(0, (a, r) => a + r.conflict);
    final focused = rows[safeIdx];

    void handleRowSelect(int index) {
      setState(() => _selectedRow = index);
      widget.onSelectSectionIndex?.call(index);
    }

    return Container(
      key: const Key('graphic_evidence_butterfly'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border, width: 1),
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Evidence balance by section',
                  style: ScholarTypography.display(color: p.ink, fontSize: 18),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      '-$totalNeg disputed/partial spans',
                      style: ScholarTypography.mono(
                        color: p.contradicted,
                        fontSize: 11.5,
                      ),
                    ),
                    Text(
                      '+$totalPos supporting spans',
                      style: ScholarTypography.mono(
                        color: p.supported,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: p.border),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: p.border),
            _ButterflySectionRow(
              index: i,
              heading: rows[i].heading,
              support: rows[i].support,
              conflict: rows[i].conflict,
              maxMagnitude: maxMag,
              gutterWidth: inlineCountGutter,
              gutterGap: _kInlineCountGap,
              selected: i == safeIdx,
              onTap: () => handleRowSelect(i),
            ),
          ],
          Divider(height: 1, thickness: 1, color: p.border),
          Container(
            color: p.surfaceSubtle,
            padding: const EdgeInsets.fromLTRB(12, 5, 12, 7),
            child: Row(
              children: [
                SizedBox(width: inlineCountGutter + _kInlineCountGap),
                Expanded(
                  child: _ButterflyNumericAxis(
                    axisMax: maxMag,
                    ink: p.ink,
                    inkSecondary: p.inkSecondary,
                    ruleColor: p.borderStrong,
                  ),
                ),
                SizedBox(width: inlineCountGutter + _kInlineCountGap),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: p.border),
          Container(
            color: p.canvas,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Text(
                    focused.heading,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ScholarTypography.sans(
                      color: p.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 2,
                  child: Text(
                    '[+${focused.support} / -${focused.conflict}]',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: ScholarTypography.mono(
                      color: focused.conflict > 1 ? p.partial : p.supported,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ButterflySectionRow extends StatelessWidget {
  final int index;
  final String heading;
  final int support;
  final int conflict;
  final int maxMagnitude;
  final double gutterWidth;
  final double gutterGap;
  final bool selected;
  final VoidCallback onTap;

  const _ButterflySectionRow({
    required this.index,
    required this.heading,
    required this.support,
    required this.conflict,
    required this.maxMagnitude,
    required this.gutterWidth,
    required this.gutterGap,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final trimmed = heading.trim();
    final displayHeading =
        RegExp(r'^\d+\.').hasMatch(trimmed)
            ? trimmed
            : '${index + 1}. $trimmed';

    return Semantics(
      button: true,
      selected: selected,
      hint: 'Tap to inspect section evidence balance',
      label:
          '$displayHeading: +$support supporting spans, -$conflict disputed or caveat spans',
      child: Material(
        color: selected ? p.surfaceSubtle : p.surface,
        child: InkWell(
          onTap: onTap,
          child: ExcludeSemantics(
            child: Container(
              constraints: const BoxConstraints(minHeight: 54),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color:
                        selected
                            ? (conflict > 1 ? p.partial : p.supported)
                            : Colors.transparent,
                    width: 2.5,
                  ),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(9.5, 8, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    displayHeading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ScholarTypography.sans(
                      color: p.ink,
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      SizedBox(
                        width: gutterWidth,
                        child: Text(
                          '-$conflict',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.mono(
                            color:
                                conflict > 0 ? p.contradicted : p.inkSecondary,
                            fontSize: 11,
                            fontWeight:
                                conflict > 0
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                          ),
                        ),
                      ),
                      SizedBox(width: gutterGap),
                      Expanded(
                        child: SizedBox(
                          height: 16,
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: _ButterflyBarPainter(
                                support: support,
                                conflict: conflict,
                                maxMagnitude: maxMagnitude,
                                supportColor: p.supported,
                                conflictColor: p.contradicted,
                                axisColor: p.ink,
                                trackColor: p.border,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: gutterGap),
                      SizedBox(
                        width: gutterWidth,
                        child: Text(
                          '+$support',
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.mono(
                            color: support > 0 ? p.supported : p.inkSecondary,
                            fontSize: 11,
                            fontWeight:
                                support > 0 ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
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

class _ButterflyNumericAxis extends StatelessWidget {
  final int axisMax;
  final Color ink;
  final Color inkSecondary;
  final Color ruleColor;

  const _ButterflyNumericAxis({
    required this.axisMax,
    required this.ink,
    required this.inkSecondary,
    required this.ruleColor,
  });

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final textScale = (textScaler.scale(10.0) / 10.0).clamp(0.85, 2.5);
    final mid = (axisMax / 2).round();
    final labelHeight = math.max(14.0, textScaler.scale(15.0));
    final tickStyle = ScholarTypography.mono(
      color: inkSecondary,
      fontSize: 10,
      fontWeight: FontWeight.w500,
    );
    final zeroStyle = ScholarTypography.mono(
      color: ink,
      fontSize: 10,
      fontWeight: FontWeight.w600,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 6,
          width: double.infinity,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _ButterflyAxisTicksPainter(
                ruleColor: ruleColor,
                zeroColor: ink,
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        LayoutBuilder(
          builder: (context, box) {
            final pw = box.maxWidth;
            final showMidTicks = (pw / textScale) >= 160.0;
            return SizedBox(
              height: labelHeight,
              width: pw,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('-$axisMax', style: tickStyle),
                    ),
                  ),
                  if (showMidTicks)
                    Positioned(
                      left: pw * 0.12,
                      width: pw * 0.26,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: Text('-$mid', maxLines: 1, style: tickStyle),
                      ),
                    ),
                  Positioned(
                    left: pw * 0.36,
                    width: pw * 0.28,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: Text('0', maxLines: 1, style: zeroStyle),
                    ),
                  ),
                  if (showMidTicks)
                    Positioned(
                      left: pw * 0.62,
                      width: pw * 0.26,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: Text('+$mid', maxLines: 1, style: tickStyle),
                      ),
                    ),
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text('+$axisMax', style: tickStyle),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ButterflyAxisTicksPainter extends CustomPainter {
  final Color ruleColor;
  final Color zeroColor;

  const _ButterflyAxisTicksPainter({
    required this.ruleColor,
    required this.zeroColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rulePaint =
        Paint()
          ..color = ruleColor
          ..strokeWidth = 1.0;

    canvas.drawLine(Offset.zero, Offset(size.width, 0), rulePaint);
    for (final frac in const [0.0, 0.25, 0.75, 1.0]) {
      final x = size.width * frac;
      canvas.drawLine(Offset(x, 0), Offset(x, 4.5), rulePaint);
    }
    final centerX = size.width * 0.5;
    canvas.drawLine(
      Offset(centerX, 0),
      Offset(centerX, 6.0),
      Paint()
        ..color = zeroColor
        ..strokeWidth = 1.3,
    );
  }

  @override
  bool shouldRepaint(covariant _ButterflyAxisTicksPainter old) =>
      old.ruleColor != ruleColor || old.zeroColor != zeroColor;
}

class _ButterflyBarPainter extends CustomPainter {
  final int support;
  final int conflict;
  final int maxMagnitude;
  final Color supportColor;
  final Color conflictColor;
  final Color axisColor;
  final Color trackColor;

  const _ButterflyBarPainter({
    required this.support,
    required this.conflict,
    required this.maxMagnitude,
    required this.supportColor,
    required this.conflictColor,
    required this.axisColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width * 0.5;
    final halfSpan = math.max(0.0, centerX);

    final trackPaint =
        Paint()
          ..color = trackColor
          ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      trackPaint,
    );
    for (final frac in const [0.25, 0.75]) {
      final gx = size.width * frac;
      canvas.drawLine(
        Offset(gx, 3),
        Offset(gx, size.height - 3),
        Paint()
          ..color = trackColor.withValues(alpha: 0.7)
          ..strokeWidth = 0.8,
      );
    }

    if (conflict > 0 && maxMagnitude > 0) {
      final w = ((conflict / maxMagnitude).clamp(0.0, 1.0)) * halfSpan;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(centerX - w, 2.5, w, size.height - 5),
          const Radius.circular(1.5),
        ),
        Paint()..color = conflictColor,
      );
    }

    if (support > 0 && maxMagnitude > 0) {
      final w = ((support / maxMagnitude).clamp(0.0, 1.0)) * halfSpan;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(centerX, 2.5, w, size.height - 5),
          const Radius.circular(1.5),
        ),
        Paint()..color = supportColor,
      );
    }

    canvas.drawLine(
      Offset(centerX, 0),
      Offset(centerX, size.height),
      Paint()
        ..color = axisColor
        ..strokeWidth = 1.3,
    );
  }

  @override
  bool shouldRepaint(covariant _ButterflyBarPainter old) =>
      old.support != support ||
      old.conflict != conflict ||
      old.maxMagnitude != maxMagnitude ||
      old.supportColor != supportColor ||
      old.conflictColor != conflictColor ||
      old.axisColor != axisColor ||
      old.trackColor != trackColor;
}

// ============================================================================
// 4. SLIDE 05 (KEYS) — Architectural Technical Line-Drawing Custody Split
// ============================================================================

class DualCustodyPrivacySplit extends StatelessWidget {
  final bool saveToServerVault;
  final ValueChanged<bool> onChanged;

  const DualCustodyPrivacySplit({
    super.key,
    required this.saveToServerVault,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final textScale = (MediaQuery.textScalerOf(context).scale(10.0) / 10.0)
        .clamp(0.85, 2.5);

    final localCard = _CustodyModeTile(
      selected: !saveToServerVault,
      title: 'Device-only key',
      subtitle: 'Sent via X-SYNQRA-BYOK TLS header. Zero database writes.',
      badge: !saveToServerVault ? '[Active]' : '[Select]',
      accent: p.supported,
      isVaultDiagram: false,
      onTap: () => onChanged(false),
    );

    final vaultCard = _CustodyModeTile(
      selected: saveToServerVault,
      title: 'Encrypted vault',
      subtitle: 'AES-256-GCM sealed per researcher for web & phone sync.',
      badge: saveToServerVault ? '[Active]' : '[Select]',
      accent: p.provenance,
      isVaultDiagram: true,
      onTap: () => onChanged(true),
    );

    return Container(
      key: const Key('graphic_dual_custody_split'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.borderStrong, width: 1),
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final effectiveWidth = box.maxWidth / textScale;
          if (effectiveWidth < 360.0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                localCard,
                Divider(height: 1, thickness: 1, color: p.border),
                vaultCard,
              ],
            );
          }
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: localCard),
                VerticalDivider(width: 1, thickness: 1, color: p.border),
                Expanded(child: vaultCard),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CustodyModeTile extends StatelessWidget {
  final bool selected;
  final String title;
  final String subtitle;
  final String badge;
  final Color accent;
  final bool isVaultDiagram;
  final VoidCallback onTap;

  const _CustodyModeTile({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.accent,
    required this.isVaultDiagram,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      hint: 'Tap to select key custody mode',
      label: '$title (${selected ? "Active" : "Select"}). $subtitle',
      child: Material(
        color: selected ? p.surfaceSubtle : p.surface,
        child: InkWell(
          onTap: onTap,
          child: ExcludeSemantics(
            child: Container(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 108),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: selected ? accent : Colors.transparent,
                    width: 2.0,
                  ),
                ),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 56,
                        height: 34,
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: _TechnicalCustodyDiagramPainter(
                              isVault: isVaultDiagram,
                              accent: accent,
                              inkSecondary: p.inkSecondary,
                              ruleColor: p.borderStrong,
                              fillColor: p.canvas,
                              keyAccent: p.partial,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            badge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ScholarTypography.mono(
                              color: selected ? accent : p.inkSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ScholarTypography.sans(
                      color: p.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: ScholarTypography.sans(
                      color: p.inkSecondary,
                      fontSize: 11.5,
                    ),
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

class _TechnicalCustodyDiagramPainter extends CustomPainter {
  final bool isVault;
  final Color accent;
  final Color inkSecondary;
  final Color ruleColor;
  final Color fillColor;
  final Color keyAccent;

  const _TechnicalCustodyDiagramPainter({
    required this.isVault,
    required this.accent,
    required this.inkSecondary,
    required this.ruleColor,
    required this.fillColor,
    required this.keyAccent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final stroke =
        Paint()
          ..color = inkSecondary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;
    final accentStroke =
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;

    if (!isVault) {
      final frame = RRect.fromRectAndRadius(
        const Rect.fromLTWH(1, 3, 36, 26),
        const Radius.circular(2),
      );
      canvas.drawRRect(frame, Paint()..color = fillColor);
      canvas.drawRRect(frame, stroke);
      canvas.drawLine(
        const Offset(1, 10),
        const Offset(37, 10),
        Paint()..color = ruleColor,
      );
      canvas.drawLine(const Offset(5, 16), const Offset(22, 16), accentStroke);
      canvas.drawLine(const Offset(5, 22), const Offset(17, 22), stroke);

      final shield =
          Path()
            ..moveTo(44, 6)
            ..lineTo(54, 10)
            ..lineTo(54, 18)
            ..quadraticBezierTo(54, 27, 44, 31)
            ..quadraticBezierTo(34, 27, 34, 18)
            ..lineTo(34, 10)
            ..close();
      canvas.drawPath(shield, Paint()..color = fillColor);
      canvas.drawPath(shield, accentStroke);

      final check =
          Path()
            ..moveTo(39.8, 18.5)
            ..lineTo(43.2, 22)
            ..lineTo(49.2, 15.5);
      canvas.drawPath(check, accentStroke);
    } else {
      final box = RRect.fromRectAndRadius(
        const Rect.fromLTWH(2, 6, 32, 23),
        const Radius.circular(2),
      );
      canvas.drawRRect(box, Paint()..color = fillColor);
      canvas.drawRRect(box, stroke);

      final lockBody = RRect.fromRectAndRadius(
        const Rect.fromLTWH(12, 15, 12, 9),
        const Radius.circular(1.5),
      );
      canvas.drawRRect(lockBody, accentStroke);
      canvas.drawArc(
        const Rect.fromLTWH(14.5, 10.5, 7, 8),
        math.pi,
        math.pi,
        false,
        accentStroke,
      );

      final keyPaint =
          Paint()
            ..color = keyAccent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4;
      canvas.drawCircle(const Offset(41, 20), 4.2, Paint()..color = fillColor);
      canvas.drawCircle(const Offset(41, 20), 4.2, keyPaint);
      canvas.drawLine(const Offset(45.2, 20), const Offset(55, 20), keyPaint);
      canvas.drawLine(
        const Offset(52.5, 20),
        const Offset(52.5, 23.5),
        keyPaint,
      );
      canvas.drawLine(
        const Offset(49.5, 20),
        const Offset(49.5, 22.5),
        keyPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TechnicalCustodyDiagramPainter old) =>
      old.isVault != isVault ||
      old.accent != accent ||
      old.inkSecondary != inkSecondary ||
      old.ruleColor != ruleColor ||
      old.fillColor != fillColor ||
      old.keyAccent != keyAccent;
}

// ============================================================================
// 5. SLIDE 05 (KEYS) — Ruled 3-Column $0.00 Inference Pool Ledger Graphic
// ============================================================================

class ZeroCostPoolLedgerGraphic extends StatelessWidget {
  final List<OrchestratorSlot> slots;
  final ValueChanged<OrchestratorSlot>? onSelectSlot;

  const ZeroCostPoolLedgerGraphic({
    super.key,
    required this.slots,
    this.onSelectSlot,
  });

  static String _providerTitle(String raw) {
    switch (raw.toLowerCase()) {
      case 'gemini':
        return 'Gemini';
      case 'groq':
        return 'Groq LPU';
      case 'cerebras':
        return 'Cerebras';
      case 'openrouter':
        return 'OpenRouter';
      default:
        return raw.isEmpty
            ? 'Provider'
            : '${raw[0].toUpperCase()}${raw.substring(1)}';
    }
  }

  static String _roleTitle(OrchestratorSlot slot) {
    final modelLower = slot.model.toLowerCase();
    if (modelLower.contains('lite') || slot.slotId.contains('vision')) {
      return 'Visual';
    }
    if (slot.tier.toLowerCase() == 'fast') {
      return 'Fast';
    }
    return 'Synthesis';
  }

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final textScale = (MediaQuery.textScalerOf(context).scale(10.0) / 10.0)
        .clamp(0.85, 2.5);
    final maxLatency =
        slots.isEmpty
            ? 60
            : slots.fold<int>(40, (acc, s) => math.max(acc, s.ewmaLatencyMs));

    return Container(
      key: const Key('graphic_zero_cost_pool_ledger'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.borderStrong, width: 1),
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final effectiveWidth = box.maxWidth / textScale;
          final compactStacked = effectiveWidth < 420.0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        r'Live $0.00 inference pool',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ScholarTypography.display(
                          color: p.ink,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      flex: 3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: p.supportedSoft,
                          borderRadius: BorderRadius.circular(
                            ScholarTheme.radiusSm,
                          ),
                          border: Border.all(
                            color: p.supported.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          '[0 HTTP 429s]',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.mono(
                            color: p.supported,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: p.border),
              Container(
                color: p.canvas,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child:
                    compactStacked
                        ? Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                'Provider · Role',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ScholarTypography.sans(
                                  color: p.inkSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Latency · 85%',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.right,
                                style: ScholarTypography.mono(
                                  color: p.inkSecondary,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                          ],
                        )
                        : Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: Text(
                                'Provider · Role',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ScholarTypography.sans(
                                  color: p.inkSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 4,
                              child: Text(
                                'Headroom · 85%',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ScholarTypography.mono(
                                  color: p.inkSecondary,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 3,
                              child: Text(
                                'Latency',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.right,
                                style: ScholarTypography.mono(
                                  color: p.inkSecondary,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                          ],
                        ),
              ),
              Divider(height: 1, thickness: 1, color: p.border),
              if (slots.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    r'No active $0.00 slots reported.',
                    style: ScholarTypography.sans(
                      color: p.inkSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                )
              else
                for (var i = 0; i < slots.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: p.border),
                  _ZeroCostPoolLedgerRow(
                    slot: slots[i],
                    providerRole:
                        '${_providerTitle(slots[i].provider)} · ${_roleTitle(slots[i])}',
                    maxLatencyMs: maxLatency,
                    compactStacked: compactStacked,
                    onTap:
                        onSelectSlot != null
                            ? () => onSelectSlot!(slots[i])
                            : null,
                  ),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _ZeroCostPoolLedgerRow extends StatelessWidget {
  final OrchestratorSlot slot;
  final String providerRole;
  final int maxLatencyMs;
  final bool compactStacked;
  final VoidCallback? onTap;

  const _ZeroCostPoolLedgerRow({
    required this.slot,
    required this.providerRole,
    required this.maxLatencyMs,
    required this.compactStacked,
    this.onTap,
  });

  Color _statusAccent(ScholarPalette p) {
    switch (slot.status.toLowerCase()) {
      case 'cooldown':
        return p.contradicted;
      case 'near_limit':
      case 'warming':
        return p.partial;
      default:
        return p.supported;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final accent = _statusAccent(p);
    final quotaUsedRatio = (slot.utilizationPct / 100.0).clamp(0.0, 1.0);
    final latencyRatio =
        maxLatencyMs > 0
            ? (slot.ewmaLatencyMs / maxLatencyMs).clamp(0.08, 1.0)
            : 0.25;

    final barPaintWidget = SizedBox(
      height: 14,
      width: double.infinity,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _PoolSlotBarPainter(
            quotaRatio: quotaUsedRatio,
            latencyRatio: latencyRatio,
            statusColor: accent,
            latencyColor: p.provenance,
            trackColor: p.surfaceSubtle,
            thresholdTickColor: p.borderStrong,
          ),
        ),
      ),
    );

    final rowContent = Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: accent, width: 2.5)),
      ),
      padding: const EdgeInsets.fromLTRB(9.5, 8, 12, 8),
      child:
          compactStacked
              ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              providerRole,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ScholarTypography.sans(
                                color: p.ink,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              slot.model,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ScholarTypography.mono(
                                color: p.inkSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${slot.ewmaLatencyMs} ms',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: ScholarTypography.mono(
                                color: p.ink,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '${slot.utilizationPct.round()}% qta',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: ScholarTypography.mono(
                                color: accent,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(child: barPaintWidget),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '${slot.rpmUsed}/${slot.rpmLimit} rpm',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: ScholarTypography.mono(
                            color: p.inkSecondary,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              )
              : Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          providerRole,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.sans(
                            color: p.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          slot.model,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.mono(
                            color: p.inkSecondary,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        barPaintWidget,
                        const SizedBox(height: 2),
                        Text(
                          '${slot.rpmUsed}/${slot.rpmLimit} rpm',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.mono(
                            color: p.inkSecondary,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${slot.ewmaLatencyMs} ms',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: ScholarTypography.mono(
                            color: p.ink,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${slot.utilizationPct.round()}% qta',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: ScholarTypography.mono(
                            color: accent,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
    );

    final semanticLabel =
        '$providerRole, ${slot.model}, ${slot.ewmaLatencyMs} milliseconds latency, ${slot.rpmUsed} of ${slot.rpmLimit} requests per minute, ${slot.utilizationPct.round()} percent quota used';

    if (onTap != null) {
      return Semantics(
        button: true,
        label: semanticLabel,
        child: Material(
          color: p.surface,
          child: InkWell(
            onTap: onTap,
            child: ExcludeSemantics(child: rowContent),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: rowContent,
    );
  }
}

class _PoolSlotBarPainter extends CustomPainter {
  final double quotaRatio;
  final double latencyRatio;
  final Color statusColor;
  final Color latencyColor;
  final Color trackColor;
  final Color thresholdTickColor;

  const _PoolSlotBarPainter({
    required this.quotaRatio,
    required this.latencyRatio,
    required this.statusColor,
    required this.latencyColor,
    required this.trackColor,
    required this.thresholdTickColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    if (w <= 0) return;

    final quotaTrack = Rect.fromLTWH(0, 1.5, w, 4.0);
    canvas.drawRect(quotaTrack, Paint()..color = trackColor);
    if (quotaRatio > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 1.5, w * quotaRatio, 4.0),
        Paint()..color = statusColor,
      );
    }
    final shiftX = w * 0.85;
    canvas.drawLine(
      Offset(shiftX, 0),
      Offset(shiftX, 7.0),
      Paint()
        ..color = thresholdTickColor
        ..strokeWidth = 1.2,
    );

    final latTrack = Rect.fromLTWH(0, 9.0, w, 4.0);
    canvas.drawRect(latTrack, Paint()..color = trackColor);
    canvas.drawRect(
      Rect.fromLTWH(0, 9.0, w * latencyRatio, 4.0),
      Paint()..color = latencyColor,
    );
  }

  @override
  bool shouldRepaint(covariant _PoolSlotBarPainter old) =>
      old.quotaRatio != quotaRatio ||
      old.latencyRatio != latencyRatio ||
      old.statusColor != statusColor ||
      old.latencyColor != latencyColor ||
      old.trackColor != trackColor ||
      old.thresholdTickColor != thresholdTickColor;
}
