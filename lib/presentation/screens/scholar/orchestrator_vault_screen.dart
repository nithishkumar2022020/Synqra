import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/services/otel_telemetry_service.dart';
import '../../../core/theme/scholar_theme.dart';
import '../../../data/services/synqra_scholar_api_client.dart';
import '../../../domain/models/scholar_models.dart';
import '../../providers/scholar_studio_provider.dart';
import '../../widgets/scholar_brand_motion.dart';
import '../../widgets/scholar_infographics.dart';

class OrchestratorVaultScreen extends StatefulWidget {
  final VoidCallback onSignedOut;

  const OrchestratorVaultScreen({super.key, required this.onSignedOut});

  @override
  State<OrchestratorVaultScreen> createState() =>
      _OrchestratorVaultScreenState();
}

class _OrchestratorVaultScreenState extends State<OrchestratorVaultScreen> {
  final TextEditingController _apiKeyController = TextEditingController();
  final TextEditingController _labelController = TextEditingController();
  final TextEditingController _endpointController = TextEditingController();
  final FocusNode _endpointFocusNode = FocusNode();

  ByokProviderId _selectedProvider = ByokProviderId.gemini;
  bool _saveToServerVault = false;
  bool _obscureApiKey = true;
  bool _isVerifyingKey = false;
  bool _isProbingEndpoint = false;
  bool _endpointInitialized = false;

  ({bool valid, String message})? _byokFeedback;
  ({bool online, String message})? _endpointFeedback;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final studio = context.read<ScholarStudioProvider>();
    if (!_endpointInitialized) {
      _endpointController.text = studio.baseUrl;
      _endpointInitialized = true;
    } else if (!_endpointFocusNode.hasFocus &&
        _endpointController.text != studio.baseUrl) {
      _endpointController.text = studio.baseUrl;
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _labelController.dispose();
    _endpointController.dispose();
    _endpointFocusNode.dispose();
    super.dispose();
  }

  Future<void> _handleVerifyAndSaveKey(ScholarStudioProvider studio) async {
    if (_isVerifyingKey) return;
    setState(() {
      _isVerifyingKey = true;
      _byokFeedback = null;
    });

    final result = await studio.verifyAndSaveKey(
      provider: _selectedProvider,
      apiKey: _apiKeyController.text,
      saveToServerVault: _saveToServerVault,
      label: _labelController.text,
    );

    if (!mounted) return;
    setState(() {
      _isVerifyingKey = false;
      if (result.valid) {
        _byokFeedback = (
          valid: true,
          message: 'Verified · [${result.latencyMs} ms] · ${result.model}',
        );
        _apiKeyController.clear();
        _labelController.clear();
      } else {
        _byokFeedback = (
          valid: false,
          message: result.error ?? 'Unable to verify API key.',
        );
      }
    });
  }

  Future<void> _handleSaveEndpoint(
    ScholarStudioProvider studio, [
    String? presetUrl,
  ]) async {
    if (_isProbingEndpoint) return;
    final target = (presetUrl ?? _endpointController.text).trim();
    if (presetUrl != null) {
      _endpointController.text = presetUrl;
    }
    setState(() {
      _isProbingEndpoint = true;
      _endpointFeedback = null;
    });

    await studio.updateEndpoint(target);
    if (!mounted) return;

    setState(() {
      _isProbingEndpoint = false;
      _endpointController.text = studio.baseUrl;
      _endpointFeedback =
          studio.backendOnline
              ? (
                online: true,
                message: 'Connected · ${studio.baseUrl} responded healthy',
              )
              : (
                online: false,
                message:
                    studio.useShowcaseFallback
                        ? 'Offline · ${studio.baseUrl} unreachable, showcase active'
                        : 'Offline · ${studio.baseUrl} failed health probe',
              );
    });
  }

  Future<void> _handleCopyOtlpJson(OtelTelemetryService otel) async {
    final jsonPayload = otel.exportOtlpJson();
    await Clipboard.setData(ClipboardData(text: jsonPayload));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied OTLP JSON (${otel.spans.length} spans) to clipboard.',
        ),
      ),
    );
  }

  Future<void> _handleCopyTraceparent(String traceparent) async {
    await Clipboard.setData(ClipboardData(text: traceparent));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied W3C traceparent to clipboard.')),
    );
  }

  Future<void> _handleSignOut(ScholarStudioProvider studio) async {
    await studio.signOut();
    if (!mounted) return;
    widget.onSignedOut();
  }

  String _maskEphemeralKey(String raw) {
    final clean = raw.trim();
    if (clean.length <= 8) return '••••••••';
    return '${clean.substring(0, 4)}••••${clean.substring(clean.length - 3)}';
  }

  String _formatCompactInt(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      final k = value / 1000;
      return k == k.roundToDouble()
          ? '${k.round()}k'
          : '${k.toStringAsFixed(1)}k';
    }
    return value.toString();
  }

  int _poolAverageEwmaLatencyMs(List<OrchestratorSlot> slots) {
    if (slots.isEmpty) return 0;
    final sum = slots.fold<int>(0, (acc, slot) => acc + slot.ewmaLatencyMs);
    return (sum / slots.length).round();
  }

  int _total429Count(List<OrchestratorSlot> slots) {
    return slots.fold<int>(0, (acc, s) => acc + s.total429s);
  }

  String _format429Badge(int count) {
    return '[$count HTTP ${count == 1 ? '429' : '429s'}]';
  }

  @override
  Widget build(BuildContext context) {
    final studio = context.watch<ScholarStudioProvider>();
    final p = ScholarPalette.of(context);

    return ListenableBuilder(
      listenable: studio.otel,
      builder: (context, _) {
        return ColoredBox(
          color: p.canvas,
          child: SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, viewport) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final isCompact = viewport.maxWidth < 640;
                final isWideSplit = (viewport.maxWidth / textScale) >= 1040;
                final horizontalPad = isCompact ? 14.0 : 24.0;
                final verticalTop = isCompact ? 14.0 : 20.0;

                final custodyLedger = RepaintBoundary(
                  child: _buildByokCustodySection(context, studio, p),
                );
                final slotPoolLedger = RepaintBoundary(
                  child: _buildSlotPoolLedgerSection(context, studio, p),
                );
                final otelLedger = RepaintBoundary(
                  child: _buildOtelLedgerSection(context, studio, p),
                );
                final backendLedger = RepaintBoundary(
                  child: _buildBackendSessionSection(context, studio, p),
                );

                Widget wrapWidth(Widget child) => Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1180),
                    child: SizedBox(width: double.infinity, child: child),
                  ),
                );

                return ListView(
                  cacheExtent: 720,
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    verticalTop,
                    horizontalPad,
                    32,
                  ),
                  children: [
                    wrapWidth(_buildMasthead(context, studio, p)),
                    if (studio.errorBanner != null) ...[
                      const SizedBox(height: 12),
                      wrapWidth(_buildErrorBanner(context, studio, p)),
                    ],
                    const SizedBox(height: 16),
                    if (isWideSplit) ...[
                      wrapWidth(
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 11, child: custodyLedger),
                            const SizedBox(width: 20),
                            Expanded(flex: 12, child: slotPoolLedger),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      wrapWidth(
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 12, child: otelLedger),
                            const SizedBox(width: 20),
                            Expanded(flex: 11, child: backendLedger),
                          ],
                        ),
                      ),
                    ] else ...[
                      wrapWidth(custodyLedger),
                      const SizedBox(height: 18),
                      wrapWidth(slotPoolLedger),
                      const SizedBox(height: 18),
                      wrapWidth(otelLedger),
                      const SizedBox(height: 18),
                      wrapWidth(backendLedger),
                    ],
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Masthead — Editorial Serif (400w) + Bracketed Tabular Telemetry
  // ---------------------------------------------------------------------------

  Widget _buildMasthead(
    BuildContext context,
    ScholarStudioProvider studio,
    ScholarPalette p,
  ) {
    final total429s = _total429Count(studio.slots);

    return Container(
      padding: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.border, width: 1)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(1.0);
          final isNarrow = (constraints.maxWidth / textScale) < 600;
          final headingBlock = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Key custody & free routing',
                style: ScholarTypography.display(
                  color: p.ink,
                  fontSize: isNarrow ? 22 : 25,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Dual-mode credential isolation, pre-emptive 85% quota rotation, and W3C trace verification.',
                style: ScholarTypography.sans(
                  color: p.inkSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          );

          final controlsWrap = Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildBracketTag(
                label: r'[$0.00]',
                fg: p.supported,
                bg: p.supportedSoft,
                border: p.supported.withValues(alpha: 0.4),
              ),
              _buildBracketTag(
                label: _format429Badge(total429s),
                fg: total429s == 0 ? p.supported : p.partial,
                bg: total429s == 0 ? p.supportedSoft : p.partialSoft,
                border: (total429s == 0 ? p.supported : p.partial).withValues(
                  alpha: 0.4,
                ),
              ),
              _LedgerOutlineButton(
                onPressed: studio.refreshWorkspaceState,
                icon: Icons.sync,
                label: 'Sync telemetry',
                palette: p,
              ),
              _LedgerOutlineButton(
                buttonKey: const Key('btn_replay_boot'),
                onPressed: ScholarBootOverlay.replay,
                icon: Icons.restart_alt_outlined,
                label: 'Replay boot',
                palette: p,
              ),
            ],
          );

          if (isNarrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                headingBlock,
                const SizedBox(height: 10),
                controlsWrap,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: headingBlock),
              const SizedBox(width: 16),
              Flexible(child: controlsWrap),
            ],
          );
        },
      ),
    );
  }

  Widget _buildErrorBanner(
    BuildContext context,
    ScholarStudioProvider studio,
    ScholarPalette p,
  ) {
    return ScholarSadPathBanner(
      kind: ScholarEdgeKind.networkOffline,
      tag: '[ORCHESTRATOR · ALERT]',
      message: studio.errorBanner!,
      onDismiss: studio.clearError,
    );
  }

  // ---------------------------------------------------------------------------
  // 1. Dual-Mode BYOK Key Custody (Top on Mobile, Left Split on Desktop)
  // ---------------------------------------------------------------------------

  Widget _buildByokCustodySection(
    BuildContext context,
    ScholarStudioProvider studio,
    ScholarPalette p,
  ) {
    final activeEphemeralEntries =
        studio.ephemeralByok.keys.entries
            .where((e) => e.value.any((k) => k.trim().isNotEmpty))
            .toList();
    final totalConfigured =
        activeEphemeralEntries.fold<int>(
          0,
          (acc, e) => acc + e.value.where((k) => k.trim().isNotEmpty).length,
        ) +
        studio.vaultKeys.length;
    final activeModeTag =
        _saveToServerVault ? '[AES-256-GCM]' : '[X-SYNQRA-BYOK]';
    final activeModeColor = _saveToServerVault ? p.provenance : p.supported;
    final activeModeSoft =
        _saveToServerVault ? p.provenanceSoft : p.supportedSoft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DualCustodyPrivacySplit(
          saveToServerVault: _saveToServerVault,
          onChanged: (next) => setState(() => _saveToServerVault = next),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
            border: Border.all(color: p.border, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Ruled sub-header strip
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(ScholarTheme.radiusMd),
                  ),
                  border: Border(bottom: BorderSide(color: p.border, width: 1)),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Credential verification & active keys',
                      style: ScholarTypography.sans(
                        color: p.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    _buildBracketTag(
                      label: activeModeTag,
                      fg: activeModeColor,
                      bg: activeModeSoft,
                      border: activeModeColor.withValues(alpha: 0.4),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final providerField = _buildLabeledField(
                          p: p,
                          label: 'Model provider',
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<ByokProviderId>(
                                  value: _selectedProvider,
                                  isExpanded: true,
                                  dropdownColor: p.surface,
                                  style: ScholarTypography.sans(
                                    color: p.ink,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  items:
                                      ByokProviderId.values
                                          .map(
                                            (provider) => DropdownMenuItem<
                                              ByokProviderId
                                            >(
                                              value: provider,
                                              child: Text(
                                                '${provider.label} · ${provider.defaultModel}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                  onChanged: (next) {
                                    if (next == null) return;
                                    setState(() {
                                      _selectedProvider = next;
                                      _byokFeedback = null;
                                    });
                                  },
                                ),
                              ),
                            ),
                          ),
                        );

                        final labelField = _buildLabeledField(
                          p: p,
                          label: 'Key label (optional)',
                          child: TextField(
                            controller: _labelController,
                            textInputAction: TextInputAction.next,
                            style: ScholarTypography.sans(
                              color: p.ink,
                              fontSize: 13.5,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Lab quota or personal key',
                            ),
                          ),
                        );

                        final textScale = MediaQuery.textScalerOf(
                          context,
                        ).scale(1.0);
                        if ((constraints.maxWidth / textScale) < 560) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              providerField,
                              const SizedBox(height: 10),
                              labelField,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 3, child: providerField),
                            const SizedBox(width: 12),
                            Expanded(flex: 2, child: labelField),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    _buildLabeledField(
                      p: p,
                      label: 'Provider API key',
                      child: TextField(
                        key: const Key('input_byok_api_key'),
                        controller: _apiKeyController,
                        obscureText: _obscureApiKey,
                        enableInteractiveSelection: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        keyboardType: TextInputType.visiblePassword,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _handleVerifyAndSaveKey(studio),
                        style: ScholarTypography.mono(
                          color: p.ink,
                          fontSize: 13,
                        ),
                        decoration: InputDecoration(
                          hintText:
                              'Paste API key (${_selectedProvider.label})',
                          suffixIconConstraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          suffixIcon: IconButton(
                            tooltip:
                                _obscureApiKey
                                    ? 'Show API key'
                                    : 'Hide API key',
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            onPressed: () {
                              setState(() => _obscureApiKey = !_obscureApiKey);
                            },
                            icon: Icon(
                              _obscureApiKey
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 18,
                              color: p.inkSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildRuledSwitchRow(
                      p: p,
                      title: 'Strict BYOK only',
                      subtitle:
                          'Bypass shared server slots and route exclusively through your keys.',
                      value: studio.ephemeralByok.strictByok,
                      onChanged: studio.setStrictByok,
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final textScale = MediaQuery.textScalerOf(
                          context,
                        ).scale(1.0);
                        final fullWidthCta =
                            (constraints.maxWidth / textScale) < 460;
                        final cta = ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: ScholarActionButton(
                            key: const Key('btn_verify_save_byok'),
                            expand: fullWidthCta,
                            onPressed:
                                _isVerifyingKey
                                    ? null
                                    : () => _handleVerifyAndSaveKey(studio),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            leading:
                                _isVerifyingKey
                                    ? ScholarLaserGlyph(
                                      size: 15,
                                      color: p.onPrimary,
                                    )
                                    : null,
                            icon:
                                _isVerifyingKey
                                    ? null
                                    : Icons.verified_outlined,
                            label:
                                _isVerifyingKey
                                    ? 'Verifying key…'
                                    : 'Verify & save key',
                          ),
                        );

                        final targetNote = Text(
                          _saveToServerVault
                              ? 'Target: [AES-256-GCM] encrypted vault'
                              : 'Target: [X-SYNQRA-BYOK] session header',
                          style: ScholarTypography.mono(
                            color: p.inkSecondary,
                            fontSize: 11.5,
                          ),
                        );

                        if (fullWidthCta) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              cta,
                              const SizedBox(height: 8),
                              targetNote,
                            ],
                          );
                        }

                        return Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [cta, targetNote],
                        );
                      },
                    ),
                    if (_byokFeedback != null) ...[
                      const SizedBox(height: 10),
                      _buildInlineFeedback(
                        p: p,
                        isSuccess: _byokFeedback!.valid,
                        message: _byokFeedback!.message,
                      ),
                    ],
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: p.border),
              // Configured Keys Ruled Ledger
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Configured keys',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ScholarTypography.sans(
                          color: p.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '[$totalConfigured active]',
                      style: ScholarTypography.mono(
                        color:
                            totalConfigured > 0 ? p.supported : p.inkSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: p.border),
              if (activeEphemeralEntries.isEmpty && studio.vaultKeys.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const ScholarEdgeSchematic(
                        kind: ScholarEdgeKind.emptyVaultKeys,
                        size: 38,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'No dedicated keys stored. Requests use the shared \$0.00 pool until you add a Gemini, Groq, Cerebras, OpenRouter, or OpenAI key.',
                          style: ScholarTypography.sans(
                            color: p.inkSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final entry in activeEphemeralEntries)
                      for (final rawKey in entry.value.where(
                        (k) => k.trim().isNotEmpty,
                      )) ...[
                        _buildConfiguredKeyLedgerRow(
                          p: p,
                          providerLabel: entry.key.label,
                          modeBadge: '[X-SYNQRA-BYOK]',
                          modeColor: p.supported,
                          modeSoft: p.supportedSoft,
                          maskedKey: _maskEphemeralKey(rawKey),
                          detail: entry.key.defaultModel,
                          tooltip: 'Remove ${entry.key.label} session key',
                          onRemove: () => studio.setEphemeralKey(entry.key, ''),
                        ),
                        Divider(height: 1, thickness: 1, color: p.border),
                      ],
                    for (var i = 0; i < studio.vaultKeys.length; i++) ...[
                      _buildConfiguredKeyLedgerRow(
                        p: p,
                        providerLabel: studio.vaultKeys[i].provider.label,
                        modeBadge: '[AES-256-GCM]',
                        modeColor: p.provenance,
                        modeSoft: p.provenanceSoft,
                        maskedKey: studio.vaultKeys[i].maskedKey,
                        detail:
                            '${studio.vaultKeys[i].label ?? 'Vault key'} · ${studio.vaultKeys[i].defaultModel ?? studio.vaultKeys[i].provider.defaultModel}',
                        tooltip:
                            'Delete ${studio.vaultKeys[i].provider.label} vault key',
                        onRemove:
                            () => studio.removeVaultKey(
                              studio.vaultKeys[i].keyId,
                            ),
                      ),
                      if (i + 1 < studio.vaultKeys.length)
                        Divider(height: 1, thickness: 1, color: p.border),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildConfiguredKeyLedgerRow({
    required ScholarPalette p,
    required String providerLabel,
    required String modeBadge,
    required Color modeColor,
    required Color modeSoft,
    required String maskedKey,
    required String detail,
    required String tooltip,
    required VoidCallback onRemove,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: modeColor, width: 2)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      providerLabel,
                      style: ScholarTypography.sans(
                        color: p.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    _buildBracketTag(
                      label: modeBadge,
                      fg: modeColor,
                      bg: modeSoft,
                      border: modeColor.withValues(alpha: 0.4),
                    ),
                    Text(
                      maskedKey,
                      style: ScholarTypography.mono(color: p.ink, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ScholarTypography.mono(
                    color: p.inkSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: tooltip,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: onRemove,
            icon: Icon(Icons.delete_outline, size: 18, color: p.contradicted),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Ruled Live $0.00 Inference Pool Ledger (Zero Squircles, 3–4px Bars)
  // ---------------------------------------------------------------------------

  Widget _buildSlotPoolLedgerSection(
    BuildContext context,
    ScholarStudioProvider studio,
    ScholarPalette p,
  ) {
    final poolEwmaMs = _poolAverageEwmaLatencyMs(studio.slots);
    final metrics = <({String label, String value, Color accent})>[
      (
        label: 'Healthy slots',
        value: '[${studio.healthySlotCount}/${studio.slots.length}]',
        accent: p.supported,
      ),
      (label: 'Headroom shift', value: '[85%]', accent: p.provenance),
      (label: 'Cloud spend', value: r'[$0.00]', accent: p.supported),
      (label: 'Pool EWMA', value: '[$poolEwmaMs ms]', accent: p.ink),
    ];

    return _LedgerSheetSection(
      palette: p,
      title: r'Live $0.00 inference pool',
      subtitle:
          'Pre-emptive slot rotation shifts traffic at 85% daily headroom before HTTP 429 limits trigger.',
      badgeLabel: r'[$0.00]',
      badgeColor: p.supported,
      badgeSoft: p.supportedSoft,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Compact 4-Metric Ruled Summary Strip
          Container(
            decoration: BoxDecoration(
              color: p.surfaceSubtle,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(ScholarTheme.radiusMd),
              ),
              border: Border(bottom: BorderSide(color: p.border, width: 1)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                if ((constraints.maxWidth / textScale) < 560) {
                  return Column(
                    children: [
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _buildSummaryMetricCell(metrics[0], p),
                            ),
                            VerticalDivider(
                              width: 1,
                              thickness: 1,
                              color: p.border,
                            ),
                            Expanded(
                              child: _buildSummaryMetricCell(metrics[1], p),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, thickness: 1, color: p.border),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _buildSummaryMetricCell(metrics[2], p),
                            ),
                            VerticalDivider(
                              width: 1,
                              thickness: 1,
                              color: p.border,
                            ),
                            Expanded(
                              child: _buildSummaryMetricCell(metrics[3], p),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < metrics.length; i++) ...[
                        if (i > 0)
                          VerticalDivider(
                            width: 1,
                            thickness: 1,
                            color: p.border,
                          ),
                        Expanded(child: _buildSummaryMetricCell(metrics[i], p)),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
          // 1px-Ruled Slot Rows
          if (studio.slots.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No inference slots reported yet.',
                style: ScholarTypography.sans(
                  color: p.inkSecondary,
                  fontSize: 13,
                ),
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < studio.slots.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: p.border),
                  _buildSlotLedgerRow(studio.slots[i], p),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryMetricCell(
    ({String label, String value, Color accent}) item,
    ScholarPalette p,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ScholarTypography.sans(
              color: p.inkSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ScholarTypography.mono(
              color: item.accent,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlotLedgerRow(OrchestratorSlot slot, ScholarPalette p) {
    final statusStyle = _resolveSlotStatusStyle(slot.status, p);
    final latencyRatio = (slot.ewmaLatencyMs / 100.0).clamp(0.05, 1.0);
    final rpdRatio =
        slot.rpdLimit > 0
            ? (slot.rpdUsed / slot.rpdLimit).clamp(0.02, 1.0)
            : (slot.utilizationPct / 100.0).clamp(0.02, 1.0);
    final quotaRatio =
        (slot.utilizationPct / 100.0) > rpdRatio
            ? (slot.utilizationPct / 100.0).clamp(0.02, 1.0)
            : rpdRatio;

    return Container(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: statusStyle.fg, width: 2)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top model + status line
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    slot.model,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ScholarTypography.sans(
                      color: p.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  _buildBracketTag(
                    label: '[${slot.provider}]',
                    fg: p.primary,
                    bg: p.primarySoft,
                    border: p.primary.withValues(alpha: 0.35),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _buildBracketTag(
                    label: '[${slot.ewmaLatencyMs} ms]',
                    fg: p.ink,
                    bg: p.surfaceSubtle,
                    border: p.border,
                  ),
                  _buildBracketTag(
                    label: _format429Badge(slot.total429s),
                    fg: slot.total429s == 0 ? p.supported : p.partial,
                    bg: slot.total429s == 0 ? p.supportedSoft : p.partialSoft,
                    border: (slot.total429s == 0 ? p.supported : p.partial)
                        .withValues(alpha: 0.35),
                  ),
                  _buildBracketTag(
                    label: '[${statusStyle.label}]',
                    fg: statusStyle.fg,
                    bg: statusStyle.bg,
                    border: statusStyle.fg.withValues(alpha: 0.4),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Monospace tabular telemetry metadata line
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                '${slot.maskedKey} · ${slot.tier}',
                style: ScholarTypography.mono(
                  color: p.inkSecondary,
                  fontSize: 11.5,
                ),
              ),
              Text(
                'RPM ${slot.rpmUsed}/${slot.rpmLimit}',
                style: ScholarTypography.mono(
                  color: p.inkSecondary,
                  fontSize: 11.5,
                ),
              ),
              Text(
                'TPM ${_formatCompactInt(slot.tpmUsed)}/${_formatCompactInt(slot.tpmLimit)}',
                style: ScholarTypography.mono(
                  color: p.inkSecondary,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Crisp 3.5px Architectural Latency & Daily-Quota Bars (Zero 999px Capsules)
          LayoutBuilder(
            builder: (context, constraints) {
              final latencyMeter = _LedgerMeterBar(
                label: 'EWMA latency',
                valueText: '[${slot.ewmaLatencyMs} ms]',
                ratio: latencyRatio,
                fillColor: p.provenance,
                trackColor: p.surfaceSubtle,
                ruleColor: p.borderStrong,
                palette: p,
              );

              final quotaMeter = _LedgerMeterBar(
                label: 'Daily quota (${slot.rpdUsed}/${slot.rpdLimit})',
                valueText: '[${slot.utilizationPct.toStringAsFixed(0)}%]',
                ratio: quotaRatio,
                thresholdMarker: 0.85,
                fillColor: statusStyle.fg,
                trackColor: p.surfaceSubtle,
                ruleColor: p.borderStrong,
                palette: p,
              );

              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              if ((constraints.maxWidth / textScale) < 500) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    latencyMeter,
                    const SizedBox(height: 8),
                    quotaMeter,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: latencyMeter),
                  const SizedBox(width: 16),
                  Expanded(child: quotaMeter),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  ({String label, Color fg, Color bg}) _resolveSlotStatusStyle(
    String status,
    ScholarPalette p,
  ) {
    switch (status.toLowerCase()) {
      case 'healthy':
        return (label: 'healthy', fg: p.supported, bg: p.supportedSoft);
      case 'near_limit':
        return (label: 'near limit', fg: p.partial, bg: p.partialSoft);
      case 'warming':
        return (label: 'warming', fg: p.partial, bg: p.partialSoft);
      case 'cooldown':
      default:
        return (label: 'cooldown', fg: p.contradicted, bg: p.contradictedSoft);
    }
  }

  // ---------------------------------------------------------------------------
  // 3. OpenTelemetry Trace Ledger (W3C traceparent Ring Buffer)
  // ---------------------------------------------------------------------------

  Widget _buildOtelLedgerSection(
    BuildContext context,
    ScholarStudioProvider studio,
    ScholarPalette p,
  ) {
    final otel = studio.otel;
    final spans = otel.spans;
    final successPct = (otel.successRate * 100).toStringAsFixed(0);
    final avgOtelSuffix =
        spans.isEmpty ? '' : ' · avg [${otel.averageLatencyMs} ms]';

    return _LedgerSheetSection(
      palette: p,
      title: 'OpenTelemetry trace ledger',
      subtitle:
          'Client-side W3C traceparent ring buffer ($successPct% OK$avgOtelSuffix · collector cost [\$0.00]).',
      badgeLabel: '[${spans.length}/${OtelTelemetryService.maxBufferSize}]',
      badgeColor: p.provenance,
      badgeSoft: p.provenanceSoft,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: p.surfaceSubtle,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(ScholarTheme.radiusMd),
              ),
              border: Border(bottom: BorderSide(color: p.border, width: 1)),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _LedgerOutlineButton(
                  buttonKey: const Key('btn_export_otlp_json'),
                  onPressed: () => _handleCopyOtlpJson(otel),
                  icon: Icons.copy_all_outlined,
                  label: 'Copy OTLP JSON',
                  palette: p,
                ),
                _LedgerOutlineButton(
                  onPressed: otel.clear,
                  icon: Icons.delete_sweep_outlined,
                  label: 'Clear spans',
                  palette: p,
                ),
              ],
            ),
          ),
          if (spans.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const ScholarEdgeSchematic(
                    kind: ScholarEdgeKind.emptyTraceBuffer,
                    size: 38,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No client spans recorded yet. Run discovery, grounded inquiry, or synthesis verification to inspect live W3C traceparent headers.',
                      style: ScholarTypography.sans(
                        color: p.inkSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < spans.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: p.border),
                  _buildSpanLedgerRow(spans[i], p),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildSpanLedgerRow(OtelSpanRecord span, ScholarPalette p) {
    final ok = span.isOk;
    final statusFg = ok ? p.supported : p.contradicted;
    final statusBg = ok ? p.supportedSoft : p.contradictedSoft;
    final providerModel = [
      if (span.providerUsed != null && span.providerUsed!.isNotEmpty)
        span.providerUsed!,
      if (span.modelUsed != null && span.modelUsed!.isNotEmpty) span.modelUsed!,
    ].join(' · ');

    return Container(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: statusFg, width: 2)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildBracketTag(
                label: '[${span.statusCode}]',
                fg: statusFg,
                bg: statusBg,
                border: statusFg.withValues(alpha: 0.4),
              ),
              _buildBracketTag(
                label: '[${span.method}]',
                fg: p.primary,
                bg: p.primarySoft,
                border: p.primary.withValues(alpha: 0.35),
              ),
              _buildBracketTag(
                label: '[${span.durationMs} ms]',
                fg: p.ink,
                bg: p.surfaceSubtle,
                border: p.border,
              ),
              if (providerModel.isNotEmpty)
                _buildBracketTag(
                  label: '[$providerModel]',
                  fg: p.provenance,
                  bg: p.provenanceSoft,
                  border: p.provenance.withValues(alpha: 0.35),
                ),
              if (span.isByok)
                _buildBracketTag(
                  label: '[X-SYNQRA-BYOK]',
                  fg: p.supported,
                  bg: p.supportedSoft,
                  border: p.supported.withValues(alpha: 0.4),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              span.path,
              style: ScholarTypography.mono(
                color: p.ink,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  span.traceparent,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ScholarTypography.mono(
                    color: p.inkSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copy traceparent',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => _handleCopyTraceparent(span.traceparent),
                icon: Icon(
                  Icons.content_copy_outlined,
                  size: 16,
                  color: p.inkSecondary,
                ),
              ),
            ],
          ),
          if (span.error != null && span.error!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 4),
              child: Text(
                span.error!,
                style: ScholarTypography.sans(
                  color: p.contradicted,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Backend & Researcher Session Sheet
  // ---------------------------------------------------------------------------

  Widget _buildBackendSessionSection(
    BuildContext context,
    ScholarStudioProvider studio,
    ScholarPalette p,
  ) {
    const presets = <String>[
      SynqraScholarApiClient.productionBaseUrl,
      'http://127.0.0.1:18421',
      'http://localhost:8000',
    ];

    final statusFg = studio.backendOnline ? p.supported : p.provenance;
    final statusBg = studio.backendOnline ? p.supportedSoft : p.provenanceSoft;
    final statusTag = studio.backendOnline ? '[Online]' : r'[Showcase · $0.00]';

    return _LedgerSheetSection(
      palette: p,
      title: 'Backend & researcher session',
      subtitle:
          'Configure the FastAPI endpoint, deterministic offline fallback, and active operator credentials.',
      badgeLabel: statusTag,
      badgeColor: statusFg,
      badgeSoft: statusBg,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Ruled Researcher Identity Row
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surfaceSubtle,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(ScholarTheme.radiusMd),
              ),
              border: Border(bottom: BorderSide(color: p.border, width: 1)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
                    border: Border.all(color: p.borderStrong),
                  ),
                  child: Text(
                    '[${studio.userInitials}]',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ScholarTypography.mono(
                      color: p.primary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        studio.userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ScholarTypography.sans(
                          color: p.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        studio.userEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ScholarTypography.mono(
                          color: p.inkSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _buildBracketTag(
                            label: statusTag,
                            fg: statusFg,
                            bg: statusBg,
                            border: statusFg.withValues(alpha: 0.4),
                          ),
                          _buildBracketTag(
                            label: '[auth: ${studio.authMode}]',
                            fg: p.inkSecondary,
                            bg: p.surface,
                            border: p.border,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildLabeledField(
                  p: p,
                  label: 'FastAPI endpoint URL',
                  child: TextField(
                    key: const Key('input_backend_url'),
                    controller: _endpointController,
                    focusNode: _endpointFocusNode,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _handleSaveEndpoint(studio),
                    style: ScholarTypography.mono(color: p.ink, fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: SynqraScholarApiClient.productionBaseUrl,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final preset in presets)
                      _LedgerOutlineButton(
                        onPressed:
                            _isProbingEndpoint
                                ? null
                                : () => _handleSaveEndpoint(studio, preset),
                        icon:
                            preset.startsWith('https')
                                ? Icons.public_outlined
                                : Icons.terminal_outlined,
                        label: preset,
                        mono: true,
                        selected: studio.baseUrl == preset,
                        palette: p,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Entra ID mobile redirect URI: ${studio.entraRedirectUri}',
                  style: ScholarTypography.mono(
                    color: p.inkSecondary,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 12),
                _buildRuledSwitchRow(
                  p: p,
                  title: 'Showcase fallback when offline',
                  subtitle:
                      'Serve deterministic scholarly fixtures when local or remote FastAPI is unreachable.',
                  value: studio.useShowcaseFallback,
                  onChanged: studio.setShowcaseFallback,
                ),
                if (_endpointFeedback != null) ...[
                  const SizedBox(height: 10),
                  _buildInlineFeedback(
                    p: p,
                    isSuccess: _endpointFeedback!.online,
                    message: _endpointFeedback!.message,
                    useWarningWhenFalse: studio.useShowcaseFallback,
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      child: ScholarActionButton(
                        key: const Key('btn_save_endpoint'),
                        onPressed:
                            _isProbingEndpoint
                                ? null
                                : () => _handleSaveEndpoint(studio),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        leading:
                            _isProbingEndpoint
                                ? ScholarLaserGlyph(
                                  size: 15,
                                  color: p.onPrimary,
                                )
                                : null,
                        icon:
                            _isProbingEndpoint
                                ? null
                                : Icons.network_check_outlined,
                        label:
                            _isProbingEndpoint
                                ? 'Probing…'
                                : 'Save & probe health',
                      ),
                    ),
                    _LedgerOutlineButton(
                      buttonKey: const Key('btn_sign_out'),
                      onPressed: () => _handleSignOut(studio),
                      icon: Icons.logout_outlined,
                      label: 'Sign out',
                      destructive: true,
                      palette: p,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Shared Architectural Primitives (Zero Squircles, Strict >=48x48dp Targets)
  // ---------------------------------------------------------------------------

  Widget _buildLabeledField({
    required ScholarPalette p,
    required String label,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: ScholarTypography.sans(
            color: p.ink,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 5),
        child,
      ],
    );
  }

  Widget _buildRuledSwitchRow({
    required ScholarPalette p,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Semantics(
      toggled: value,
      label: '$title. $subtitle',
      excludeSemantics: true,
      onTap: () => onChanged(!value),
      child: Material(
        color: p.surfaceSubtle,
        borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
        child: InkWell(
          borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
          onTap: () => onChanged(!value),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
                border: Border.all(color: p.border, width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: ScholarTypography.sans(
                            color: p.ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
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
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Center(
                      child: IgnorePointer(
                        child: Switch.adaptive(
                          value: value,
                          activeTrackColor: p.supported,
                          onChanged: onChanged,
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
    );
  }

  Widget _buildInlineFeedback({
    required ScholarPalette p,
    required bool isSuccess,
    required String message,
    bool useWarningWhenFalse = false,
  }) {
    final fg =
        isSuccess
            ? p.supported
            : (useWarningWhenFalse ? p.partial : p.contradicted);
    final bg =
        isSuccess
            ? p.supportedSoft
            : (useWarningWhenFalse ? p.partialSoft : p.contradictedSoft);
    final icon =
        isSuccess
            ? Icons.check_circle_outline
            : (useWarningWhenFalse ? Icons.info_outline : Icons.error_outline);

    if (!isSuccess) {
      return ScholarSadPathBanner(
        kind:
            useWarningWhenFalse
                ? ScholarEdgeKind.networkOffline
                : ScholarEdgeKind.authRejected,
        tag: useWarningWhenFalse ? '[OFFLINE · SHOWCASE]' : '[KEY · REJECTED]',
        message: message,
        warningTone: useWarningWhenFalse,
      );
    }

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
          border: Border.all(color: fg.withValues(alpha: 0.4), width: 1),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: fg),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: ScholarTypography.mono(
                  color: fg,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBracketTag({
    required String label,
    required Color fg,
    required Color bg,
    required Color border,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 240),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
          border: Border.all(color: border, width: 1),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ScholarTypography.mono(
            color: fg,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// Editorial 400w serif section header + 1px architectural ledger container.
class _LedgerSheetSection extends StatelessWidget {
  final ScholarPalette palette;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final Color badgeColor;
  final Color badgeSoft;
  final Widget body;

  const _LedgerSheetSection({
    required this.palette,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.badgeColor,
    required this.badgeSoft,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              title,
              style: ScholarTypography.display(
                color: palette.ink,
                fontSize: 19,
                fontWeight: FontWeight.w400,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: badgeSoft,
                borderRadius: BorderRadius.circular(ScholarTheme.radiusSm),
                border: Border.all(
                  color: badgeColor.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              child: Text(
                badgeLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ScholarTypography.mono(
                  color: badgeColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: ScholarTypography.sans(
            color: palette.inkSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
            border: Border.all(color: palette.border, width: 1),
          ),
          child: body,
        ),
      ],
    );
  }
}

/// Crisp 3.5px architectural meter bar (zero 999px capsules, tabular-nums value).
class _LedgerMeterBar extends StatelessWidget {
  final String label;
  final String valueText;
  final double ratio;
  final double? thresholdMarker;
  final Color fillColor;
  final Color trackColor;
  final Color ruleColor;
  final ScholarPalette palette;

  const _LedgerMeterBar({
    required this.label,
    required this.valueText,
    required this.ratio,
    this.thresholdMarker,
    required this.fillColor,
    required this.trackColor,
    required this.ruleColor,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ScholarTypography.sans(
                  color: palette.inkSecondary,
                  fontSize: 11.5,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              valueText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ScholarTypography.mono(
                color: fillColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 4,
          width: double.infinity,
          child: CustomPaint(
            painter: _ArchitecturalBarPainter(
              ratio: ratio.clamp(0.0, 1.0),
              thresholdMarker: thresholdMarker,
              fillColor: fillColor,
              trackColor: trackColor,
              ruleColor: ruleColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _ArchitecturalBarPainter extends CustomPainter {
  final double ratio;
  final double? thresholdMarker;
  final Color fillColor;
  final Color trackColor;
  final Color ruleColor;

  const _ArchitecturalBarPainter({
    required this.ratio,
    required this.thresholdMarker,
    required this.fillColor,
    required this.trackColor,
    required this.ruleColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final trackRect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(trackRect, Paint()..color = trackColor);
    canvas.drawRect(
      trackRect,
      Paint()
        ..color = ruleColor.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75,
    );

    if (ratio > 0) {
      final fillWidth = (size.width * ratio).clamp(2.0, size.width);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, fillWidth, size.height),
        Paint()..color = fillColor,
      );
    }

    if (thresholdMarker != null) {
      final tx = (size.width * thresholdMarker!).clamp(0.0, size.width);
      canvas.drawLine(
        Offset(tx, 0),
        Offset(tx, size.height),
        Paint()
          ..color = ruleColor
          ..strokeWidth = 1.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ArchitecturalBarPainter old) =>
      old.ratio != ratio ||
      old.fillColor != fillColor ||
      old.trackColor != trackColor;
}

/// Overflow-safe >=48x48dp 1px-bordered secondary button with 4px architectural corners.
class _LedgerOutlineButton extends StatelessWidget {
  final Key? buttonKey;
  final VoidCallback? onPressed;
  final IconData icon;
  final String label;
  final bool mono;
  final bool selected;
  final bool destructive;
  final ScholarPalette palette;

  const _LedgerOutlineButton({
    this.buttonKey,
    required this.onPressed,
    required this.icon,
    required this.label,
    this.mono = false,
    this.selected = false,
    this.destructive = false,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final fg =
        destructive
            ? palette.contradicted
            : (selected ? palette.primary : palette.ink);
    final borderColor =
        destructive
            ? palette.contradicted.withValues(alpha: 0.45)
            : (selected ? palette.primary : palette.borderStrong);
    final bgColor = selected ? palette.primarySoft : palette.surface;

    return Semantics(
      button: true,
      enabled: onPressed != null,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: OutlinedButton(
        key: buttonKey,
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: bgColor,
          foregroundColor: fg,
          side: BorderSide(color: borderColor, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ScholarTheme.radiusMd),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color:
                  onPressed == null
                      ? palette.inkSecondary
                      : (selected || destructive ? fg : palette.inkSecondary),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    mono
                        ? ScholarTypography.mono(
                          color: onPressed == null ? palette.inkSecondary : fg,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        )
                        : ScholarTypography.sans(
                          color: onPressed == null ? palette.inkSecondary : fg,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
