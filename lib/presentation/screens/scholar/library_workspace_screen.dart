import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/scholar_theme.dart';
import '../../../domain/models/scholar_models.dart';
import '../../providers/scholar_studio_provider.dart';
import '../../widgets/scholar_brand_motion.dart';
import '../../widgets/scholar_infographics.dart';

/// Minimum 48dp vertical padding on `ScholarActionButton` to guarantee >= 48x48dp hit targets.
const EdgeInsets _kActionBtnPadding = EdgeInsets.symmetric(
  horizontal: 14,
  vertical: 15,
);

ButtonStyle _ledgerOutlinedStyle(
  ScholarPalette p, {
  bool highlighted = false,
  Color? accent,
  Color? accentSoft,
  double radius = ScholarTheme.radiusMd,
}) {
  final activeColor = accent ?? p.primary;
  return OutlinedButton.styleFrom(
    foregroundColor: highlighted ? activeColor : p.ink,
    backgroundColor: highlighted ? (accentSoft ?? p.primarySoft) : p.surface,
    minimumSize: const Size(48, 48),
    tapTargetSize: MaterialTapTargetSize.padded,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    side: BorderSide(
      color: highlighted ? activeColor : p.borderStrong,
      width: 1,
    ),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
    textStyle: ScholarTypography.sans(
      color: highlighted ? activeColor : p.ink,
      fontSize: 12.5,
      fontWeight: highlighted ? FontWeight.w600 : FontWeight.w500,
    ),
  );
}

class LibraryWorkspaceScreen extends StatefulWidget {
  final VoidCallback onNavigateToAsk;
  const LibraryWorkspaceScreen({super.key, required this.onNavigateToAsk});

  @override
  State<LibraryWorkspaceScreen> createState() => _LibraryWorkspaceScreenState();
}

class _LibraryWorkspaceScreenState extends State<LibraryWorkspaceScreen> {
  final TextEditingController _discoveryController = TextEditingController();
  final FocusNode _discoveryFocusNode = FocusNode();
  String? _discoveryValidationError;
  String _clusterFilter = 'all';

  @override
  void dispose() {
    _discoveryController.dispose();
    _discoveryFocusNode.dispose();
    super.dispose();
  }

  Future<void> _openNewWorkspaceDialog(ScholarStudioProvider studio) async {
    final result = await showDialog<({String title, String? description})>(
      context: context,
      builder: (_) => const _NewWorkspaceDialog(),
    );
    if (result == null || !mounted) return;
    await studio.createNewWorkspace(
      result.title,
      description: result.description,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Workspace “${result.title}” created.')),
    );
  }

  Future<void> _handleUploadPdf(ScholarStudioProvider studio) async {
    if (studio.isUploadingPdf) return;
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (picked == null || !mounted) return;
      final bytes = picked.path == null ? await picked.readAsBytes() : null;
      if (!mounted) return;

      final source = await studio.ingestPdfSource(
        filename: picked.name,
        bytes: bytes,
        filePath: picked.path,
      );
      if (!mounted || source == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Indexed “${source.title}” [${source.chunkCount} chunks].',
          ),
        ),
      );
    } on MissingPluginException {
      if (!mounted || studio.backendOnline) return;
      await _handleAddSamplePdf(studio);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not read the selected PDF. Choose a local readable PDF file. ($e)',
          ),
        ),
      );
    }
  }

  Future<void> _handleAddSamplePdf(ScholarStudioProvider studio) async {
    if (studio.isUploadingPdf) return;
    final nextIndex = studio.sources.length + 1;
    final source = await studio.ingestPdfSource(
      filename: 'Surface_Code_Thresholds_Study_$nextIndex.pdf',
    );
    if (!mounted || source == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Indexed sample PDF “${source.title}” [${source.chunkCount} chunks].',
        ),
      ),
    );
  }

  Future<void> _handleRunDiscovery(ScholarStudioProvider studio) async {
    if (studio.isDiscovering) return;
    final query = _discoveryController.text.trim();
    if (query.length < 2) {
      setState(() {
        _discoveryValidationError =
            'Enter at least 2 characters to search scholarly indexes.';
      });
      _discoveryFocusNode.requestFocus();
      return;
    }
    if (_discoveryValidationError != null) {
      setState(() => _discoveryValidationError = null);
    }
    await studio.runDiscovery(query);
  }

  Future<void> _handleInspectEvidence({
    required ScholarStudioProvider studio,
    required ScholarSource source,
    required bool isDesktopSplit,
  }) async {
    unawaited(studio.inspectSourceEvidence(source.sourceId));
    if (isDesktopSplit || !mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final height = MediaQuery.sizeOf(sheetContext).height * 0.78;
        return SizedBox(
          height: height,
          child: Consumer<ScholarStudioProvider>(
            builder: (_, liveStudio, _) {
              final inspectedSource =
                  liveStudio.sources
                      .where((s) => s.sourceId == liveStudio.inspectedSourceId)
                      .firstOrNull;
              return _EvidenceInspectorPane(
                spans: liveStudio.activeEvidence,
                inspectedSource: inspectedSource ?? source,
                isModalSheet: true,
                onClose: () => Navigator.of(sheetContext).pop(),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _handleDeleteSource(
    ScholarStudioProvider studio,
    ScholarSource source,
  ) async {
    await studio.removeSource(source.sourceId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Removed “${source.title}” from workspace.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final studio = context.watch<ScholarStudioProvider>();

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktopSplit =
                constraints.maxWidth >= 1024 && constraints.hasBoundedHeight;
            final horizontalInset =
                constraints.maxWidth >= 720
                    ? 24.0
                    : (constraints.maxWidth < 360 ? 12.0 : 14.0);

            final libraryPane = _buildLibraryScrollPane(
              context: context,
              p: p,
              studio: studio,
              isDesktopSplit: isDesktopSplit,
              horizontalInset: horizontalInset,
            );

            if (!isDesktopSplit) {
              return libraryPane;
            }

            final inspectedSource =
                studio.sources
                    .where((s) => s.sourceId == studio.inspectedSourceId)
                    .firstOrNull;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 7, child: libraryPane),
                VerticalDivider(width: 1, thickness: 1, color: p.border),
                Expanded(
                  flex: 5,
                  child: ColoredBox(
                    color: p.surface,
                    child: _EvidenceInspectorPane(
                      spans: studio.activeEvidence,
                      inspectedSource: inspectedSource,
                      isModalSheet: false,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildLibraryScrollPane({
    required BuildContext context,
    required ScholarPalette p,
    required ScholarStudioProvider studio,
    required bool isDesktopSplit,
    required double horizontalInset,
  }) {
    final allSources = studio.sources;
    final sources =
        _clusterFilter == 'all'
            ? allSources
            : allSources.where((s) {
              if (_clusterFilter == 'pdf') return s.isPdf;
              final prov = (s.provider ?? s.publisher ?? '').toLowerCase();
              return prov.contains(_clusterFilter);
            }).toList();

    return CustomScrollView(
      cacheExtent: 720,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            horizontalInset,
            16,
            horizontalInset,
            12,
          ),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              if (studio.errorBanner != null) ...[
                _ErrorBannerCard(
                  message: studio.errorBanner!,
                  onDismiss: studio.clearError,
                ),
                const SizedBox(height: 12),
              ],
              if (studio.isDiscovering) ...[
                const ScholarLoadingStageCard(
                  variant: ScholarLoadingVariant.constellationRadar,
                  title: 'Scanning federated scholarly indices',
                  subtitle:
                      'Querying OpenAlex, Crossref, arXiv, and Semantic Scholar with rate-limit guards…',
                  badge: '[RADAR · LIVE]',
                ),
                const SizedBox(height: 12),
              ],
              if (studio.isUploadingPdf) ...[
                const ScholarLoadingStageCard(
                  variant: ScholarLoadingVariant.pdfScan,
                  title: 'Extracting PDF spans & visual figures',
                  subtitle:
                      'Parsing section headings, equations, tabular captions, and character offsets…',
                  badge: '[OCR · RRF]',
                ),
                const SizedBox(height: 12),
              ],
              _DiscoveryPanelCard(
                studio: studio,
                controller: _discoveryController,
                focusNode: _discoveryFocusNode,
                validationError: _discoveryValidationError,
                onQueryChanged: (val) {
                  if (_discoveryValidationError != null &&
                      val.trim().length >= 2) {
                    setState(() => _discoveryValidationError = null);
                  }
                },
                onRunDiscovery: () => _handleRunDiscovery(studio),
              ),
              const SizedBox(height: 12),
              RepaintBoundary(
                child: LiteratureConstellationGraphic(
                  sources: allSources,
                  activeFilter: _clusterFilter,
                  onSelectFilter:
                      (next) => setState(() => _clusterFilter = next),
                ),
              ),
              const SizedBox(height: 12),
              _WorkspaceIngestionToolbar(
                studio: studio,
                onNewWorkspace: () => _openNewWorkspaceDialog(studio),
                onUploadPdf: () => _handleUploadPdf(studio),
                onAddSamplePdf: () => _handleAddSamplePdf(studio),
              ),
              const SizedBox(height: 16),
              _ScopeSummaryBar(
                totalCount: sources.length,
                selectedCount: studio.selectedSourceIds.length,
                activeClusterFilter: _clusterFilter,
                onResetFilter:
                    _clusterFilter != 'all'
                        ? () => setState(() => _clusterFilter = 'all')
                        : null,
                onClearScope: studio.clearSourceSelection,
                onAskSelected: widget.onNavigateToAsk,
              ),
            ]),
          ),
        ),
        if (sources.isEmpty)
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: horizontalInset),
            sliver: SliverToBoxAdapter(
              child: _EmptyLibraryCard(
                showSampleAction:
                    !studio.backendOnline || studio.authMode == 'showcase',
                isFilteredSubset: _clusterFilter != 'all',
                onResetFilter: () => setState(() => _clusterFilter = 'all'),
                onOpenAssistant: widget.onNavigateToAsk,
                onUploadPdf: () => _handleUploadPdf(studio),
                onAddSamplePdf: () => _handleAddSamplePdf(studio),
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: horizontalInset),
            sliver: SliverList.separated(
              itemCount: sources.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final source = sources[index];
                final isSelected = studio.selectedSourceIds.contains(
                  source.sourceId,
                );
                final isInspected =
                    isDesktopSplit &&
                    studio.inspectedSourceId == source.sourceId;

                return _ScholarSourceCard(
                  key: Key('source_card_${source.sourceId}'),
                  indexNumber: index + 1,
                  source: source,
                  isSelected: isSelected,
                  isInspected: isInspected,
                  onToggleSelection:
                      () => studio.toggleSourceSelection(source.sourceId),
                  onInspectEvidence:
                      () => _handleInspectEvidence(
                        studio: studio,
                        source: source,
                        isDesktopSplit: isDesktopSplit,
                      ),
                  onDelete: () => _handleDeleteSource(studio, source),
                );
              },
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 28)),
      ],
    );
  }
}

class _ErrorBannerCard extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _ErrorBannerCard({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return ScholarSadPathBanner(
      kind: ScholarEdgeKind.networkOffline,
      tag: '[SOURCE · ALERT]',
      message: message,
      onDismiss: onDismiss,
    );
  }
}

class _WorkspaceIngestionToolbar extends StatelessWidget {
  final ScholarStudioProvider studio;
  final VoidCallback onNewWorkspace;
  final VoidCallback onUploadPdf;
  final VoidCallback onAddSamplePdf;

  const _WorkspaceIngestionToolbar({
    required this.studio,
    required this.onNewWorkspace,
    required this.onUploadPdf,
    required this.onAddSamplePdf,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final textScale = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 3.0);
    final workspaces = studio.workspaces;
    final activeWs = studio.activeWorkspace;
    final selectedWsId =
        workspaces.any((w) => w.workspaceId == activeWs.workspaceId)
            ? activeWs.workspaceId
            : (workspaces.isNotEmpty ? workspaces.first.workspaceId : null);
    final showSamplePdfButton =
        !studio.backendOnline || studio.authMode == 'showcase';

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
        border: Border.all(color: p.border, width: 1),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final effectiveWidth = box.maxWidth / textScale;
          final isCompactHeader = effectiveWidth < 680;
          final isUltraNarrow = (box.maxWidth / textScale) < 390;
          final isSingleColumnToggles = effectiveWidth < 560;
          final stackHeaderBadge = effectiveWidth < 300;

          final workspaceDropdown = Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: p.surfaceSubtle,
              borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
              border: Border.all(color: p.borderStrong, width: 1),
            ),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.folder_open_outlined,
                    size: 17,
                    color: p.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    label: 'Active research workspace',
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        key: const Key('dropdown_workspace_switcher'),
                        value: selectedWsId,
                        isExpanded: true,
                        itemHeight: null,
                        dropdownColor: p.surface,
                        borderRadius: BorderRadius.circular(
                          ScholarTheme.radiusMd,
                        ),
                        icon: Icon(
                          Icons.unfold_more_sharp,
                          color: p.inkSecondary,
                          size: 18,
                        ),
                        style: ScholarTypography.sans(
                          color: p.ink,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                        onChanged: (wsId) {
                          if (wsId != null) {
                            studio.selectWorkspace(wsId);
                          }
                        },
                        items:
                            workspaces.map((ws) {
                              return DropdownMenuItem<String>(
                                value: ws.workspaceId,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    ws.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: ScholarTypography.sans(
                                      color: p.ink,
                                      fontSize: 13.5,
                                      fontWeight:
                                          ws.workspaceId == selectedWsId
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );

          final newWsButton = OutlinedButton(
            key: const Key('btn_new_workspace'),
            style: _ledgerOutlinedStyle(p),
            onPressed: onNewWorkspace,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const ExcludeSemantics(child: Icon(Icons.add, size: 16)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'New workspace',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ScholarTypography.sans(
                      color: p.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          );

          final uploadButton = ScholarActionButton(
            key: const Key('btn_upload_pdf'),
            expand: isCompactHeader,
            padding: _kActionBtnPadding,
            onPressed: studio.isUploadingPdf ? null : onUploadPdf,
            leading:
                studio.isUploadingPdf
                    ? ScholarLaserGlyph(size: 15, color: p.onPrimary)
                    : null,
            icon: studio.isUploadingPdf ? null : Icons.upload_file_outlined,
            label: studio.isUploadingPdf ? 'Indexing PDF…' : 'Add PDF',
          );

          final samplePdfButton =
              showSamplePdfButton
                  ? OutlinedButton(
                    key: const Key('btn_add_sample_pdf'),
                    style: _ledgerOutlinedStyle(p),
                    onPressed: studio.isUploadingPdf ? null : onAddSamplePdf,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const ExcludeSemantics(
                          child: Icon(Icons.note_add_outlined, size: 16),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Add sample PDF',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ScholarTypography.sans(
                              color: p.ink,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                  : null;

          Widget compactButtons;
          if (isUltraNarrow) {
            compactButtons = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                uploadButton,
                const SizedBox(height: 8),
                newWsButton,
                if (samplePdfButton != null) ...[
                  const SizedBox(height: 8),
                  samplePdfButton,
                ],
              ],
            );
          } else {
            compactButtons = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                uploadButton,
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: newWsButton),
                    if (samplePdfButton != null) ...[
                      const SizedBox(width: 8),
                      Expanded(child: samplePdfButton),
                    ],
                  ],
                ),
              ],
            );
          }

          final wideActionButtons = Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              newWsButton,
              uploadButton,
              if (samplePdfButton != null) samplePdfButton,
            ],
          );

          final visualToggle = _IngestionSwitchTile(
            switchKey: const Key('switch_analyze_visuals'),
            title: 'Visual figure & table analysis',
            subtitle: 'Extract equations, plots & tabular captions',
            value: studio.analyzeVisuals,
            onChanged: studio.setAnalyzeVisuals,
          );

          final chunkingToggle = _IngestionSwitchTile(
            switchKey: const Key('switch_semantic_chunking'),
            title: 'Semantic section chunking',
            subtitle: 'Preserve section headings & character offsets',
            value: studio.semanticChunking,
            onChanged: studio.setSemanticChunking,
          );

          final headerTitle = Text(
            'Workspace & optional PDFs',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ScholarTypography.display(color: p.ink, fontSize: 20),
          );

          final sourceCountBadge = Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: p.surfaceSubtle,
              borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
              border: Border.all(color: p.border, width: 1),
            ),
            child: Text(
              '[${studio.sources.length} sources]',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ScholarTypography.mono(color: p.supported, fontSize: 11),
            ),
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Ruled Editorial Header
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 13, 14, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (stackHeaderBadge) ...[
                      headerTitle,
                      const SizedBox(height: 6),
                      sourceCountBadge,
                    ] else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: headerTitle),
                          const SizedBox(width: 8),
                          Flexible(flex: 0, child: sourceCountBadge),
                        ],
                      ),
                    const SizedBox(height: 5),
                    Text(
                      activeWs.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ScholarTypography.sans(
                        color: p.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (activeWs.description != null &&
                        activeWs.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        activeWs.description!,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: ScholarTypography.sans(
                          color: p.inkSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: p.border),
              // Workspace Switcher & Primary PDF Ingestion Controls
              Padding(
                padding: const EdgeInsets.all(14),
                child:
                    isCompactHeader
                        ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            workspaceDropdown,
                            const SizedBox(height: 10),
                            compactButtons,
                          ],
                        )
                        : Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(child: workspaceDropdown),
                            const SizedBox(width: 12),
                            Flexible(child: wideActionButtons),
                          ],
                        ),
              ),
              Divider(height: 1, thickness: 1, color: p.border),
              // Architectural Ingestion Pipeline Toggles ([ON] / [OFF])
              Padding(
                padding: const EdgeInsets.all(12),
                child:
                    isSingleColumnToggles
                        ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            visualToggle,
                            const SizedBox(height: 8),
                            chunkingToggle,
                          ],
                        )
                        : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: visualToggle),
                            const SizedBox(width: 10),
                            Expanded(child: chunkingToggle),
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

class _IngestionSwitchTile extends StatelessWidget {
  final Key switchKey;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _IngestionSwitchTile({
    required this.switchKey,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    return Semantics(
      button: true,
      toggled: value,
      label: '$title. $subtitle',
      child: Material(
        color: value ? p.primarySoft : p.surfaceSubtle,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
          side: BorderSide(color: value ? p.primary : p.borderStrong, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: switchKey,
          borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
          onTap: () => onChanged(!value),
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 52),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: value ? p.primary : p.borderStrong,
                      width: 2.5,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: ScholarTypography.sans(
                                color: p.ink,
                                fontSize: 12.5,
                                fontWeight:
                                    value ? FontWeight.w600 : FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: ScholarTypography.sans(
                                color: p.inkSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(
                            ScholarTheme.radiusSm,
                          ),
                          border: Border.all(
                            color: value ? p.primary : p.borderStrong,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          value ? '[ON]' : '[OFF]',
                          style: ScholarTypography.mono(
                            color: value ? p.primary : p.inkSecondary,
                            fontSize: 11,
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

class _DiscoveryPanelCard extends StatelessWidget {
  final ScholarStudioProvider studio;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String? validationError;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onRunDiscovery;

  const _DiscoveryPanelCard({
    required this.studio,
    required this.controller,
    required this.focusNode,
    required this.validationError,
    required this.onQueryChanged,
    required this.onRunDiscovery,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final textScale = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 3.0);
    final enabledProviders = studio.enabledDiscoveryProviders;

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
        border: Border.all(color: p.border, width: 1),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final effectiveWidth = box.maxWidth / textScale;
          final stackSearchControls = effectiveWidth < 480;
          final stackHeaderBadge = effectiveWidth < 260;
          final innerMaxWidth = (box.maxWidth - 28).clamp(
            120.0,
            double.infinity,
          );

          final queryInput = TextField(
            key: const Key('input_discovery_query'),
            controller: controller,
            focusNode: focusNode,
            textInputAction: TextInputAction.search,
            onChanged: onQueryChanged,
            onSubmitted: (_) => onRunDiscovery(),
            style: ScholarTypography.sans(
              color: p.ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
            ),
            decoration: InputDecoration(
              labelText: 'Literature search query',
              hintText: 'Search OpenAlex, Crossref, arXiv, PubMed…',
              errorText: validationError,
              prefixIcon: ExcludeSemantics(
                child: Icon(Icons.search, size: 18, color: p.inkSecondary),
              ),
            ),
          );

          final discoverButton = ScholarActionButton(
            key: const Key('btn_run_discovery'),
            expand: stackSearchControls,
            padding: _kActionBtnPadding,
            onPressed: studio.isDiscovering ? null : onRunDiscovery,
            leading:
                studio.isDiscovering
                    ? ScholarLaserGlyph(size: 15, color: p.onPrimary)
                    : null,
            icon: studio.isDiscovering ? null : Icons.travel_explore_outlined,
            label: studio.isDiscovering ? 'Discovering…' : 'Discover',
          );

          final discoveryTitle = Text(
            'Scholarly search engine',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ScholarTypography.display(color: p.ink, fontSize: 18),
          );

          final activeCountBadge = Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: p.surfaceSubtle,
              borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
              border: Border.all(color: p.border, width: 1),
            ),
            child: Text(
              '[${enabledProviders.length}/${DiscoveryProviderId.values.length} active]',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ScholarTypography.mono(color: p.supported, fontSize: 11),
            ),
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Ruled Discovery Header
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 11),
                child:
                    stackHeaderBadge
                        ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            discoveryTitle,
                            const SizedBox(height: 6),
                            activeCountBadge,
                          ],
                        )
                        : Row(
                          children: [
                            Expanded(child: discoveryTitle),
                            const SizedBox(width: 8),
                            Flexible(flex: 0, child: activeCountBadge),
                          ],
                        ),
              ),
              Divider(height: 1, thickness: 1, color: p.border),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (stackSearchControls) ...[
                      queryInput,
                      const SizedBox(height: 10),
                      discoverButton,
                    ] else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: queryInput),
                          const SizedBox(width: 10),
                          discoverButton,
                        ],
                      ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children:
                          DiscoveryProviderId.values.map((provider) {
                            final isEnabled = enabledProviders.contains(
                              provider,
                            );
                            return _ArchitecturalProviderToggle(
                              key: Key('chip_provider_${provider.wire}'),
                              label: provider.label,
                              isEnabled: isEnabled,
                              maxWidth: innerMaxWidth,
                              onTap:
                                  () =>
                                      studio.toggleDiscoveryProvider(provider),
                            );
                          }).toList(),
                    ),
                    if (studio.providerWarnings.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Semantics(
                        container: true,
                        liveRegion: true,
                        child: Container(
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: p.partialSoft,
                            borderRadius: BorderRadius.circular(
                              ScholarTheme.radiusSm,
                            ),
                            border: Border.all(color: p.partial, width: 1),
                          ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(color: p.partial, width: 2.5),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(11),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const ScholarEdgeSchematic(
                                    kind: ScholarEdgeKind.rateLimit429,
                                    size: 34,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Federated index notices',
                                          style: ScholarTypography.sans(
                                            color: p.ink,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        ...studio.providerWarnings.map(
                                          (warning) => Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 2,
                                            ),
                                            child: Text(
                                              warning,
                                              style: ScholarTypography.sans(
                                                color: p.inkSecondary,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w400,
                                              ),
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
                      ),
                    ],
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

/// Rectangular 3px architectural provider toggle with 2px active top rule (zero rounded lozenges).
class _ArchitecturalProviderToggle extends StatelessWidget {
  final String label;
  final bool isEnabled;
  final double maxWidth;
  final VoidCallback onTap;

  const _ArchitecturalProviderToggle({
    super.key,
    required this.label,
    required this.isEnabled,
    required this.maxWidth,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    return Semantics(
      button: true,
      selected: isEnabled,
      toggled: isEnabled,
      label: '$label scholarly index',
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: 48,
          minHeight: 48,
          maxWidth: maxWidth,
        ),
        child: Material(
          color: isEnabled ? p.primarySoft : p.surfaceSubtle,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
            side: BorderSide(
              color: isEnabled ? p.primary : p.borderStrong,
              width: 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
            onTap: onTap,
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: isEnabled ? p.primary : Colors.transparent,
                      width: 2.0,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.sans(
                            color: isEnabled ? p.ink : p.inkSecondary,
                            fontSize: 12,
                            fontWeight:
                                isEnabled ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isEnabled ? '[ON]' : '[OFF]',
                        style: ScholarTypography.mono(
                          color: isEnabled ? p.primary : p.inkSecondary,
                          fontSize: 10.5,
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

class _ScopeSummaryBar extends StatelessWidget {
  final int totalCount;
  final int selectedCount;
  final String activeClusterFilter;
  final VoidCallback? onResetFilter;
  final VoidCallback onClearScope;
  final VoidCallback onAskSelected;

  const _ScopeSummaryBar({
    required this.totalCount,
    required this.selectedCount,
    required this.activeClusterFilter,
    required this.onResetFilter,
    required this.onClearScope,
    required this.onAskSelected,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final textScale = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 3.0);
    final hasScopedSubset = selectedCount > 0;

    return AnimatedContainer(
      duration: ScholarTheme.motionFast(context),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: hasScopedSubset ? p.primarySoft : p.surface,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
        border: Border.all(
          color: hasScopedSubset ? p.primary : p.border,
          width: 1,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: hasScopedSubset ? p.primary : p.borderStrong,
              width: 2.5,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 11, 12, 11),
          child: LayoutBuilder(
            builder: (context, box) {
              final effectiveWidth = box.maxWidth / textScale;
              final isNarrow = effectiveWidth < 540;
              final isUltraNarrow = effectiveWidth < 390;

              final scopeToken =
                  hasScopedSubset
                      ? '[$selectedCount/$totalCount scoped]'
                      : '[$totalCount in scope]';

              final summaryHeader = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Ruled bibliography',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ScholarTypography.display(
                          color: p.ink,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        scopeToken,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ScholarTypography.mono(
                          color: hasScopedSubset ? p.primary : p.inkSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                      if (activeClusterFilter != 'all' && onResetFilter != null)
                        Text(
                          '[cluster: $activeClusterFilter]',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.mono(
                            color: p.provenance,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    hasScopedSubset
                        ? 'Grounded retrieval restricted to selected sources.'
                        : 'All listed workspace sources participate in grounded synthesis.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ScholarTypography.sans(
                      color: p.inkSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              );

              final clearBtn =
                  hasScopedSubset
                      ? OutlinedButton(
                        key: const Key('btn_clear_scope'),
                        style: _ledgerOutlinedStyle(p),
                        onPressed: onClearScope,
                        child: Text(
                          'Clear scope',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.sans(
                            color: p.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                      : null;

              final askBtn = ScholarActionButton(
                key: const Key('btn_ask_selected_sources'),
                expand: isNarrow && (clearBtn == null || isUltraNarrow),
                padding: _kActionBtnPadding,
                onPressed: onAskSelected,
                icon: Icons.chat_bubble_outline,
                label:
                    hasScopedSubset
                        ? 'Ask selected [$selectedCount]'
                        : (totalCount > 0 ? 'Ask sources' : 'Open Assistant'),
              );

              if (isNarrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    summaryHeader,
                    const SizedBox(height: 10),
                    if (clearBtn != null && isUltraNarrow) ...[
                      clearBtn,
                      const SizedBox(height: 8),
                      askBtn,
                    ] else if (clearBtn != null)
                      Row(
                        children: [
                          Expanded(child: clearBtn),
                          const SizedBox(width: 8),
                          Expanded(child: askBtn),
                        ],
                      )
                    else
                      askBtn,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: summaryHeader),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [if (clearBtn != null) clearBtn, askBtn],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Architectural Ledger Bibliography Row (`2.5px` left status spine, `1px` crisp dividers, bracketed mono tokens).
class _ScholarSourceCard extends StatelessWidget {
  final int indexNumber;
  final ScholarSource source;
  final bool isSelected;
  final bool isInspected;
  final VoidCallback onToggleSelection;
  final VoidCallback onInspectEvidence;
  final VoidCallback onDelete;

  const _ScholarSourceCard({
    super.key,
    required this.indexNumber,
    required this.source,
    required this.isSelected,
    required this.isInspected,
    required this.onToggleSelection,
    required this.onInspectEvidence,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final yearPart =
        (source.publishedAt != null && source.publishedAt!.trim().isNotEmpty)
            ? ' · ${source.publishedAt!.split('-').first}'
            : '';
    final indexTag = '[${indexNumber.toString().padLeft(2, '0')}]';
    final kindTag =
        source.isPdf
            ? '[PDF]'
            : (source.kind == 'web_page' ? '[WEB]' : '[INDEX]');
    final venueLabel =
        source.isPdf
            ? (source.provider ?? 'Local manuscript')
            : (source.publisher ?? source.provider ?? source.ingestionStatus);
    final spineColor =
        isSelected
            ? p.primary
            : (isInspected ? p.provenance : Colors.transparent);

    return AnimatedContainer(
      duration: ScholarTheme.motionFast(context),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
        border: Border.all(
          color:
              isSelected ? p.primary : (isInspected ? p.provenance : p.border),
          width: 1,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: spineColor, width: 2.5)),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final maxTokenWidth = (box.maxWidth - 28).clamp(
              120.0,
              double.infinity,
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Unified Single-Stop Accessible Scope Selection Header
                Semantics(
                  checked: isSelected,
                  selected: isSelected,
                  button: true,
                  label:
                      '${source.title}, ${source.authorsLabel}$yearPart, $venueLabel',
                  child: InkWell(
                    onTap: onToggleSelection,
                    child: ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          indexTag,
                                          style: ScholarTypography.mono(
                                            color:
                                                isSelected
                                                    ? p.primary
                                                    : p.inkSecondary,
                                            fontSize: 11,
                                          ),
                                        ),
                                        Text(
                                          kindTag,
                                          style: ScholarTypography.mono(
                                            color:
                                                source.isPdf
                                                    ? p.provenance
                                                    : p.supported,
                                            fontSize: 11,
                                          ),
                                        ),
                                        ConstrainedBox(
                                          constraints: BoxConstraints(
                                            maxWidth: maxTokenWidth,
                                          ),
                                          child: Text(
                                            venueLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: ScholarTypography.sans(
                                              color: p.inkSecondary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      source.title,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: ScholarTypography.display(
                                        color: p.ink,
                                        fontSize: 17.5,
                                        height: 1.26,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${source.authorsLabel}$yearPart',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: ScholarTypography.sans(
                                        color:
                                            isSelected ? p.ink : p.inkSecondary,
                                        fontSize: 12.5,
                                        fontWeight:
                                            isSelected
                                                ? FontWeight.w600
                                                : FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            IgnorePointer(
                              child: SizedBox(
                                width: 48,
                                height: 48,
                                child: Checkbox(
                                  key: Key(
                                    'checkbox_source_${source.sourceId}',
                                  ),
                                  value: isSelected,
                                  activeColor: p.primary,
                                  checkColor: p.onPrimary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                  side: BorderSide(
                                    color: p.borderStrong,
                                    width: 1.4,
                                  ),
                                  onChanged: (_) => onToggleSelection(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Divider(height: 1, thickness: 1, color: p.border),
                // Ruled Technical Metadata Row
                Container(
                  color: p.surfaceSubtle.withValues(alpha: 0.55),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '[${source.chunkCount} chunks]',
                        style: ScholarTypography.mono(
                          color: p.ink,
                          fontSize: 11,
                        ),
                      ),
                      if (source.doi != null && source.doi!.trim().isNotEmpty)
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: maxTokenWidth),
                          child: Text(
                            '[DOI ${source.doi}]',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ScholarTypography.mono(
                              color: p.provenance,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      if (isSelected)
                        Text(
                          '[ON · scoped]',
                          style: ScholarTypography.mono(
                            color: p.primary,
                            fontSize: 11,
                          ),
                        )
                      else if (isInspected)
                        Text(
                          '[inspecting]',
                          style: ScholarTypography.mono(
                            color: p.provenance,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                ),
                Divider(height: 1, thickness: 1, color: p.border),
                // Ruled Action Strip
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Semantics(
                            selected: isInspected,
                            child: OutlinedButton(
                              key: Key(
                                'btn_inspect_evidence_${source.sourceId}',
                              ),
                              style: _ledgerOutlinedStyle(
                                p,
                                highlighted: isInspected,
                                accent: p.provenance,
                                accentSoft: p.provenanceSoft,
                                radius: ScholarTheme.radiusSm,
                              ),
                              onPressed: onInspectEvidence,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ExcludeSemantics(
                                    child: Icon(
                                      Icons.fact_check_outlined,
                                      size: 16,
                                      color: isInspected ? p.provenance : p.ink,
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Flexible(
                                    child: Text(
                                      isInspected
                                          ? 'Inspecting evidence'
                                          : 'Inspect evidence',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ScholarTypography.sans(
                                        color:
                                            isInspected ? p.provenance : p.ink,
                                        fontSize: 12.5,
                                        fontWeight:
                                            isInspected
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        key: Key('btn_delete_source_${source.sourceId}'),
                        tooltip: 'Remove ${source.title}',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: Icon(
                          Icons.delete_outline,
                          size: 19,
                          color: p.inkSecondary,
                        ),
                        onPressed: onDelete,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EmptyLibraryCard extends StatelessWidget {
  final bool showSampleAction;
  final bool isFilteredSubset;
  final VoidCallback onResetFilter;
  final VoidCallback onOpenAssistant;
  final VoidCallback onUploadPdf;
  final VoidCallback onAddSamplePdf;

  const _EmptyLibraryCard({
    required this.showSampleAction,
    required this.isFilteredSubset,
    required this.onResetFilter,
    required this.onOpenAssistant,
    required this.onUploadPdf,
    required this.onAddSamplePdf,
  });

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
        border: Border.all(color: p.border, width: 1),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ScholarEdgeSchematic(
                    kind:
                        isFilteredSubset
                            ? ScholarEdgeKind.emptyFilterCluster
                            : ScholarEdgeKind.emptyCorpus,
                    size: 46,
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      '[0 local or saved sources]',
                      style: ScholarTypography.mono(
                        color: p.inkSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                isFilteredSubset
                    ? 'No sources in the active constellation cluster'
                    : 'Search papers above or ask the Assistant directly',
                style: ScholarTypography.display(color: p.ink, fontSize: 19),
              ),
              const SizedBox(height: 6),
              Text(
                isFilteredSubset
                    ? 'Reset the constellation filter or run scholarly index discovery above to populate this repository cluster.'
                    : 'No PDF upload is required — search OpenAlex, Crossref, arXiv & Semantic Scholar above, or jump straight to Ask to auto-search and synthesize answers. Upload local PDFs anytime if you also want private files included.',
                style: ScholarTypography.sans(
                  color: p.inkSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (isFilteredSubset)
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: box.maxWidth),
                      child: OutlinedButton(
                        style: _ledgerOutlinedStyle(p),
                        onPressed: onResetFilter,
                        child: const Text(
                          'Show all sources',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth),
                    child: ScholarActionButton(
                      padding: _kActionBtnPadding,
                      icon: Icons.chat_bubble_outline,
                      label: 'Ask Assistant',
                      onPressed: onOpenAssistant,
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth),
                    child: OutlinedButton.icon(
                      style: _ledgerOutlinedStyle(p),
                      icon: const Icon(Icons.upload_file_outlined, size: 16),
                      label: const Text(
                        'Add PDF (optional)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onPressed: onUploadPdf,
                    ),
                  ),
                  if (showSampleAction)
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: box.maxWidth),
                      child: OutlinedButton(
                        style: _ledgerOutlinedStyle(p),
                        onPressed: onAddSamplePdf,
                        child: const Text(
                          'Add sample PDF',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EvidenceInspectorPane extends StatelessWidget {
  final List<EvidenceSpanItem> spans;
  final ScholarSource? inspectedSource;
  final bool isModalSheet;
  final VoidCallback? onClose;

  const _EvidenceInspectorPane({
    required this.spans,
    required this.inspectedSource,
    required this.isModalSheet,
    this.onClose,
  });

  String _formatConfidence(double raw) {
    final pct = raw <= 1.0 ? (raw * 100).round() : raw.round();
    return '[$pct% conf]';
  }

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isModalSheet)
          Center(
            child: Container(
              width: 32,
              height: 3,
              margin: const EdgeInsets.only(top: 10, bottom: 2),
              decoration: BoxDecoration(
                color: p.borderStrong,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                          'Evidence span inspector',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: ScholarTypography.display(
                            color: p.ink,
                            fontSize: 19,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: p.provenanceSoft,
                            borderRadius: BorderRadius.circular(
                              ScholarTheme.radiusSm,
                            ),
                            border: Border.all(
                              color: p.provenance.withValues(alpha: 0.45),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            '[${spans.length} spans]',
                            style: ScholarTypography.mono(
                              color: p.provenance,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      inspectedSource != null
                          ? inspectedSource!.title
                          : 'Select “Inspect evidence” on any source to audit primary passages.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ScholarTypography.sans(
                        color: inspectedSource != null ? p.ink : p.inkSecondary,
                        fontSize: 12.5,
                        fontWeight:
                            inspectedSource != null
                                ? FontWeight.w500
                                : FontWeight.w400,
                      ),
                    ),
                    if (inspectedSource?.doi != null &&
                        inspectedSource!.doi!.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        '[DOI ${inspectedSource!.doi}]',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ScholarTypography.mono(
                          color: p.inkSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (isModalSheet && onClose != null)
                IconButton(
                  tooltip: 'Close evidence inspector',
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: Icon(Icons.close, size: 19, color: p.inkSecondary),
                  onPressed: onClose,
                ),
            ],
          ),
        ),
        Divider(height: 1, thickness: 1, color: p.border),
        Expanded(
          child:
              spans.isEmpty
                  ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '[0 spans loaded]',
                          style: ScholarTypography.mono(
                            color: p.inkSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No extracted spans available for this selection.',
                          textAlign: TextAlign.center,
                          style: ScholarTypography.sans(
                            color: p.inkSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  )
                  : SelectionArea(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(14),
                      itemCount: spans.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final span = spans[index];
                        final conf = span.confidence;
                        final highConf = conf != null && conf >= 0.85;
                        final accent = highConf ? p.supported : p.provenance;

                        return Container(
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(
                              ScholarTheme.radiusSm,
                            ),
                            border: Border.all(color: p.border, width: 1),
                          ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(color: accent, width: 2.5),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  color: p.surfaceSubtle,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        '[${span.locatorLabel}]',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ScholarTypography.mono(
                                          color: p.provenance,
                                          fontSize: 11,
                                        ),
                                      ),
                                      Text(
                                        '[${span.modality} · ${span.extractionMethod}]',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ScholarTypography.mono(
                                          color: p.inkSecondary,
                                          fontSize: 11,
                                        ),
                                      ),
                                      if (conf != null)
                                        Text(
                                          _formatConfidence(conf),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: ScholarTypography.mono(
                                            color:
                                                highConf
                                                    ? p.supported
                                                    : p.partial,
                                            fontSize: 11,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: p.border,
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(
                                    span.text,
                                    style: ScholarTypography.manuscript(
                                      color: p.ink,
                                      fontSize: 15,
                                      height: 1.56,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
        ),
      ],
    );
  }
}

class _NewWorkspaceDialog extends StatefulWidget {
  const _NewWorkspaceDialog();

  @override
  State<_NewWorkspaceDialog> createState() => _NewWorkspaceDialogState();
}

class _NewWorkspaceDialogState extends State<_NewWorkspaceDialog> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final FocusNode _titleFocus = FocusNode();
  String? _titleError;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Enter a workspace title to continue.');
      _titleFocus.requestFocus();
      return;
    }
    final desc = _descriptionController.text.trim();
    Navigator.of(
      context,
    ).pop((title: title, description: desc.isEmpty ? null : desc));
  }

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    return AlertDialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ScholarTheme.radiusLg),
        side: BorderSide(color: p.borderStrong, width: 1),
      ),
      title: Text(
        'Create research workspace',
        style: ScholarTypography.display(color: p.ink, fontSize: 19),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('input_new_workspace_title'),
                controller: _titleController,
                focusNode: _titleFocus,
                textInputAction: TextInputAction.next,
                onChanged: (v) {
                  if (_titleError != null && v.trim().isNotEmpty) {
                    setState(() => _titleError = null);
                  }
                },
                style: ScholarTypography.sans(
                  color: p.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                ),
                decoration: InputDecoration(
                  labelText: 'Workspace title',
                  hintText: 'Fault-tolerant surface codes…',
                  errorText: _titleError,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('input_new_workspace_description'),
                controller: _descriptionController,
                maxLines: 2,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                style: ScholarTypography.sans(
                  color: p.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                ),
                decoration: const InputDecoration(
                  labelText: 'Research scope (optional)',
                  hintText:
                      'Key hypotheses, target venues, or inclusion criteria…',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          style: _ledgerOutlinedStyle(p),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ScholarActionButton(
          key: const Key('btn_confirm_create_workspace'),
          padding: _kActionBtnPadding,
          onPressed: _submit,
          label: 'Create workspace',
        ),
      ],
    );
  }
}
