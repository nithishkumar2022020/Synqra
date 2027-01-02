import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/scholar_theme.dart';
import '../../../domain/models/scholar_models.dart';
import '../../providers/scholar_studio_provider.dart';
import '../../widgets/scholar_brand_motion.dart';
import '../../widgets/scholar_infographics.dart';

class GroundedChatScreen extends StatefulWidget {
  final VoidCallback onOpenLibrary;

  const GroundedChatScreen({super.key, required this.onOpenLibrary});

  @override
  State<GroundedChatScreen> createState() => _GroundedChatScreenState();
}

class _GroundedChatScreenState extends State<GroundedChatScreen> {
  static const List<String> _showcasePrompts = <String>[
    'Compare d=5 vs d=7 logical error suppression',
    'What limits neural syndrome decoder latency?',
    'How do cosmic-ray bursts affect Pauli noise models?',
  ];

  static const List<String> _liveAssistantPrompts = <String>[
    'What are the latest advances in retrieval-augmented generation faithfulness?',
    'Compare mRNA lipid nanoparticle delivery mechanisms in recent trials',
    'Summarize scaling laws for test-time compute in reasoning models',
  ];

  final TextEditingController _promptController = TextEditingController();
  final FocusNode _promptFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  String? _copiedMessageId;
  int _lastObservedMessageCount = 0;
  String? _lastObservedThreadId;

  @override
  void dispose() {
    _promptController.dispose();
    _promptFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _syncScrollOnNewTurn(ScholarStudioProvider studio) {
    final threadChanged = _lastObservedThreadId != studio.activeThread.threadId;
    final countIncreased = studio.messages.length > _lastObservedMessageCount;
    _lastObservedThreadId = studio.activeThread.threadId;
    _lastObservedMessageCount = studio.messages.length;

    if (!countIncreased || threadChanged) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      final duration = ScholarTheme.motionStandard(context);
      if (duration == Duration.zero) {
        _scrollController.jumpTo(target);
      } else {
        _scrollController.animateTo(
          target,
          duration: duration,
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _submitPrompt(
    ScholarStudioProvider studio, [
    String? presetPrompt,
  ]) async {
    if (studio.isStreamingReply) return;
    final raw = presetPrompt ?? _promptController.text;
    final clean = raw.trim();
    if (clean.isEmpty) return;

    if (presetPrompt == null) {
      _promptController.clear();
    }
    await studio.sendGroundedPrompt(clean);
  }

  Future<void> _copyText(
    BuildContext context, {
    required String text,
    String? messageId,
    String confirmation = 'Synthesis copied to clipboard.',
  }) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    if (messageId != null) {
      setState(() => _copiedMessageId = messageId);
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(confirmation),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  _ResolvedProvenanceMeta _resolveCitationMeta(
    ScholarStudioProvider studio,
    ScholarCitation citation,
  ) {
    EvidenceSpanItem? matchedSpan;
    for (final ev in studio.activeEvidence) {
      final sameSource =
          citation.sourceId != null && ev.sourceId == citation.sourceId;
      final samePage = citation.page != null && ev.page == citation.page;
      if (sameSource && (citation.page == null || samePage)) {
        matchedSpan = ev;
        break;
      }
    }
    if (matchedSpan == null && citation.page != null) {
      for (final ev in studio.activeEvidence) {
        if (ev.page == citation.page) {
          matchedSpan = ev;
          break;
        }
      }
    }

    ScholarSource? matchedSource;
    if (citation.sourceId != null) {
      for (final src in studio.sources) {
        if (src.sourceId == citation.sourceId) {
          matchedSource = src;
          break;
        }
      }
    }

    return _ResolvedProvenanceMeta.from(
      citation: citation,
      span: matchedSpan,
      source: matchedSource,
    );
  }

  void _handleCitationTap(
    BuildContext context,
    ScholarStudioProvider studio,
    ScholarCitation citation, {
    required bool isWide,
  }) {
    HapticFeedback.selectionClick();
    studio.selectCitation(citation);
    if (!isWide) {
      final meta = _resolveCitationMeta(studio, citation);
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: ScholarPalette.of(context).borderStrong,
            width: 1,
          ),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(ScholarTheme.radiusMd),
          ),
        ),
        builder: (sheetContext) {
          return _CitationEvidenceSheet(
            key: const Key('sheet_citation_evidence'),
            citation: citation,
            meta: meta,
            onCopyExcerpt: () {
              _copyText(
                context,
                text: citation.excerpt,
                confirmation: 'Verbatim excerpt copied to clipboard.',
              );
            },
            onInspectLibrary: () {
              Navigator.of(sheetContext).pop();
              widget.onOpenLibrary();
            },
          );
        },
      );
    }
  }

  ScholarMessage? _latestAssistantMessage(List<ScholarMessage> messages) {
    for (var i = messages.length - 1; i >= 0; i--) {
      if (messages[i].role == 'assistant') {
        return messages[i];
      }
    }
    return null;
  }

  List<ScholarCitation> _gutterCitations(ScholarStudioProvider studio) {
    ScholarMessage? latestWithCitations;
    for (var i = studio.messages.length - 1; i >= 0; i--) {
      final msg = studio.messages[i];
      if (msg.role == 'assistant' && msg.citations.isNotEmpty) {
        latestWithCitations = msg;
        break;
      }
    }
    final base = latestWithCitations?.citations ?? const <ScholarCitation>[];
    final selected = studio.selectedCitation;
    if (selected == null) return base;

    final alreadyIncluded = base.any(
      (c) => c.index == selected.index && c.filename == selected.filename,
    );
    if (alreadyIncluded) return base;
    return <ScholarCitation>[selected, ...base];
  }

  @override
  Widget build(BuildContext context) {
    final studio = context.watch<ScholarStudioProvider>();
    final palette = ScholarPalette.of(context);
    _syncScrollOnNewTurn(studio);

    final latestAssistant = _latestAssistantMessage(studio.messages);

    return ColoredBox(
      color: palette.canvas,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 1024;
          final compactPadding = constraints.maxWidth < 480 ? 12.0 : 20.0;

          final conversationPane = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ThreadAndScopeStrip(
                studio: studio,
                onOpenLibrary: widget.onOpenLibrary,
                horizontalPadding: compactPadding,
              ),
              if (studio.errorBanner != null)
                _ErrorBanner(
                  message: studio.errorBanner!,
                  onDismiss: studio.clearError,
                  horizontalPadding: compactPadding,
                ),
              Expanded(
                child:
                    studio.messages.isEmpty
                        ? _EmptyThreadView(
                          starterPrompts:
                              studio.authMode == 'showcase'
                                  ? _showcasePrompts
                                  : _liveAssistantPrompts,
                          scopedCount: studio.selectedSourceIds.length,
                          totalSources: studio.sources.length,
                          autoSearchEnabled: studio.autoSearchLiterature,
                          horizontalPadding: compactPadding,
                          onSelectPrompt:
                              (prompt) => _submitPrompt(studio, prompt),
                        )
                        : ListView.separated(
                          controller: _scrollController,
                          cacheExtent: 720,
                          padding: EdgeInsets.symmetric(
                            horizontal: compactPadding,
                            vertical: 14,
                          ),
                          itemCount: studio.messages.length + 1,
                          separatorBuilder:
                              (_, _) => const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Align(
                                alignment: Alignment.topCenter,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 780,
                                  ),
                                  child: RepaintBoundary(
                                    child: ProvenanceMapGraphic(
                                      citations:
                                          latestAssistant?.citations ??
                                          const [],
                                      selectedCitation: studio.selectedCitation,
                                      onSelectCitation:
                                          (cit) => _handleCitationTap(
                                            context,
                                            studio,
                                            cit,
                                            isWide: isWide,
                                          ),
                                    ),
                                  ),
                                ),
                              );
                            }

                            final msgIndex = index - 1;
                            final msg = studio.messages[msgIndex];
                            final isLatestAssistant =
                                latestAssistant?.messageId == msg.messageId;
                            final turnNumber = (msgIndex ~/ 2) + 1;

                            return Align(
                              alignment: Alignment.topCenter,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 780,
                                ),
                                child: SizedBox(
                                  width: double.infinity,
                                  child:
                                      msg.role == 'user'
                                          ? _UserInquiryBlock(
                                            message: msg,
                                            turnNumber: turnNumber,
                                          )
                                          : _AssistantManuscriptCard(
                                            message: msg,
                                            isLatestAssistant:
                                                isLatestAssistant,
                                            isStreaming:
                                                isLatestAssistant &&
                                                studio.isStreamingReply,
                                            isCopied:
                                                _copiedMessageId ==
                                                msg.messageId,
                                            selectedCitation:
                                                studio.selectedCitation,
                                            resolveMeta:
                                                (cit) => _resolveCitationMeta(
                                                  studio,
                                                  cit,
                                                ),
                                            onCopyAnswer:
                                                () => _copyText(
                                                  context,
                                                  text: msg.content,
                                                  messageId: msg.messageId,
                                                ),
                                            onCitationTap:
                                                (cit) => _handleCitationTap(
                                                  context,
                                                  studio,
                                                  cit,
                                                  isWide: isWide,
                                                ),
                                          ),
                                ),
                              ),
                            );
                          },
                        ),
              ),
              _GroundedPromptComposer(
                controller: _promptController,
                focusNode: _promptFocusNode,
                isStreaming: studio.isStreamingReply,
                horizontalPadding: compactPadding,
                compactButton: constraints.maxWidth < 460,
                compactHint: constraints.maxWidth < 580,
                onSend: () => _submitPrompt(studio),
              ),
            ],
          );

          if (!isWide) {
            return conversationPane;
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 8, child: conversationPane),
              Container(width: 1, color: palette.border),
              SizedBox(
                width: 348,
                child: _CitedProvenanceGutter(
                  citations: _gutterCitations(studio),
                  selectedCitation: studio.selectedCitation,
                  resolveMeta: (cit) => _resolveCitationMeta(studio, cit),
                  onSelectCitation: studio.selectCitation,
                  onCopyExcerpt:
                      (excerpt) => _copyText(
                        context,
                        text: excerpt,
                        confirmation: 'Verbatim excerpt copied to clipboard.',
                      ),
                  onOpenLibrary: widget.onOpenLibrary,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ResolvedProvenanceMeta {
  final String charLocator;
  final String? extractionTag;
  final String? doiTag;

  const _ResolvedProvenanceMeta({
    required this.charLocator,
    this.extractionTag,
    this.doiTag,
  });

  factory _ResolvedProvenanceMeta.from({
    required ScholarCitation citation,
    EvidenceSpanItem? span,
    ScholarSource? source,
  }) {
    final String charLoc;
    if (span?.startOffset != null && span?.endOffset != null) {
      charLoc = '[chars ${span!.startOffset}–${span.endOffset}]';
    } else if (citation.page != null) {
      charLoc = '[p.${citation.page} · span #${citation.index}]';
    } else {
      charLoc = '[span #${citation.index}]';
    }

    String? method;
    if (span != null) {
      final conf =
          span.confidence != null
              ? ' · ${(span.confidence! * 100).round()}%'
              : '';
      if (span.modality == 'figure' ||
          span.extractionMethod.contains('visual')) {
        method = '[vision$conf]';
      } else {
        method = '[pypdf$conf]';
      }
    }

    final String? doi =
        (source?.doi != null && source!.doi!.trim().isNotEmpty)
            ? '[DOI ${source.doi!.trim()}]'
            : null;

    return _ResolvedProvenanceMeta(
      charLocator: charLoc,
      extractionTag: method,
      doiTag: doi,
    );
  }
}

class _ThreadAndScopeStrip extends StatelessWidget {
  final ScholarStudioProvider studio;
  final VoidCallback onOpenLibrary;
  final double horizontalPadding;

  const _ThreadAndScopeStrip({
    required this.studio,
    required this.onOpenLibrary,
    required this.horizontalPadding,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final isScoped = studio.selectedSourceIds.isNotEmpty;
    final scopeBadge =
        isScoped
            ? '[${studio.selectedSourceIds.length} scoped]'
            : (studio.sources.isEmpty && studio.autoSearchLiterature
                ? '[Auto-search: ON]'
                : '[${studio.sources.length} sources]');

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(bottom: BorderSide(color: palette.border, width: 1)),
      ),
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 8),
      child: Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: LayoutBuilder(
            builder: (context, stripConstraints) {
              final maxItemWidth = stripConstraints.maxWidth;
              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              final isNarrow = (maxItemWidth / textScale) < 380;
              final isCompactStrip = (maxItemWidth / textScale) < 560;

              final newThreadBtn = OutlinedButton.icon(
                key: const Key('btn_new_thread'),
                onPressed: () => studio.createChatThread(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.ink,
                  backgroundColor: palette.surface,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 10,
                  ),
                  side: BorderSide(color: palette.borderStrong, width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
                  ),
                ),
                icon: Icon(
                  Icons.add_rounded,
                  size: 16,
                  color: palette.inkSecondary,
                ),
                label: Text(
                  isNarrow ? 'Thread' : 'New thread',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ScholarTypography.sans(
                    color: palette.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );

              final scopeBadgeChip = Semantics(
                button: !isScoped,
                toggled: !isScoped ? studio.autoSearchLiterature : null,
                label:
                    isScoped
                        ? '$scopeBadge sources'
                        : 'Automatic literature search ${studio.autoSearchLiterature ? 'enabled' : 'disabled'} ($scopeBadge)',
                excludeSemantics: true,
                onTap: isScoped ? null : studio.toggleAutoSearchLiterature,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    key: const Key('btn_toggle_auto_search'),
                    borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
                    onTap: isScoped ? null : studio.toggleAutoSearchLiterature,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                        maxWidth: math.min(210, maxItemWidth),
                      ),
                      child: Center(
                        widthFactor: 1.0,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 34),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (isScoped || studio.autoSearchLiterature)
                                    ? palette.supportedSoft
                                    : palette.surfaceSubtle,
                            borderRadius: BorderRadius.circular(
                              ScholarTheme.radiusSm,
                            ),
                            border: Border.all(
                              color:
                                  (isScoped || studio.autoSearchLiterature)
                                      ? palette.supported.withValues(alpha: 0.5)
                                      : palette.border,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            scopeBadge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ScholarTypography.mono(
                              color:
                                  (isScoped || studio.autoSearchLiterature)
                                      ? palette.supported
                                      : palette.inkSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );

              final changeScopeBtn = TextButton(
                onPressed: onOpenLibrary,
                style: TextButton.styleFrom(
                  foregroundColor: palette.ink,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
                    side: BorderSide(color: palette.borderStrong, width: 1),
                  ),
                ),
                child: Text(
                  isNarrow ? 'Scope' : 'Change scope',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ScholarTypography.sans(
                    color: palette.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );

              final resetScopeBtn =
                  isScoped
                      ? TextButton(
                        onPressed: studio.clearSourceSelection,
                        style: TextButton.styleFrom(
                          foregroundColor: palette.inkSecondary,
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              ScholarTheme.radiusSm,
                            ),
                            side: BorderSide(
                              color: palette.borderStrong,
                              width: 1,
                            ),
                          ),
                        ),
                        child: Text(
                          'Reset',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.sans(
                            color: palette.inkSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                      : null;

              if (isCompactStrip && !isNarrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child:
                              studio.threads.length == 1
                                  ? _ThreadPill(
                                    thread: studio.threads.first,
                                    isSelected: true,
                                    maxWidth: maxItemWidth,
                                    onTap:
                                        () => studio.selectThread(
                                          studio.threads.first.threadId,
                                        ),
                                  )
                                  : _ThreadMenuSelector(
                                    threads: studio.threads,
                                    activeThread: studio.activeThread,
                                    maxWidth: maxItemWidth,
                                    onSelected: studio.selectThread,
                                  ),
                        ),
                        const SizedBox(width: 8),
                        newThreadBtn,
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(child: scopeBadgeChip),
                        const SizedBox(width: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            changeScopeBtn,
                            if (resetScopeBtn != null) ...[
                              const SizedBox(width: 6),
                              resetScopeBtn,
                            ],
                          ],
                        ),
                      ],
                    ),
                  ],
                );
              }

              return SizedBox(
                width: double.infinity,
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
                        if (studio.threads.length <= 2 && !isNarrow)
                          for (final thread in studio.threads)
                            _ThreadPill(
                              thread: thread,
                              isSelected:
                                  thread.threadId ==
                                  studio.activeThread.threadId,
                              maxWidth: math.min(280, maxItemWidth),
                              onTap: () => studio.selectThread(thread.threadId),
                            )
                        else if (studio.threads.length == 1)
                          _ThreadPill(
                            thread: studio.threads.first,
                            isSelected: true,
                            maxWidth: math.min(240, maxItemWidth),
                            onTap:
                                () => studio.selectThread(
                                  studio.threads.first.threadId,
                                ),
                          )
                        else
                          _ThreadMenuSelector(
                            threads: studio.threads,
                            activeThread: studio.activeThread,
                            maxWidth: math.min(240, maxItemWidth),
                            onSelected: studio.selectThread,
                          ),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: maxItemWidth),
                          child: newThreadBtn,
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        scopeBadgeChip,
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: maxItemWidth),
                          child: changeScopeBtn,
                        ),
                        if (resetScopeBtn != null)
                          ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: maxItemWidth),
                            child: resetScopeBtn,
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ThreadPill extends StatelessWidget {
  final ScholarThread thread;
  final bool isSelected;
  final double maxWidth;
  final VoidCallback onTap;

  const _ThreadPill({
    required this.thread,
    required this.isSelected,
    required this.maxWidth,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final radius = BorderRadius.circular(ScholarTheme.radiusSm);

    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Thread: ${thread.title}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isSelected ? palette.surfaceSubtle : palette.surface,
          borderRadius: radius,
          border: Border.all(
            color: isSelected ? palette.borderStrong : palette.border,
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: ExcludeSemantics(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                    maxWidth: math.max(48.0, maxWidth),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color:
                              isSelected
                                  ? palette.supported
                                  : Colors.transparent,
                          width: 2.0,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 9,
                    ),
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            thread.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: ScholarTypography.sans(
                              color:
                                  isSelected
                                      ? palette.ink
                                      : palette.inkSecondary,
                              fontSize: 12.5,
                              fontWeight:
                                  isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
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
      ),
    );
  }
}

class _ThreadMenuSelector extends StatelessWidget {
  final List<ScholarThread> threads;
  final ScholarThread activeThread;
  final double maxWidth;
  final ValueChanged<String> onSelected;

  const _ThreadMenuSelector({
    required this.threads,
    required this.activeThread,
    required this.maxWidth,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final radius = BorderRadius.circular(ScholarTheme.radiusSm);

    return Semantics(
      button: true,
      selected: true,
      label: 'Active inquiry thread: ${activeThread.title}. Switch thread',
      child: PopupMenuButton<String>(
        tooltip: '',
        onSelected: onSelected,
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
          side: BorderSide(color: palette.borderStrong, width: 1),
        ),
        itemBuilder: (context) {
          return threads.map((thread) {
            final isActive = thread.threadId == activeThread.threadId;
            return PopupMenuItem<String>(
              value: thread.threadId,
              height: 48,
              child: Semantics(
                selected: isActive,
                label: '${thread.title}${isActive ? ', active thread' : ''}',
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      Icon(
                        isActive
                            ? Icons.check_rounded
                            : Icons.horizontal_rule_rounded,
                        size: 15,
                        color:
                            isActive ? palette.supported : palette.inkSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          thread.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.sans(
                            color: palette.ink,
                            fontSize: 13,
                            fontWeight:
                                isActive ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (isActive) ...[
                        const SizedBox(width: 6),
                        Text(
                          '[active]',
                          style: ScholarTypography.mono(
                            color: palette.supported,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }).toList();
        },
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: radius,
              border: Border.all(color: palette.borderStrong, width: 1),
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: 48,
                  minHeight: 48,
                  maxWidth: math.max(48.0, maxWidth),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: palette.supported, width: 2.0),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: palette.supported,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          activeThread.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.sans(
                            color: palette.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 17,
                        color: palette.inkSecondary,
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

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;
  final double horizontalPadding;

  const _ErrorBanner({
    required this.message,
    required this.onDismiss,
    required this.horizontalPadding,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 8, horizontalPadding, 0),
      child: Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ScholarSadPathBanner(
            kind: ScholarEdgeKind.networkOffline,
            tag: '[STREAM · INTERRUPTED]',
            message: message,
            onDismiss: onDismiss,
          ),
        ),
      ),
    );
  }
}

class _EmptyThreadView extends StatelessWidget {
  final List<String> starterPrompts;
  final int scopedCount;
  final int totalSources;
  final bool autoSearchEnabled;
  final double horizontalPadding;
  final ValueChanged<String> onSelectPrompt;

  const _EmptyThreadView({
    required this.starterPrompts,
    required this.scopedCount,
    required this.totalSources,
    required this.autoSearchEnabled,
    required this.horizontalPadding,
    required this.onSelectPrompt,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final headline =
        totalSources == 0
            ? 'AI research assistant & paper search'
            : 'Grounded corpus inquiry';
    final corpusDescription =
        scopedCount > 0
            ? 'Synthesizing strictly across $scopedCount scoped workspace sources with page-level and character-offset provenance.'
            : (totalSources == 0
                ? 'Ask any question — SYNQRA automatically searches OpenAlex, arXiv, Crossref & Semantic Scholar and cites real papers with zero PDF upload required.'
                : 'Synthesizing across $totalSources indexed sources${autoSearchEnabled ? ' + live scholarly search' : ''} via hybrid semantic and lexical retrieval.');

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: 24,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const ScholarEdgeSchematic(
                    kind: ScholarEdgeKind.emptyInquiryThread,
                    size: 46,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      headline,
                      style: ScholarTypography.display(
                        color: palette.ink,
                        fontSize: 25,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 660),
                child: Text(
                  corpusDescription,
                  style: ScholarTypography.manuscript(
                    color: palette.inkSecondary,
                    fontSize: 15.5,
                    height: 1.58,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Divider(height: 1, thickness: 1, color: palette.border),
              const SizedBox(height: 14),
              Text(
                'Suggested research inquiries',
                style: ScholarTypography.sans(
                  color: palette.inkSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < starterPrompts.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _StarterPromptTile(
                  index: i + 1,
                  prompt: starterPrompts[i],
                  onTap: () => onSelectPrompt(starterPrompts[i]),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StarterPromptTile extends StatelessWidget {
  final int index;
  final String prompt;
  final VoidCallback onTap;

  const _StarterPromptTile({
    required this.index,
    required this.prompt,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final radius = BorderRadius.circular(ScholarTheme.radiusMd);

    return Semantics(
      button: true,
      label: 'Ask starter question: $prompt',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: radius,
          border: Border.all(color: palette.border, width: 1),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: ExcludeSemantics(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(color: palette.provenance, width: 2.5),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Text(
                          '[0$index]',
                          style: ScholarTypography.mono(
                            color: palette.provenance,
                            fontSize: 11.5,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            prompt,
                            style: ScholarTypography.sans(
                              color: palette.ink,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.north_east_rounded,
                          size: 15,
                          color: palette.inkSecondary,
                        ),
                      ],
                    ),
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

class _UserInquiryBlock extends StatelessWidget {
  final ScholarMessage message;
  final int turnNumber;

  const _UserInquiryBlock({required this.message, required this.turnNumber});

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final radius = BorderRadius.circular(ScholarTheme.radiusMd);
    final turnTag = '[Inquiry · 0$turnNumber]';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: radius,
        border: Border.all(color: palette.border, width: 1),
      ),
      child: ClipRRect(
        borderRadius: radius,
        clipBehavior: Clip.hardEdge,
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: palette.supported, width: 2.5),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(14, 11, 16, 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                turnTag,
                style: ScholarTypography.mono(
                  color: palette.inkSecondary,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 660),
                child: Text(
                  message.content,
                  style: ScholarTypography.display(
                    color: palette.ink,
                    fontSize: 18,
                    height: 1.32,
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

class _AssistantManuscriptCard extends StatelessWidget {
  final ScholarMessage message;
  final bool isLatestAssistant;
  final bool isStreaming;
  final bool isCopied;
  final ScholarCitation? selectedCitation;
  final _ResolvedProvenanceMeta Function(ScholarCitation) resolveMeta;
  final VoidCallback onCopyAnswer;
  final ValueChanged<ScholarCitation> onCitationTap;

  const _AssistantManuscriptCard({
    required this.message,
    required this.isLatestAssistant,
    required this.isStreaming,
    required this.isCopied,
    required this.selectedCitation,
    required this.resolveMeta,
    required this.onCopyAnswer,
    required this.onCitationTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final assignedPrimaryIndices = <int>{};
    final paragraphs =
        message.content
            .split(RegExp(r'\n\s*\n'))
            .where((p) => p.trim().isNotEmpty)
            .toList();

    final providerLabel = message.providerUsed ?? 'gemini';
    final modelLabel = message.modelUsed ?? 'gemini-2.5-flash';
    final latencyLabel =
        message.latencyMs != null
            ? '${message.latencyMs} ms'
            : (isStreaming ? 'streaming' : '0 ms');
    final telemetryPrimary = '[$providerLabel · $latencyLabel]';
    final telemetryModel = '[$modelLabel]';

    final radius = BorderRadius.circular(ScholarTheme.radiusMd);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: radius,
        border: Border.all(color: palette.border, width: 1),
      ),
      child: ClipRRect(
        borderRadius: radius,
        clipBehavior: Clip.hardEdge,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color:
                    message.citations.isNotEmpty
                        ? palette.provenance
                        : palette.borderStrong,
                width: 2.5,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Ruled synthesis header
              Container(
                padding: const EdgeInsets.fromLTRB(16, 11, 16, 10),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: palette.border, width: 1),
                  ),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Grounded synthesis',
                      style: ScholarTypography.display(
                        color: palette.ink,
                        fontSize: 16.5,
                      ),
                    ),
                    if (message.citations.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: palette.provenanceSoft,
                          borderRadius: BorderRadius.circular(
                            ScholarTheme.radiusSm,
                          ),
                          border: Border.all(
                            color: palette.provenance.withValues(alpha: 0.45),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          '[${message.citations.length} ${message.citations.length == 1 ? 'span' : 'spans'}]',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.mono(
                            color: palette.provenance,
                            fontSize: 11,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Manuscript body (<= 76ch measure)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 660),
                    child:
                        paragraphs.isEmpty
                            ? const ScholarLoadingStageCard(
                              variant: ScholarLoadingVariant.provenanceStream,
                              title:
                                  'Retrieving & verifying indexed evidence spans',
                              subtitle:
                                  'Aligning hybrid RRF passages to exact PDF page numbers and character offsets…',
                              badge: '[SSE · LIVE]',
                            )
                            : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (
                                  var pIdx = 0;
                                  pIdx < paragraphs.length;
                                  pIdx++
                                ) ...[
                                  if (pIdx > 0) const SizedBox(height: 12),
                                  _buildManuscriptParagraph(
                                    context: context,
                                    paragraph: paragraphs[pIdx],
                                    pIdx: pIdx,
                                    assignedPrimaryIndices:
                                        assignedPrimaryIndices,
                                  ),
                                ],
                              ],
                            ),
                  ),
                ),
              ),
              // Cited page-proof index ledger
              if (message.citations.isNotEmpty) ...[
                Divider(height: 1, thickness: 1, color: palette.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: LayoutBuilder(
                    builder: (context, footerConstraints) {
                      final pillMaxWidth = math.min(
                        340.0,
                        footerConstraints.maxWidth,
                      );
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final cit in message.citations)
                            _FooterCitationPill(
                              key:
                                  isLatestAssistant &&
                                          assignedPrimaryIndices.add(cit.index)
                                      ? Key('citation_chip_${cit.index}')
                                      : Key(
                                        'citation_pill_${message.messageId}_${cit.index}',
                                      ),
                              citation: cit,
                              meta: resolveMeta(cit),
                              maxWidth: pillMaxWidth,
                              isSelected:
                                  selectedCitation?.index == cit.index &&
                                  selectedCitation?.filename == cit.filename,
                              onTap: () => onCitationTap(cit),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
              Divider(height: 1, thickness: 1, color: palette.border),
              // Ruled telemetry & copy bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 10, 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          telemetryPrimary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.mono(
                            color: palette.supported,
                            fontSize: 11.5,
                          ),
                        ),
                        Text(
                          telemetryModel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.mono(
                            color: palette.inkSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: message.content.isEmpty ? null : onCopyAnswer,
                      style: TextButton.styleFrom(
                        foregroundColor:
                            isCopied ? palette.supported : palette.inkSecondary,
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            ScholarTheme.radiusSm,
                          ),
                        ),
                      ),
                      icon: Icon(
                        isCopied
                            ? Icons.check_rounded
                            : Icons.content_copy_rounded,
                        size: 14,
                      ),
                      label: Text(
                        isCopied ? 'Copied' : 'Copy answer',
                        style: ScholarTypography.sans(
                          color:
                              isCopied
                                  ? palette.supported
                                  : palette.inkSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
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
    );
  }

  Widget _buildManuscriptParagraph({
    required BuildContext context,
    required String paragraph,
    required int pIdx,
    required Set<int> assignedPrimaryIndices,
  }) {
    final palette = ScholarPalette.of(context);
    final regex = RegExp(r'\[(\d+)\]');
    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in regex.allMatches(paragraph)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: paragraph.substring(cursor, match.start)));
      }
      final parsedIndex = int.tryParse(match.group(1) ?? '');
      ScholarCitation? matched;
      if (parsedIndex != null) {
        for (final c in message.citations) {
          if (c.index == parsedIndex) {
            matched = c;
            break;
          }
        }
        if (matched == null &&
            parsedIndex >= 1 &&
            parsedIndex <= message.citations.length) {
          matched = message.citations[parsedIndex - 1];
        }
      }

      if (matched != null) {
        final cit = matched;
        final usePrimaryKey =
            isLatestAssistant && assignedPrimaryIndices.add(cit.index);
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: _InlineCitationChip(
              key:
                  usePrimaryKey
                      ? Key('citation_chip_${cit.index}')
                      : Key(
                        'citation_chip_${message.messageId}_${pIdx}_${match.start}',
                      ),
              citation: cit,
              isSelected:
                  selectedCitation?.index == cit.index &&
                  selectedCitation?.filename == cit.filename,
              onTap: () => onCitationTap(cit),
            ),
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: match.group(0),
            style: ScholarTypography.mono(
              color: palette.provenance,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      }
      cursor = match.end;
    }

    if (cursor < paragraph.length) {
      spans.add(TextSpan(text: paragraph.substring(cursor)));
    }

    return Text.rich(
      TextSpan(
        style: ScholarTypography.manuscript(
          color: palette.ink,
          fontSize: 15.5,
          height: 1.58,
        ),
        children: spans,
      ),
    );
  }
}

/// Compact inline bracketed citation chip (`[1 · p.4]`) inside manuscript prose
/// (with >= 48x48dp touch targets provided by `_FooterCitationPill`s right below).
class _InlineCitationChip extends StatelessWidget {
  final ScholarCitation citation;
  final bool isSelected;
  final VoidCallback onTap;

  const _InlineCitationChip({
    super.key,
    required this.citation,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final radius = BorderRadius.circular(ScholarTheme.radiusSm);

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          'Citation ${citation.index}: ${citation.filename}${citation.page != null ? ', page ${citation.page}' : ''}',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: isSelected ? palette.provenanceSoft : palette.surfaceSubtle,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color:
                  isSelected
                      ? palette.provenance
                      : palette.provenance.withValues(alpha: 0.55),
              width: 1,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    citation.badgeLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ScholarTypography.mono(
                      color: palette.provenance,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      height: 1.2,
                    ),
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

class _FooterCitationPill extends StatelessWidget {
  final ScholarCitation citation;
  final _ResolvedProvenanceMeta meta;
  final double maxWidth;
  final bool isSelected;
  final VoidCallback onTap;

  const _FooterCitationPill({
    super.key,
    required this.citation,
    required this.meta,
    required this.maxWidth,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final radius = BorderRadius.circular(ScholarTheme.radiusSm);

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          'Inspect citation ${citation.index}: ${citation.filename} ${meta.charLocator}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isSelected ? palette.provenanceSoft : palette.surfaceSubtle,
          borderRadius: radius,
          border: Border.all(
            color: isSelected ? palette.provenance : palette.border,
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: ExcludeSemantics(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                    maxWidth: math.max(48.0, maxWidth),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color:
                              isSelected
                                  ? palette.provenance
                                  : palette.borderStrong,
                          width: 2.5,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              citation.badgeLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ScholarTypography.mono(
                                color: palette.provenance,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              meta.charLocator,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ScholarTypography.mono(
                                color: palette.inkSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          citation.filename,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.sans(
                            color: palette.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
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
      ),
    );
  }
}

class _GroundedPromptComposer extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isStreaming;
  final double horizontalPadding;
  final bool compactButton;
  final bool compactHint;
  final VoidCallback onSend;

  const _GroundedPromptComposer({
    required this.controller,
    required this.focusNode,
    required this.isStreaming,
    required this.horizontalPadding,
    required this.compactButton,
    required this.compactHint,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.border, width: 1)),
      ),
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        10,
        horizontalPadding,
        12,
      ),
      child: Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: TextField(
                    key: const Key('input_grounded_prompt'),
                    controller: controller,
                    focusNode: focusNode,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSend(),
                    style: ScholarTypography.sans(
                      color: palette.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                    decoration: InputDecoration(
                      hintText:
                          compactHint
                              ? 'Ask anything or search papers…'
                              : 'Ask any question or search 250M+ papers (no PDF needed)…',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ScholarActionButton(
                key: const Key('btn_send_grounded_prompt'),
                onPressed: isStreaming ? null : onSend,
                padding: EdgeInsets.symmetric(
                  horizontal: compactButton ? 13 : 18,
                  vertical: 16.5,
                ),
                leading:
                    isStreaming
                        ? ScholarLaserGlyph(size: 16, color: palette.onPrimary)
                        : null,
                icon: isStreaming ? null : Icons.arrow_upward_rounded,
                label: 'Ask',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CitedProvenanceGutter extends StatelessWidget {
  final List<ScholarCitation> citations;
  final ScholarCitation? selectedCitation;
  final _ResolvedProvenanceMeta Function(ScholarCitation) resolveMeta;
  final ValueChanged<ScholarCitation?> onSelectCitation;
  final ValueChanged<String> onCopyExcerpt;
  final VoidCallback onOpenLibrary;

  const _CitedProvenanceGutter({
    required this.citations,
    required this.selectedCitation,
    required this.resolveMeta,
    required this.onSelectCitation,
    required this.onCopyExcerpt,
    required this.onOpenLibrary,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final orderedCitations = <ScholarCitation>[
      if (selectedCitation != null) selectedCitation!,
      for (final c in citations)
        if (selectedCitation == null ||
            c.index != selectedCitation!.index ||
            c.filename != selectedCitation!.filename)
          c,
    ];

    return ColoredBox(
      color: palette.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
            constraints: const BoxConstraints(minHeight: 50),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: palette.border, width: 1),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Page proofs',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ScholarTypography.display(
                      color: palette.ink,
                      fontSize: 17,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (selectedCitation != null)
                  TextButton(
                    onPressed: () => onSelectCitation(null),
                    style: TextButton.styleFrom(
                      foregroundColor: palette.inkSecondary,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          ScholarTheme.radiusSm,
                        ),
                      ),
                    ),
                    child: Text(
                      'Show all',
                      style: ScholarTypography.sans(
                        color: palette.inkSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: palette.provenanceSoft,
                      borderRadius: BorderRadius.circular(
                        ScholarTheme.radiusSm,
                      ),
                      border: Border.all(
                        color: palette.provenance.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      '[${orderedCitations.length} spans]',
                      style: ScholarTypography.mono(
                        color: palette.provenance,
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child:
                orderedCitations.isEmpty
                    ? Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'No cited passages yet',
                            style: ScholarTypography.display(
                              color: palette.ink,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Submit an inquiry to inspect page-level locators, character offsets, and verbatim evidence spans.',
                            style: ScholarTypography.manuscript(
                              color: palette.inkSecondary,
                              fontSize: 14.5,
                              height: 1.54,
                            ),
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: onOpenLibrary,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  ScholarTheme.radiusMd,
                                ),
                              ),
                            ),
                            icon: const Icon(
                              Icons.library_books_outlined,
                              size: 16,
                            ),
                            label: const Text('Open source library'),
                          ),
                        ],
                      ),
                    )
                    : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: orderedCitations.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final cit = orderedCitations[index];
                        final isFocused =
                            selectedCitation != null &&
                            selectedCitation!.index == cit.index &&
                            selectedCitation!.filename == cit.filename;
                        return _ProvenanceEvidenceCard(
                          citation: cit,
                          meta: resolveMeta(cit),
                          isFocused: isFocused,
                          onTap: () => onSelectCitation(cit),
                          onCopyExcerpt: () => onCopyExcerpt(cit.excerpt),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }
}

class _ProvenanceEvidenceCard extends StatelessWidget {
  final ScholarCitation citation;
  final _ResolvedProvenanceMeta meta;
  final bool isFocused;
  final VoidCallback onTap;
  final VoidCallback onCopyExcerpt;

  const _ProvenanceEvidenceCard({
    required this.citation,
    required this.meta,
    required this.isFocused,
    required this.onTap,
    required this.onCopyExcerpt,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final radius = BorderRadius.circular(ScholarTheme.radiusMd);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isFocused ? palette.surfaceSubtle : palette.surface,
        borderRadius: radius,
        border: Border.all(
          color: isFocused ? palette.provenance : palette.border,
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        clipBehavior: Clip.hardEdge,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: isFocused ? palette.provenance : palette.borderStrong,
                width: 2.5,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                button: true,
                selected: isFocused,
                label:
                    'Citation ${citation.index}: ${citation.filename}, ${meta.charLocator}. ${citation.excerpt}',
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: onTap,
                    child: ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.provenanceSoft,
                                    borderRadius: BorderRadius.circular(
                                      ScholarTheme.radiusSm,
                                    ),
                                    border: Border.all(
                                      color: palette.provenance.withValues(
                                        alpha: 0.45,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    citation.badgeLabel,
                                    style: ScholarTypography.mono(
                                      color: palette.provenance,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    citation.filename,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: ScholarTypography.sans(
                                      color: palette.ink,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                Text(
                                  meta.charLocator,
                                  style: ScholarTypography.mono(
                                    color: palette.inkSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                                if (meta.extractionTag != null)
                                  Text(
                                    meta.extractionTag!,
                                    style: ScholarTypography.mono(
                                      color: palette.supported,
                                      fontSize: 11,
                                    ),
                                  ),
                                if (citation.section != null &&
                                    citation.section!.isNotEmpty)
                                  Text(
                                    citation.section!,
                                    style: ScholarTypography.sans(
                                      color: palette.inkSecondary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: palette.border,
                            ),
                            const SizedBox(height: 10),
                            Container(
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: palette.provenance.withValues(
                                      alpha: 0.7,
                                    ),
                                    width: 2.5,
                                  ),
                                ),
                              ),
                              padding: const EdgeInsets.only(
                                left: 10,
                                right: 6,
                              ),
                              child: Text(
                                citation.excerpt,
                                style: ScholarTypography.manuscript(
                                  color: palette.ink,
                                  fontSize: 15,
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
              Divider(height: 1, thickness: 1, color: palette.border),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 2, 4, 2),
                child: Row(
                  children: [
                    Expanded(
                      child: ExcludeSemantics(
                        child: Text(
                          isFocused ? '[Focused proof]' : '[Page proof]',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.mono(
                            color:
                                isFocused
                                    ? palette.provenance
                                    : palette.inkSecondary,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    ),
                    Material(
                      type: MaterialType.transparency,
                      child: IconButton(
                        onPressed: onCopyExcerpt,
                        tooltip: 'Copy verbatim excerpt',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: Icon(
                          Icons.content_copy_rounded,
                          size: 14,
                          color: palette.inkSecondary,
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
    );
  }
}

class _CitationEvidenceSheet extends StatelessWidget {
  final ScholarCitation citation;
  final _ResolvedProvenanceMeta meta;
  final VoidCallback onCopyExcerpt;
  final VoidCallback onInspectLibrary;

  const _CitationEvidenceSheet({
    super.key,
    required this.citation,
    required this.meta,
    required this.onCopyExcerpt,
    required this.onInspectLibrary,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ScholarPalette.of(context);
    final radiusSm = BorderRadius.circular(ScholarTheme.radiusSm);
    final radiusMd = BorderRadius.circular(ScholarTheme.radiusMd);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: palette.provenanceSoft,
                  borderRadius: radiusSm,
                  border: Border.all(
                    color: palette.provenance.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  citation.badgeLabel,
                  style: ScholarTypography.mono(
                    color: palette.provenance,
                    fontSize: 11.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Page proof & verbatim span',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ScholarTypography.sans(
                    color: palette.inkSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                tooltip: 'Close evidence sheet',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: palette.inkSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            citation.filename,
            style: ScholarTypography.display(color: palette.ink, fontSize: 20),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: palette.surfaceSubtle,
                  borderRadius: radiusSm,
                  border: Border.all(color: palette.border),
                ),
                child: Text(
                  meta.charLocator,
                  style: ScholarTypography.mono(
                    color: palette.ink,
                    fontSize: 11.5,
                  ),
                ),
              ),
              if (meta.extractionTag != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: palette.supportedSoft,
                    borderRadius: radiusSm,
                    border: Border.all(
                      color: palette.supported.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    meta.extractionTag!,
                    style: ScholarTypography.mono(
                      color: palette.supported,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              if (meta.doiTag != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surfaceSubtle,
                    borderRadius: radiusSm,
                    border: Border.all(color: palette.border),
                  ),
                  child: Text(
                    meta.doiTag!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ScholarTypography.mono(
                      color: palette.inkSecondary,
                      fontSize: 11,
                    ),
                  ),
                ),
              if (citation.section != null && citation.section!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surfaceSubtle,
                    borderRadius: radiusSm,
                    border: Border.all(color: palette.border),
                  ),
                  child: Text(
                    citation.section!,
                    style: ScholarTypography.sans(
                      color: palette.inkSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, thickness: 1, color: palette.border),
          const SizedBox(height: 14),
          DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: radiusMd,
              border: Border.all(color: palette.border, width: 1),
            ),
            child: ClipRRect(
              borderRadius: radiusMd,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: palette.provenance, width: 2.5),
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 660),
                  child: Text(
                    citation.excerpt,
                    style: ScholarTypography.manuscript(
                      color: palette.ink,
                      fontSize: 15.5,
                      height: 1.58,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: onCopyExcerpt,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  side: BorderSide(color: palette.borderStrong, width: 1),
                  shape: RoundedRectangleBorder(borderRadius: radiusMd),
                ),
                icon: const Icon(Icons.content_copy_rounded, size: 15),
                label: const Text('Copy excerpt'),
              ),
              ScholarActionButton(
                onPressed: onInspectLibrary,
                icon: Icons.library_books_outlined,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16.5,
                ),
                label: 'Inspect source library',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
