import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/scholar_theme.dart';
import '../../../domain/models/scholar_models.dart';
import '../../providers/scholar_studio_provider.dart';
import '../../widgets/scholar_brand_motion.dart';
import '../../widgets/scholar_infographics.dart';

class ResearchStudioScreen extends StatefulWidget {
  const ResearchStudioScreen({super.key});

  @override
  State<ResearchStudioScreen> createState() => _ResearchStudioScreenState();
}

class _ResearchStudioScreenState extends State<ResearchStudioScreen> {
  late final TextEditingController _questionController;
  String? _validationHint;

  @override
  void initState() {
    super.initState();
    _questionController = TextEditingController();
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _handleStartRun(ScholarStudioProvider studio) async {
    final trimmed = _questionController.text.trim();
    if (trimmed.length < 5) {
      setState(() {
        _validationHint =
            'Enter at least 5 characters defining a falsifiable research objective.';
      });
      return;
    }
    if (_validationHint != null) {
      setState(() {
        _validationHint = null;
      });
    }
    FocusScope.of(context).unfocus();
    await studio.startBoundedResearchRun(trimmed);
  }

  Future<void> _openEditManuscriptDialog(
    BuildContext context,
    ScholarStudioProvider studio,
    ScholarPaperDraft draft,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return _EditManuscriptDialog(
          draft: draft,
          onSave: (updatedTitle, updatedSections) async {
            await studio.saveDraftEdits(
              title: updatedTitle,
              sections: updatedSections,
            );
          },
        );
      },
    );
  }

  Future<void> _handleExportFormat(
    BuildContext context,
    ScholarStudioProvider studio,
    ExportFormatId format,
  ) async {
    final draft = studio.activeDraft;
    final isApproved =
        draft != null &&
        (draft.isApproved || draft.reviewStatus.toLowerCase() == 'approved');
    if (!isApproved) return;

    try {
      final payload = await studio.generateExportPayload(format);
      try {
        await Clipboard.setData(ClipboardData(text: payload));
      } catch (_) {}
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) {
          return _ExportPreviewDialog(
            format: format,
            draftTitle: draft.title,
            payload: payload,
          );
        },
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  void _openProvenanceBottomSheet(
    BuildContext context,
    ScholarStudioProvider studio,
    ScholarClaim claim,
  ) {
    final spans = studio.evidenceForClaim(claim);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final palette = ScholarPalette.of(sheetContext);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.42,
          maxChildSize: 0.94,
          builder: (ctx, scrollController) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 36,
                    height: 2,
                    decoration: BoxDecoration(
                      color: palette.borderStrong,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Claim-to-evidence provenance',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ScholarTypography.display(
                                color: palette.ink,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '[${claim.claimId} · ${spans.length} span${spans.length == 1 ? '' : 's'}]',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ScholarTypography.mono(
                                color: palette.provenance,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close provenance sheet',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: Icon(
                          Icons.close,
                          size: 19,
                          color: palette.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(color: palette.border, height: 1, thickness: 1),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                    children: [
                      _ProvenanceClaimSummaryHeader(claim: claim),
                      const SizedBox(height: 12),
                      _EvidenceSpanList(spans: spans, sources: studio.sources),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final studio = context.watch<ScholarStudioProvider>();
    final palette = ScholarPalette.of(context);
    final draft = studio.activeDraft;

    ScholarClaim? highlightedClaim;
    if (draft != null && studio.highlightedClaimId != null) {
      for (final c in draft.claims) {
        if (c.claimId == studio.highlightedClaimId) {
          highlightedClaim = c;
          break;
        }
      }
    }

    return Material(
      color: palette.canvas,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWideDesktop = constraints.maxWidth >= 1024;
          final horizontalPad = constraints.maxWidth < 600 ? 14.0 : 24.0;

          final mainColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StudioEditorialHeader(studio: studio),
              const SizedBox(height: 14),
              _BoundedRunComposerCard(
                studio: studio,
                questionController: _questionController,
                validationHint: _validationHint,
                onClearValidation: () {
                  if (_validationHint != null) {
                    setState(() => _validationHint = null);
                  }
                },
                onStartRun: () => _handleStartRun(studio),
              ),
              if (studio.isSubmittingRun) ...[
                const SizedBox(height: 14),
                const ScholarLoadingStageCard(
                  variant: ScholarLoadingVariant.synthesisPipeline,
                  title: 'Executing bounded multi-agent synthesis',
                  subtitle:
                      'Decomposing sub-questions, retrieving verifiable spans, and auditing claim grounding…',
                  badge: '[PIPELINE · LIVE]',
                ),
              ],
              if (studio.activeRun != null) ...[
                const SizedBox(height: 14),
                _LiveRunStatusCard(
                  run: studio.activeRun!,
                  events: studio.runEvents,
                ),
              ],
              if (draft != null) ...[
                const SizedBox(height: 14),
                DivergingEvidenceButterflyGraphic(
                  draft: draft,
                  onSelectSectionIndex: (index) {
                    if (index >= 0 && index < draft.sections.length) {
                      final ids = draft.sections[index].claimIds;
                      if (ids.isNotEmpty) {
                        studio.highlightClaim(ids.first);
                      }
                    }
                  },
                ),
                const SizedBox(height: 14),
                _ManuscriptFolioCard(
                  draft: draft,
                  highlightedClaimId: studio.highlightedClaimId,
                  onEditManuscript:
                      () => _openEditManuscriptDialog(context, studio, draft),
                  onSelectClaimId: (claimId) => studio.highlightClaim(claimId),
                ),
                const SizedBox(height: 16),
                _ClaimVerificationMatrixCard(
                  studio: studio,
                  draft: draft,
                  showInlineEvidence: !isWideDesktop,
                  onOpenBottomSheet:
                      (claim) =>
                          _openProvenanceBottomSheet(context, studio, claim),
                ),
                const SizedBox(height: 16),
                _ReviewGateAndExportCard(
                  draft: draft,
                  onApprove: () => studio.reviewActiveDraft('approved'),
                  onReject: () => studio.reviewActiveDraft('rejected'),
                  onExport: (fmt) => _handleExportFormat(context, studio, fmt),
                ),
              ],
              const SizedBox(height: 24),
            ],
          );

          if (!isWideDesktop) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                14,
                horizontalPad,
                24,
              ),
              child: mainColumn,
            );
          }

          final gutterWidth = (constraints.maxWidth * 0.33).clamp(328.0, 392.0);

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(horizontalPad, 20, 18, 28),
                  child: mainColumn,
                ),
              ),
              Container(
                width: gutterWidth,
                decoration: BoxDecoration(
                  color: palette.surface,
                  border: Border(
                    left: BorderSide(color: palette.border, width: 1),
                  ),
                ),
                child: _PinnedProvenanceColumn(
                  studio: studio,
                  draft: draft,
                  highlightedClaim: highlightedClaim,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Semantic Helpers & Architectural Ledger Controls
// ---------------------------------------------------------------------------

class _ClaimVisualSpec {
  final IconData icon;
  final Color fg;
  final Color bg;
  final Color spine;
  final String label;

  const _ClaimVisualSpec({
    required this.icon,
    required this.fg,
    required this.bg,
    required this.spine,
    required this.label,
  });

  static _ClaimVisualSpec resolve(ClaimSupport status, ScholarPalette palette) {
    switch (status) {
      case ClaimSupport.supported:
        return _ClaimVisualSpec(
          icon: Icons.verified_outlined,
          fg: palette.supported,
          bg: palette.supportedSoft,
          spine: palette.supported,
          label: 'Supported',
        );
      case ClaimSupport.partial:
        return _ClaimVisualSpec(
          icon: Icons.rule_outlined,
          fg: palette.partial,
          bg: palette.partialSoft,
          spine: palette.partial,
          label: 'Partial',
        );
      case ClaimSupport.contradicted:
        return _ClaimVisualSpec(
          icon: Icons.gpp_bad_outlined,
          fg: palette.contradicted,
          bg: palette.contradictedSoft,
          spine: palette.contradicted,
          label: 'Contradicted',
        );
      case ClaimSupport.unsupported:
        return _ClaimVisualSpec(
          icon: Icons.help_outline,
          fg: palette.inkSecondary,
          bg: palette.surfaceSubtle,
          spine: palette.borderStrong,
          label: 'Unsupported',
        );
    }
  }
}

class _ReviewStatusSpec {
  final IconData icon;
  final Color fg;
  final Color bg;
  final String label;

  const _ReviewStatusSpec({
    required this.icon,
    required this.fg,
    required this.bg,
    required this.label,
  });

  static _ReviewStatusSpec resolve(
    String reviewStatus,
    ScholarPalette palette,
  ) {
    switch (reviewStatus.toLowerCase()) {
      case 'approved':
        return _ReviewStatusSpec(
          icon: Icons.verified_outlined,
          fg: palette.supported,
          bg: palette.supportedSoft,
          label: 'Approved',
        );
      case 'rejected':
        return _ReviewStatusSpec(
          icon: Icons.gpp_bad_outlined,
          fg: palette.contradicted,
          bg: palette.contradictedSoft,
          label: 'Rejected',
        );
      default:
        return _ReviewStatusSpec(
          icon: Icons.pending_actions_outlined,
          fg: palette.partial,
          bg: palette.partialSoft,
          label: 'Needs review',
        );
    }
  }
}

String _sentenceCaseToken(String raw) {
  final cleaned = raw.trim().replaceAll('_', ' ');
  if (cleaned.isEmpty) return 'Active';
  return '${cleaned[0].toUpperCase()}${cleaned.substring(1).toLowerCase()}';
}

/// Crisp 4px architectural secondary button with guaranteed >= 48x48dp target.
class _ScholarLedgerButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final Color? accentColor;
  final bool emphasizedBorder;
  final bool? selected;

  const _ScholarLedgerButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.accentColor,
    this.emphasizedBorder = false,
    this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final enabled = onPressed != null;
    final fg = !enabled ? palette.inkSecondary : (accentColor ?? palette.ink);
    final borderColor =
        !enabled
            ? palette.border
            : (emphasizedBorder && accentColor != null
                ? accentColor!
                : (accentColor?.withValues(alpha: 0.65) ??
                    palette.borderStrong));
    final radius = BorderRadius.circular(ScholarTheme.radiusMd);

    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: enabled ? palette.surface : palette.surfaceSubtle,
            borderRadius: radius,
            border: Border.all(
              color: borderColor,
              width: emphasizedBorder ? 1.5 : 1.0,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: onPressed,
              child: ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(
                          icon,
                          size: 16,
                          color:
                              !enabled
                                  ? palette.inkSecondary
                                  : (accentColor ?? palette.inkSecondary),
                        ),
                        const SizedBox(width: 7),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.sans(
                            color: fg,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            height: 1.2,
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
      ),
    );
  }
}

class _MonoBracketTag extends StatelessWidget {
  final String text;
  final Color fg;
  final Color bg;
  final Color borderColor;

  const _MonoBracketTag({
    required this.text,
    required this.fg,
    required this.bg,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ScholarTypography.mono(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Editorial Studio Header
// ---------------------------------------------------------------------------

class _StudioEditorialHeader extends StatelessWidget {
  final ScholarStudioProvider studio;

  const _StudioEditorialHeader({required this.studio});

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final workspace = studio.activeWorkspace;
    final draft = studio.activeDraft;
    final totalClaims = draft?.claims.length ?? 0;
    final groundedClaims =
        draft?.claims.where((c) => c.evidenceIds.isNotEmpty).length ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
        border: Border.all(color: palette.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: palette.supported, width: 2.5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 11, 14, 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _MonoBracketTag(
                    text: '[Bounded synthesis]',
                    fg: palette.supported,
                    bg: palette.supportedSoft,
                    borderColor: palette.supported.withValues(alpha: 0.4),
                  ),
                  _MonoBracketTag(
                    text: '[${studio.sources.length} sources]',
                    fg: palette.inkSecondary,
                    bg: palette.surfaceSubtle,
                    borderColor: palette.border,
                  ),
                  if (draft != null)
                    _MonoBracketTag(
                      text: '[$groundedClaims/$totalClaims claims audited]',
                      fg: palette.provenance,
                      bg: palette.provenanceSoft,
                      borderColor: palette.provenance.withValues(alpha: 0.4),
                    ),
                ],
              ),
            ),
            Divider(color: palette.border, height: 1, thickness: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    workspace.title,
                    style: ScholarTypography.display(
                      color: palette.ink,
                      fontSize: 22,
                    ),
                  ),
                  if (workspace.description != null &&
                      workspace.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      workspace.description!,
                      style: ScholarTypography.sans(
                        color: palette.inkSecondary,
                        fontSize: 13,
                        height: 1.44,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 1. Bounded Literature Synthesis Composer & Budget Ledger
// ---------------------------------------------------------------------------

class _BoundedRunComposerCard extends StatelessWidget {
  final ScholarStudioProvider studio;
  final TextEditingController questionController;
  final String? validationHint;
  final VoidCallback onClearValidation;
  final VoidCallback onStartRun;

  const _BoundedRunComposerCard({
    required this.studio,
    required this.questionController,
    required this.validationHint,
    required this.onClearValidation,
    required this.onStartRun,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final isRunning = studio.activeRun?.isActive == true;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
        border: Border.all(color: palette.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 11),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Bounded literature synthesis',
                  style: ScholarTypography.display(
                    color: palette.ink,
                    fontSize: 18,
                  ),
                ),
                Text(
                  '[${studio.maxSourcesBudget} src · ${studio.maxToolCallsBudget} steps]',
                  style: ScholarTypography.mono(
                    color: palette.inkSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: palette.border, height: 1, thickness: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Decomposes your inquiry into falsifiable sub-questions, enforces strict retrieval caps, and audits every claim against verbatim evidence spans.',
                  style: ScholarTypography.sans(
                    color: palette.inkSecondary,
                    fontSize: 13,
                    height: 1.44,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('input_research_question'),
                  controller: questionController,
                  minLines: 2,
                  maxLines: 4,
                  onChanged: (_) => onClearValidation(),
                  onSubmitted: (_) => onStartRun(),
                  style: ScholarTypography.sans(
                    color: palette.ink,
                    fontSize: 13.5,
                  ),
                  decoration: InputDecoration(
                    hintText:
                        'Define a falsifiable research question for multi-source synthesis…',
                    hintMaxLines: 2,
                    errorText: validationHint,
                  ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, box) {
                    final textScale = MediaQuery.textScalerOf(context).scale(1);
                    final sideBySide = (box.maxWidth / textScale) >= 560;
                    final sourcesStepper = _BudgetStepperTile(
                      label: 'Max sources',
                      subtitle: '[3–50 records]',
                      value: studio.maxSourcesBudget,
                      min: 3,
                      max: 50,
                      decrementKey: const Key('btn_dec_max_sources'),
                      incrementKey: const Key('btn_inc_max_sources'),
                      onChanged: (next) => studio.setBudgets(maxSources: next),
                    );
                    final toolCallsStepper = _BudgetStepperTile(
                      label: 'Max tool calls',
                      subtitle: '[4–50 steps]',
                      value: studio.maxToolCallsBudget,
                      min: 4,
                      max: 50,
                      decrementKey: const Key('btn_dec_max_tool_calls'),
                      incrementKey: const Key('btn_inc_max_tool_calls'),
                      onChanged:
                          (next) => studio.setBudgets(maxToolCalls: next),
                    );

                    if (sideBySide) {
                      return Row(
                        children: [
                          Expanded(child: sourcesStepper),
                          const SizedBox(width: 10),
                          Expanded(child: toolCallsStepper),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        sourcesStepper,
                        const SizedBox(height: 8),
                        toolCallsStepper,
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          Divider(color: palette.border, height: 1, thickness: 1),
          Container(
            color: palette.canvas,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: LayoutBuilder(
              builder: (context, footerBox) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final fullWidthRun =
                    !isRunning && (footerBox.maxWidth / textScale) < 520;
                final startBtn = ScholarActionButton(
                  key: const Key('btn_start_research_run'),
                  expand: fullWidthRun,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  onPressed: studio.isSubmittingRun ? null : onStartRun,
                  leading:
                      studio.isSubmittingRun
                          ? ScholarLaserGlyph(
                            size: 15,
                            color: palette.onPrimary,
                          )
                          : null,
                  icon:
                      studio.isSubmittingRun ? null : Icons.play_arrow_outlined,
                  label: 'Start research run',
                );
                if (fullWidthRun) {
                  return startBtn;
                }
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    startBtn,
                    if (isRunning)
                      _ScholarLedgerButton(
                        key: const Key('btn_cancel_research_run'),
                        onPressed: studio.cancelActiveRun,
                        icon: Icons.stop_circle_outlined,
                        accentColor: palette.contradicted,
                        emphasizedBorder: true,
                        label: 'Cancel run',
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

class _BudgetStepperTile extends StatelessWidget {
  final String label;
  final String subtitle;
  final int value;
  final int min;
  final int max;
  final Key decrementKey;
  final Key incrementKey;
  final ValueChanged<int> onChanged;

  const _BudgetStepperTile({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.min,
    required this.max,
    required this.decrementKey,
    required this.incrementKey,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final canDec = value > min;
    final canInc = value < max;
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return LayoutBuilder(
      builder: (context, box) {
        final stackRows = (box.maxWidth / textScale) < 280;

        Widget buildStepperCluster({required bool fullWidth}) {
          final valueCell = Container(
            constraints: const BoxConstraints(minWidth: 34),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              border: Border.symmetric(
                vertical: BorderSide(color: palette.border, width: 1),
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              '$value',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ScholarTypography.mono(
                color: palette.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          );

          return Container(
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
              border: Border.all(color: palette.borderStrong, width: 1),
            ),
            child: Row(
              mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
              children: [
                IconButton(
                  key: decrementKey,
                  tooltip: 'Decrease $label',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: canDec ? () => onChanged(value - 1) : null,
                  icon: Icon(
                    Icons.remove,
                    size: 17,
                    color:
                        canDec
                            ? palette.ink
                            : palette.inkSecondary.withValues(alpha: 0.4),
                  ),
                ),
                if (fullWidth) Expanded(child: valueCell) else valueCell,
                IconButton(
                  key: incrementKey,
                  tooltip: 'Increase $label',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: canInc ? () => onChanged(value + 1) : null,
                  icon: Icon(
                    Icons.add,
                    size: 17,
                    color:
                        canInc
                            ? palette.ink
                            : palette.inkSecondary.withValues(alpha: 0.4),
                  ),
                ),
              ],
            ),
          );
        }

        if (stackRows) {
          return Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
              border: Border.all(color: palette.border, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      label,
                      style: ScholarTypography.sans(
                        color: palette.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: ScholarTypography.mono(
                        color: palette.inkSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                buildStepperCluster(fullWidth: true),
              ],
            ),
          );
        }

        return Container(
          padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
          decoration: BoxDecoration(
            color: palette.surfaceSubtle,
            borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
            border: Border.all(color: palette.border, width: 1),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ScholarTypography.sans(
                        color: palette.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ScholarTypography.mono(
                        color: palette.inkSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              buildStepperCluster(fullWidth: false),
            ],
          ),
        );
      },
    );
  }
}

class _LiveRunStatusCard extends StatelessWidget {
  final ScholarResearchRun run;
  final List<ScholarRunEvent> events;

  const _LiveRunStatusCard({required this.run, required this.events});

  ({IconData icon, Color fg, Color bg}) _statusStyle(ScholarPalette palette) {
    if (run.isActive) {
      return (icon: Icons.sync, fg: palette.primary, bg: palette.primarySoft);
    }
    switch (run.status.toLowerCase()) {
      case 'completed':
        return (
          icon: Icons.verified_outlined,
          fg: palette.supported,
          bg: palette.supportedSoft,
        );
      case 'cancelled':
      case 'failed':
        return (
          icon: Icons.gpp_bad_outlined,
          fg: palette.contradicted,
          bg: palette.contradictedSoft,
        );
      default:
        return (
          icon: Icons.info_outline,
          fg: palette.provenance,
          bg: palette.provenanceSoft,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final statusVisual = _statusStyle(palette);

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
        border: Border.all(color: palette.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 11),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Synthesis run telemetry',
                  style: ScholarTypography.display(
                    color: palette.ink,
                    fontSize: 18,
                  ),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _MonoBracketTag(
                      text: '[${_sentenceCaseToken(run.status)}]',
                      fg: statusVisual.fg,
                      bg: statusVisual.bg,
                      borderColor: statusVisual.fg.withValues(alpha: 0.4),
                    ),
                    _MonoBracketTag(
                      text: '[${run.reflectionRounds} rounds]',
                      fg: palette.ink,
                      bg: palette.surfaceSubtle,
                      borderColor: palette.border,
                    ),
                    _MonoBracketTag(
                      text: '[${run.maxSources} src · ${run.maxToolCalls} max]',
                      fg: palette.inkSecondary,
                      bg: palette.surfaceSubtle,
                      borderColor: palette.border,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(color: palette.border, height: 1, thickness: 1),
          Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: statusVisual.fg, width: 2.5),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  run.question,
                  style: ScholarTypography.manuscript(
                    color: palette.ink,
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),
                if (run.subQuestions.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Decomposed sub-questions',
                    style: ScholarTypography.sans(
                      color: palette.inkSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (var i = 0; i < run.subQuestions.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '[0${i + 1}]',
                            style: ScholarTypography.mono(
                              color: palette.supported,
                              fontSize: 11.5,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              run.subQuestions[i],
                              style: ScholarTypography.sans(
                                color: palette.ink,
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
          Divider(color: palette.border, height: 1, thickness: 1),
          Container(
            color: palette.surfaceSubtle,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Execution event ledger',
                  style: ScholarTypography.sans(
                    color: palette.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '[${events.length} events]',
                  style: ScholarTypography.mono(
                    color: palette.inkSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: palette.border, height: 1, thickness: 1),
          if (events.isEmpty)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'Awaiting synthesis execution events…',
                style: ScholarTypography.sans(
                  color: palette.inkSecondary,
                  fontSize: 13,
                ),
              ),
            )
          else
            for (var i = 0; i < events.length; i++) ...[
              if (i > 0)
                Divider(color: palette.border, height: 1, thickness: 1),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '[#${events[i].eventId}]',
                      style: ScholarTypography.mono(
                        color: palette.provenance,
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            events[i].summary,
                            style: ScholarTypography.sans(
                              color: palette.ink,
                              fontSize: 12.5,
                              height: 1.38,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '[${events[i].eventType}]',
                            style: ScholarTypography.mono(
                              color: palette.inkSecondary,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Synthesized Manuscript Folio
// ---------------------------------------------------------------------------

class _ManuscriptFolioCard extends StatelessWidget {
  final ScholarPaperDraft draft;
  final String? highlightedClaimId;
  final VoidCallback onEditManuscript;
  final ValueChanged<String> onSelectClaimId;

  const _ManuscriptFolioCard({
    required this.draft,
    required this.highlightedClaimId,
    required this.onEditManuscript,
    required this.onSelectClaimId,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final reviewSpec = _ReviewStatusSpec.resolve(draft.reviewStatus, palette);
    final claimsById = {for (final c in draft.claims) c.claimId: c};

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
        border: Border.all(color: palette.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: reviewSpec.bg,
                        borderRadius: BorderRadius.circular(
                          ScholarTheme.radiusSm,
                        ),
                        border: Border.all(
                          color: reviewSpec.fg.withValues(alpha: 0.35),
                          width: 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(color: reviewSpec.fg, width: 2.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              reviewSpec.icon,
                              size: 14,
                              color: reviewSpec.fg,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                reviewSpec.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ScholarTypography.sans(
                                  color: reviewSpec.fg,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    _MonoBracketTag(
                      text: '[v${draft.version}]',
                      fg: palette.ink,
                      bg: palette.surfaceSubtle,
                      borderColor: palette.border,
                    ),
                    _MonoBracketTag(
                      text:
                          '[${draft.sections.length} sec · ${draft.claims.length} claims]',
                      fg: palette.inkSecondary,
                      bg: palette.surfaceSubtle,
                      borderColor: palette.border,
                    ),
                  ],
                ),
                _ScholarLedgerButton(
                  key: const Key('btn_edit_manuscript'),
                  onPressed: onEditManuscript,
                  icon: Icons.edit_note_outlined,
                  label: 'Edit manuscript',
                ),
              ],
            ),
          ),
          Divider(color: palette.border, height: 1, thickness: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Text(
                draft.title,
                style: ScholarTypography.display(
                  color: palette.ink,
                  fontSize: 23,
                  height: 1.24,
                ),
              ),
            ),
          ),
          for (var i = 0; i < draft.sections.length; i++) ...[
            Divider(color: palette.border, height: 1, thickness: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
              child: _ManuscriptSectionBlock(
                section: draft.sections[i],
                claimsById: claimsById,
                highlightedClaimId: highlightedClaimId,
                onSelectClaimId: onSelectClaimId,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ManuscriptSectionBlock extends StatelessWidget {
  final ScholarPaperSection section;
  final Map<String, ScholarClaim> claimsById;
  final String? highlightedClaimId;
  final ValueChanged<String> onSelectClaimId;

  const _ManuscriptSectionBlock({
    required this.section,
    required this.claimsById,
    required this.highlightedClaimId,
    required this.onSelectClaimId,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          section.heading,
          style: ScholarTypography.display(
            color: palette.ink,
            fontSize: 18,
            height: 1.26,
          ),
        ),
        if (section.needsResearcherInput) ...[
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: palette.partialSoft,
              borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
              border: Border.all(
                color: palette.partial.withValues(alpha: 0.35),
                width: 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: palette.partial, width: 2.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.rate_review_outlined,
                    size: 15,
                    color: palette.partial,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Researcher verification requested for this section',
                      style: ScholarTypography.sans(
                        color: palette.partial,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 9),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Text(
            section.content,
            style: ScholarTypography.manuscript(
              color: palette.ink,
              fontSize: 15.5,
              height: 1.58,
            ),
          ),
        ),
        if (section.claimIds.isNotEmpty) ...[
          const SizedBox(height: 11),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final claimId in section.claimIds)
                _SectionClaimAnchorButton(
                  claimId: claimId,
                  claim: claimsById[claimId],
                  isSelected: highlightedClaimId == claimId,
                  onTap: () => onSelectClaimId(claimId),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SectionClaimAnchorButton extends StatelessWidget {
  final String claimId;
  final ScholarClaim? claim;
  final bool isSelected;
  final VoidCallback onTap;

  const _SectionClaimAnchorButton({
    required this.claimId,
    required this.claim,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final spec =
        claim != null
            ? _ClaimVisualSpec.resolve(claim!.supportStatus, palette)
            : _ClaimVisualSpec(
              icon: Icons.help_outline,
              fg: palette.inkSecondary,
              bg: palette.surfaceSubtle,
              spine: palette.borderStrong,
              label: 'Unlinked',
            );

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$claimId, ${spec.label}',
      child: Material(
        color: isSelected ? spec.bg : palette.surfaceSubtle,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
          side: BorderSide(
            color: isSelected ? spec.fg : palette.border,
            width: isSelected ? 1.4 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: spec.spine, width: 2.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(spec.icon, size: 14, color: spec.fg),
                    const SizedBox(width: 6),
                    Text(
                      '[$claimId]',
                      style: ScholarTypography.mono(
                        color: palette.ink,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        spec.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ScholarTypography.sans(
                          color: spec.fg,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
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

// ---------------------------------------------------------------------------
// Claim Verification Ledger & Provenance Spine
// ---------------------------------------------------------------------------

class _ClaimVerificationMatrixCard extends StatelessWidget {
  final ScholarStudioProvider studio;
  final ScholarPaperDraft draft;
  final bool showInlineEvidence;
  final ValueChanged<ScholarClaim> onOpenBottomSheet;

  const _ClaimVerificationMatrixCard({
    required this.studio,
    required this.draft,
    required this.showInlineEvidence,
    required this.onOpenBottomSheet,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final activeFilter = studio.claimFilter;
    final filteredClaims =
        activeFilter == null
            ? draft.claims
            : draft.claims
                .where((c) => c.supportStatus == activeFilter)
                .toList();

    int countFor(ClaimSupport status) =>
        draft.claims.where((c) => c.supportStatus == status).length;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
        border: Border.all(color: palette.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Claim verification ledger',
                      style: ScholarTypography.display(
                        color: palette.ink,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      '[${filteredClaims.length}/${draft.claims.length} claims]',
                      style: ScholarTypography.mono(
                        color: palette.provenance,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  'Select any claim to highlight its provenance spine and inspect verbatim page and character-offset spans.',
                  style: ScholarTypography.sans(
                    color: palette.inkSecondary,
                    fontSize: 13,
                    height: 1.42,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _MatrixFilterChipButton(
                      label: 'All',
                      count: draft.claims.length,
                      icon: Icons.layers_outlined,
                      fgColor: palette.ink,
                      bgColor: palette.surfaceSubtle,
                      accentColor: palette.supported,
                      isSelected: activeFilter == null,
                      onTap: () => studio.setClaimFilter(null),
                    ),
                    for (final support in ClaimSupport.values)
                      Builder(
                        builder: (context) {
                          final spec = _ClaimVisualSpec.resolve(
                            support,
                            palette,
                          );
                          return _MatrixFilterChipButton(
                            label: spec.label,
                            count: countFor(support),
                            icon: spec.icon,
                            fgColor: spec.fg,
                            bgColor: spec.bg,
                            accentColor: spec.spine,
                            isSelected: activeFilter == support,
                            onTap: () => studio.setClaimFilter(support),
                          );
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          Divider(color: palette.border, height: 1, thickness: 1),
          if (filteredClaims.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.filter_alt_off_outlined,
                    size: 17,
                    color: palette.inkSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No claims match the selected verification filter.',
                      style: ScholarTypography.sans(
                        color: palette.inkSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            for (var i = 0; i < filteredClaims.length; i++) ...[
              if (i > 0)
                Divider(color: palette.border, height: 1, thickness: 1),
              _ClaimMatrixRowCard(
                claim: filteredClaims[i],
                spans: studio.evidenceForClaim(filteredClaims[i]),
                sources: studio.sources,
                isHighlighted:
                    studio.highlightedClaimId == filteredClaims[i].claimId,
                showInlineEvidence: showInlineEvidence,
                onTap: () => studio.highlightClaim(filteredClaims[i].claimId),
                onOpenSheet: () => onOpenBottomSheet(filteredClaims[i]),
              ),
            ],
        ],
      ),
    );
  }
}

class _MatrixFilterChipButton extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Color fgColor;
  final Color bgColor;
  final Color accentColor;
  final bool isSelected;
  final VoidCallback onTap;

  const _MatrixFilterChipButton({
    required this.label,
    required this.count,
    required this.icon,
    required this.fgColor,
    required this.bgColor,
    required this.accentColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label, $count ${count == 1 ? 'claim' : 'claims'}',
      child: Material(
        color: isSelected ? bgColor : palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
          side: BorderSide(
            color: isSelected ? accentColor : palette.border,
            width: 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: isSelected ? accentColor : Colors.transparent,
                      width: 2.0,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 14,
                      color: isSelected ? fgColor : palette.inkSecondary,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ScholarTypography.sans(
                          color: isSelected ? fgColor : palette.ink,
                          fontSize: 12.5,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '[$count]',
                      style: ScholarTypography.mono(
                        color: isSelected ? fgColor : palette.inkSecondary,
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

class _ClaimMatrixRowCard extends StatelessWidget {
  final ScholarClaim claim;
  final List<EvidenceSpanItem> spans;
  final List<ScholarSource> sources;
  final bool isHighlighted;
  final bool showInlineEvidence;
  final VoidCallback onTap;
  final VoidCallback onOpenSheet;

  const _ClaimMatrixRowCard({
    required this.claim,
    required this.spans,
    required this.sources,
    required this.isHighlighted,
    required this.showInlineEvidence,
    required this.onTap,
    required this.onOpenSheet,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final spec = _ClaimVisualSpec.resolve(claim.supportStatus, palette);

    return AnimatedContainer(
      duration: ScholarTheme.motionFast(context),
      decoration: BoxDecoration(
        color:
            isHighlighted
                ? palette.provenanceSoft.withValues(alpha: 0.32)
                : palette.surface,
        border: Border(left: BorderSide(color: spec.spine, width: 2.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            selected: isHighlighted,
            label:
                '${claim.claimId}, ${spec.label}, ${spans.length} evidence ${spans.length == 1 ? 'span' : 'spans'}. ${claim.text}',
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: Key('claim_card_${claim.claimId}'),
                onTap: onTap,
                child: ExcludeSemantics(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '[${claim.claimId}]',
                                style: ScholarTypography.mono(
                                  color: palette.ink,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: spec.bg,
                                  borderRadius: BorderRadius.circular(
                                    ScholarTheme.radiusSm,
                                  ),
                                  border: Border.all(
                                    color: spec.fg.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(spec.icon, size: 13, color: spec.fg),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        spec.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ScholarTypography.sans(
                                          color: spec.fg,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _MonoBracketTag(
                                text:
                                    '[${spans.length} span${spans.length == 1 ? '' : 's'}]',
                                fg: palette.inkSecondary,
                                bg: palette.surfaceSubtle,
                                borderColor: palette.border,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 720),
                            child: Text(
                              claim.text,
                              style: ScholarTypography.manuscript(
                                color: palette.ink,
                                fontSize: 15.5,
                                height: 1.56,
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
          ),
          if (showInlineEvidence && isHighlighted) ...[
            Divider(color: palette.border, height: 1, thickness: 1),
            Container(
              color: palette.canvas,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '[Linked provenance spans · ${spans.length}]',
                        style: ScholarTypography.mono(
                          color: palette.provenance,
                          fontSize: 11.5,
                        ),
                      ),
                      _ScholarLedgerButton(
                        onPressed: onOpenSheet,
                        icon: Icons.open_in_new,
                        label: 'Inspect sheet',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _EvidenceSpanList(spans: spans, sources: sources),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PinnedProvenanceColumn extends StatelessWidget {
  final ScholarStudioProvider studio;
  final ScholarPaperDraft? draft;
  final ScholarClaim? highlightedClaim;

  const _PinnedProvenanceColumn({
    required this.studio,
    required this.draft,
    required this.highlightedClaim,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final activeClaim =
        highlightedClaim ??
        (draft != null && draft!.claims.isNotEmpty
            ? draft!.claims.first
            : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 13),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: palette.border, width: 1)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Provenance spine',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ScholarTypography.display(
                    color: palette.ink,
                    fontSize: 18,
                  ),
                ),
              ),
              if (activeClaim != null) ...[
                const SizedBox(width: 8),
                Text(
                  '[${activeClaim.claimId}]',
                  style: ScholarTypography.mono(
                    color: palette.provenance,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child:
              activeClaim == null
                  ? Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      'Select a synthesized claim to inspect linked page and character-offset evidence spans.',
                      style: ScholarTypography.sans(
                        color: palette.inkSecondary,
                        fontSize: 13,
                        height: 1.44,
                      ),
                    ),
                  )
                  : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ProvenanceClaimSummaryHeader(claim: activeClaim),
                        const SizedBox(height: 12),
                        _EvidenceSpanList(
                          spans: studio.evidenceForClaim(activeClaim),
                          sources: studio.sources,
                        ),
                      ],
                    ),
                  ),
        ),
      ],
    );
  }
}

class _ProvenanceClaimSummaryHeader extends StatelessWidget {
  final ScholarClaim claim;

  const _ProvenanceClaimSummaryHeader({required this.claim});

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final spec = _ClaimVisualSpec.resolve(claim.supportStatus, palette);

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
        border: Border.all(color: palette.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: spec.spine, width: 2.5)),
        ),
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '[${claim.claimId}]',
                  style: ScholarTypography.mono(
                    color: palette.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: spec.bg,
                    borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
                    border: Border.all(color: spec.fg.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(spec.icon, size: 13, color: spec.fg),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          spec.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.sans(
                            color: spec.fg,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              claim.text,
              style: ScholarTypography.manuscript(
                color: palette.ink,
                fontSize: 15,
                height: 1.56,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EvidenceSpanList extends StatelessWidget {
  final List<EvidenceSpanItem> spans;
  final List<ScholarSource> sources;

  const _EvidenceSpanList({required this.spans, required this.sources});

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final sourceMap = {for (final s in sources) s.sourceId: s};

    if (spans.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
          border: Border.all(color: palette.border, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: palette.borderStrong, width: 2.5),
            ),
          ),
          padding: const EdgeInsets.all(13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScholarEdgeSchematic(
                kind: ScholarEdgeKind.unverifiedClaimSpan,
                size: 40,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'No corroborating workspace evidence spans are linked to this claim. Verify primary sources or revise manuscript wording before approval.',
                  style: ScholarTypography.sans(
                    color: palette.inkSecondary,
                    fontSize: 12.5,
                    height: 1.44,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < spans.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Builder(
            builder: (context) {
              final span = spans[i];
              final src = sourceMap[span.sourceId];
              return Container(
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
                  border: Border.all(color: palette.border, width: 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 9),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _MonoBracketTag(
                                text: '[${span.evidenceId}]',
                                fg: palette.provenance,
                                bg: palette.provenanceSoft,
                                borderColor: palette.provenance.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                              _MonoBracketTag(
                                text: '[${_sentenceCaseToken(span.modality)}]',
                                fg: palette.inkSecondary,
                                bg: palette.surfaceSubtle,
                                borderColor: palette.border,
                              ),
                              if (span.confidence != null)
                                Text(
                                  '[${(span.confidence! * 100).round()}% conf]',
                                  style: ScholarTypography.mono(
                                    color: palette.supported,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Text(
                            src?.title ?? span.sourceId,
                            style: ScholarTypography.sans(
                              color: palette.ink,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '[${span.locatorLabel}]',
                            style: ScholarTypography.mono(
                              color: palette.inkSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(color: palette.border, height: 1, thickness: 1),
                    Container(
                      decoration: BoxDecoration(
                        color: palette.surfaceSubtle.withValues(alpha: 0.45),
                        border: Border(
                          left: BorderSide(
                            color: palette.provenance,
                            width: 2.5,
                          ),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
                      child: Text(
                        span.text,
                        style: ScholarTypography.manuscript(
                          color: palette.ink,
                          fontSize: 14.5,
                          height: 1.56,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Human-in-the-Loop Researcher Review Gate & 4-Format Architectural Bar
// ---------------------------------------------------------------------------

class _ReviewGateAndExportCard extends StatelessWidget {
  final ScholarPaperDraft draft;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final ValueChanged<ExportFormatId> onExport;

  const _ReviewGateAndExportCard({
    required this.draft,
    required this.onApprove,
    required this.onReject,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final isApproved =
        draft.isApproved || draft.reviewStatus.toLowerCase() == 'approved';
    final isRejected =
        draft.isRejected || draft.reviewStatus.toLowerCase() == 'rejected';
    final gateColor =
        isApproved
            ? palette.supported
            : (isRejected ? palette.contradicted : palette.partial);
    final gateSoft =
        isApproved
            ? palette.supportedSoft
            : (isRejected ? palette.contradictedSoft : palette.partialSoft);

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
        border: Border.all(color: palette.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Review gate & publication export',
                      style: ScholarTypography.display(
                        color: palette.ink,
                        fontSize: 18,
                      ),
                    ),
                    _MonoBracketTag(
                      text:
                          isApproved
                              ? '[Export unlocked]'
                              : (isRejected
                                  ? '[Revision required]'
                                  : '[Sign-off pending]'),
                      fg: gateColor,
                      bg: gateSoft,
                      borderColor: gateColor.withValues(alpha: 0.4),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  'Human-in-the-loop governance holds publication export until a researcher explicitly verifies and approves the draft.',
                  style: ScholarTypography.sans(
                    color: palette.inkSecondary,
                    fontSize: 13,
                    height: 1.42,
                  ),
                ),
                const SizedBox(height: 13),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    MergeSemantics(
                      child: Semantics(
                        selected: isApproved,
                        child: ScholarActionButton(
                          key: const Key('btn_approve_draft'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 16,
                          ),
                          onPressed: onApprove,
                          icon:
                              isApproved
                                  ? Icons.check_rounded
                                  : Icons.task_alt_outlined,
                          label:
                              isApproved ? 'Draft approved' : 'Approve draft',
                        ),
                      ),
                    ),
                    _ScholarLedgerButton(
                      key: const Key('btn_reject_draft'),
                      onPressed: onReject,
                      icon: Icons.gpp_bad_outlined,
                      accentColor:
                          isRejected ? palette.contradicted : palette.ink,
                      emphasizedBorder: isRejected,
                      selected: isRejected,
                      label: isRejected ? 'Draft rejected' : 'Reject draft',
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(color: palette.border, height: 1, thickness: 1),
          Container(
            color: palette.canvas,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ScholarAttentionShake(
                  triggerKey: isRejected ? 'quarantined' : null,
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    child: Container(
                      decoration: BoxDecoration(
                        color: gateSoft,
                        borderRadius: BorderRadius.circular(
                          ScholarTheme.radiusSm,
                        ),
                        border: Border.all(
                          color: gateColor.withValues(alpha: 0.35),
                          width: 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(color: gateColor, width: 2.5),
                          ),
                        ),
                        child: Row(
                          children: [
                            if (isRejected) ...[
                              const ScholarEdgeSchematic(
                                kind: ScholarEdgeKind.manuscriptQuarantined,
                                size: 32,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Icon(
                              isApproved
                                  ? Icons.lock_open_outlined
                                  : Icons.lock_outline,
                              size: 18,
                              color: gateColor,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isApproved
                                    ? 'Publication export unlocked — select a format to copy to clipboard and preview.'
                                    : (isRejected
                                        ? 'Draft quarantined — revise unsupported or contradicted claims before re-approving export.'
                                        : 'Approve draft above to unlock publication export formats.'),
                                style: ScholarTypography.sans(
                                  color: gateColor,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  height: 1.36,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _ExportSegmentedBar(isApproved: isApproved, onExport: onExport),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExportSegmentedBar extends StatelessWidget {
  final bool isApproved;
  final ValueChanged<ExportFormatId> onExport;

  const _ExportSegmentedBar({required this.isApproved, required this.onExport});

  IconData _formatIcon(ExportFormatId fmt) {
    switch (fmt) {
      case ExportFormatId.markdown:
        return Icons.description_outlined;
      case ExportFormatId.docx:
        return Icons.article_outlined;
      case ExportFormatId.latex:
        return Icons.functions_outlined;
      case ExportFormatId.bibtex:
        return Icons.menu_book_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    const formats = ExportFormatId.values;

    return Container(
      decoration: BoxDecoration(
        color: isApproved ? palette.surface : palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
        border: Border.all(
          color: isApproved ? palette.borderStrong : palette.border,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, box) {
          final fourAcross = (box.maxWidth / textScale) >= 520;
          if (fourAcross) {
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < formats.length; i++) ...[
                    if (i > 0)
                      VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: palette.border,
                      ),
                    Expanded(
                      child: _ExportSegmentCell(
                        format: formats[i],
                        icon: _formatIcon(formats[i]),
                        enabled: isApproved,
                        onTap: () => onExport(formats[i]),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _ExportSegmentCell(
                        format: formats[0],
                        icon: _formatIcon(formats[0]),
                        enabled: isApproved,
                        onTap: () => onExport(formats[0]),
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: palette.border,
                    ),
                    Expanded(
                      child: _ExportSegmentCell(
                        format: formats[1],
                        icon: _formatIcon(formats[1]),
                        enabled: isApproved,
                        onTap: () => onExport(formats[1]),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: palette.border),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _ExportSegmentCell(
                        format: formats[2],
                        icon: _formatIcon(formats[2]),
                        enabled: isApproved,
                        onTap: () => onExport(formats[2]),
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: palette.border,
                    ),
                    Expanded(
                      child: _ExportSegmentCell(
                        format: formats[3],
                        icon: _formatIcon(formats[3]),
                        enabled: isApproved,
                        onTap: () => onExport(formats[3]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ExportSegmentCell extends StatelessWidget {
  final ExportFormatId format;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _ExportSegmentCell({
    required this.format,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final fg = enabled ? palette.ink : palette.inkSecondary;

    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Export ${format.label} (.${format.ext})',
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('btn_export_${format.wire}'),
          onTap: enabled ? onTap : null,
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 15,
                      color:
                          enabled ? palette.provenance : palette.inkSecondary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        format.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ScholarTypography.sans(
                          color: fg,
                          fontSize: 12.5,
                          fontWeight:
                              enabled ? FontWeight.w600 : FontWeight.w400,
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

// ---------------------------------------------------------------------------
// Edit Manuscript Modal Dialog
// ---------------------------------------------------------------------------

class _EditManuscriptDialog extends StatefulWidget {
  final ScholarPaperDraft draft;
  final Future<void> Function(String title, List<ScholarPaperSection> sections)
  onSave;

  const _EditManuscriptDialog({required this.draft, required this.onSave});

  @override
  State<_EditManuscriptDialog> createState() => _EditManuscriptDialogState();
}

class _EditManuscriptDialogState extends State<_EditManuscriptDialog> {
  late final TextEditingController _titleController;
  late final List<TextEditingController> _headingControllers;
  late final List<TextEditingController> _contentControllers;
  late final ScrollController _scrollController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _titleController = TextEditingController(text: widget.draft.title);
    _headingControllers = [
      for (final s in widget.draft.sections)
        TextEditingController(text: s.heading),
    ];
    _contentControllers = [
      for (final s in widget.draft.sections)
        TextEditingController(text: s.content),
    ];
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _titleController.dispose();
    for (final c in _headingControllers) {
      c.dispose();
    }
    for (final c in _contentControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    final updatedSections = <ScholarPaperSection>[
      for (var i = 0; i < widget.draft.sections.length; i++)
        widget.draft.sections[i].copyWith(
          heading:
              _headingControllers[i].text.trim().isEmpty
                  ? widget.draft.sections[i].heading
                  : _headingControllers[i].text.trim(),
          content: _contentControllers[i].text.trim(),
        ),
    ];
    final nextTitle =
        _titleController.text.trim().isEmpty
            ? widget.draft.title
            : _titleController.text.trim();
    await widget.onSave(nextTitle, updatedSections);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (!_isSaving) {
            Navigator.of(context).maybePop();
          }
        },
      },
      child: Focus(
        autofocus: true,
        child: Dialog(
          backgroundColor: palette.surface,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 20,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ScholarTheme.radiusLg),
            side: BorderSide(color: palette.borderStrong, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680, maxHeight: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Edit manuscript draft',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.display(
                            color: palette.ink,
                            fontSize: 19,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '[v${widget.draft.version}]',
                        style: ScholarTypography.mono(
                          color: palette.inkSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Close editor',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed:
                            _isSaving
                                ? null
                                : () => Navigator.of(context).pop(),
                        icon: Icon(
                          Icons.close,
                          size: 19,
                          color: palette.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(color: palette.border, height: 1, thickness: 1),
                Expanded(
                  child: Scrollbar(
                    controller: _scrollController,
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Manuscript title',
                            style: ScholarTypography.sans(
                              color: palette.ink,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            key: const Key('input_edit_draft_title'),
                            controller: _titleController,
                            minLines: 1,
                            maxLines: 2,
                            style: ScholarTypography.display(
                              color: palette.ink,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 16),
                          for (
                            var i = 0;
                            i < widget.draft.sections.length;
                            i++
                          ) ...[
                            Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: palette.surfaceSubtle,
                                borderRadius: BorderRadius.circular(
                                  ScholarTheme.radiusSm,
                                ),
                                border: Border.all(
                                  color: palette.border,
                                  width: 1,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border(
                                    left: BorderSide(
                                      color: palette.provenance,
                                      width: 2.5,
                                    ),
                                  ),
                                ),
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '[Section 0${i + 1}] Heading',
                                      style: ScholarTypography.mono(
                                        color: palette.inkSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextField(
                                      key: Key('input_edit_section_heading_$i'),
                                      controller: _headingControllers[i],
                                      minLines: 1,
                                      maxLines: 2,
                                      style: ScholarTypography.sans(
                                        color: palette.ink,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      '[Section 0${i + 1}] Manuscript prose',
                                      style: ScholarTypography.mono(
                                        color: palette.inkSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextField(
                                      key: Key('input_edit_section_content_$i'),
                                      controller: _contentControllers[i],
                                      minLines: 3,
                                      maxLines: null,
                                      keyboardType: TextInputType.multiline,
                                      style: ScholarTypography.manuscript(
                                        color: palette.ink,
                                        fontSize: 15,
                                        height: 1.56,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Divider(color: palette.border, height: 1, thickness: 1),
                Container(
                  color: palette.canvas,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.end,
                    children: [
                      _ScholarLedgerButton(
                        onPressed:
                            _isSaving
                                ? null
                                : () => Navigator.of(context).pop(),
                        label: 'Cancel',
                      ),
                      ScholarActionButton(
                        key: const Key('btn_save_manuscript_edits'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 16,
                        ),
                        onPressed: _isSaving ? null : _submit,
                        icon: Icons.save_outlined,
                        label: 'Save changes',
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

// ---------------------------------------------------------------------------
// Export Preview Modal Dialog
// ---------------------------------------------------------------------------

class _ExportPreviewDialog extends StatefulWidget {
  final ExportFormatId format;
  final String draftTitle;
  final String payload;

  const _ExportPreviewDialog({
    required this.format,
    required this.draftTitle,
    required this.payload,
  });

  @override
  State<_ExportPreviewDialog> createState() => _ExportPreviewDialogState();
}

class _ExportPreviewDialogState extends State<_ExportPreviewDialog> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () {
          Navigator.of(context).maybePop();
        },
      },
      child: Focus(
        autofocus: true,
        child: Dialog(
          backgroundColor: palette.surface,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 20,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ScholarTheme.radiusLg),
            side: BorderSide(color: palette.borderStrong, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680, maxHeight: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${widget.format.label} export preview',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.display(
                            color: palette.ink,
                            fontSize: 19,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '[.${widget.format.ext}]',
                        style: ScholarTypography.mono(
                          color: palette.supported,
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Close export preview',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          Icons.close,
                          size: 19,
                          color: palette.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(color: palette.border, height: 1, thickness: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _MonoBracketTag(
                        text: '[Copied to clipboard]',
                        fg: palette.supported,
                        bg: palette.supportedSoft,
                        borderColor: palette.supported.withValues(alpha: 0.4),
                      ),
                      Text(
                        widget.draftTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ScholarTypography.sans(
                          color: palette.inkSecondary,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(color: palette.border, height: 1, thickness: 1),
                Expanded(
                  child: Container(
                    color: palette.surfaceSubtle,
                    child: Scrollbar(
                      controller: _scrollController,
                      thumbVisibility: true,
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(14),
                        child: SelectableText(
                          widget.payload,
                          style: ScholarTypography.mono(
                            color: palette.ink,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Divider(color: palette.border, height: 1, thickness: 1),
                Container(
                  color: palette.canvas,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  alignment: Alignment.centerRight,
                  child: ScholarActionButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    label: 'Close preview',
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
