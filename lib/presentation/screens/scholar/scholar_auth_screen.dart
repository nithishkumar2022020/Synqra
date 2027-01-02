import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/scholar_theme.dart';
import '../../../domain/models/scholar_models.dart';
import '../../providers/scholar_studio_provider.dart';
import '../../widgets/scholar_brand_motion.dart';

class ScholarAuthScreen extends StatefulWidget {
  final VoidCallback onAuthenticated;

  const ScholarAuthScreen({super.key, required this.onAuthenticated});

  @override
  State<ScholarAuthScreen> createState() => _ScholarAuthScreenState();
}

class _ScholarAuthScreenState extends State<ScholarAuthScreen> {
  int _modeIndex = 0; // 0 = Sign In, 1 = Create Account, 2 = Ephemeral BYOK
  bool _obscurePassword = true;
  ByokProviderId _byokProvider = ByokProviderId.gemini;

  final TextEditingController _nameController = TextEditingController(
    text: 'Dr. Elena Rostova',
  );
  final TextEditingController _emailController = TextEditingController(
    text: 'elena.rostova@eth.ch',
  );
  final TextEditingController _passwordController = TextEditingController(
    text: 'scholar-pass-2026',
  );
  final TextEditingController _byokKeyController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _byokKeyController.dispose();
    super.dispose();
  }

  Future<void> _submitPrimaryAuth(ScholarStudioProvider studio) async {
    studio.clearError();
    if (_modeIndex == 2) {
      final ok = await studio.enterWithBrowserByok(
        provider: _byokProvider,
        apiKey: _byokKeyController.text,
      );
      if (ok && mounted) widget.onAuthenticated();
      return;
    }

    final ok = await studio.signInWithEmail(
      email: _emailController.text,
      password: _passwordController.text,
      displayName: _modeIndex == 1 ? _nameController.text : null,
      isSignUp: _modeIndex == 1,
    );
    if (ok && mounted) widget.onAuthenticated();
  }

  Future<void> _enterLiveAssistant(ScholarStudioProvider studio) async {
    await studio.enterLiveAssistantMode();
    if (mounted) widget.onAuthenticated();
  }

  Future<void> _enterWithEntra(ScholarStudioProvider studio) async {
    final ok = await studio.signInWithEntra();
    if (ok && mounted) widget.onAuthenticated();
  }

  Future<void> _enterShowcase(ScholarStudioProvider studio) async {
    await studio.enterZeroCostShowcase();
    if (mounted) widget.onAuthenticated();
  }

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final studio = context.watch<ScholarStudioProvider>();

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 640;
            final minScrollBodyHeight = math.max(
              0.0,
              constraints.maxHeight - 40.0,
            );
            final scrollView = SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 460,
                  minHeight: isMobile ? minScrollBodyHeight : 0.0,
                ),
                child: Column(
                  mainAxisAlignment:
                      isMobile
                          ? MainAxisAlignment.spaceBetween
                          : MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top Editorial Identity & Surface Toggle
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  const SynqraLogoMark(size: 26),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'Synqra',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ScholarTypography.display(
                                        color: p.ink,
                                        fontSize: 24,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'Scholar',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ScholarTypography.mono(
                                        color: p.supported,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              key: const Key('btn_auth_theme_toggle'),
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              tooltip:
                                  studio.isDarkMode
                                      ? 'Switch to Archival Vellum light surface'
                                      : 'Switch to Obsidian dark surface',
                              onPressed: studio.toggleThemeMode,
                              icon: Icon(
                                studio.isDarkMode
                                    ? Icons.light_mode_outlined
                                    : Icons.dark_mode_outlined,
                                color: p.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        Text(
                          'Every claim traced to the exact page. Zero hallucinated citations.',
                          style: ScholarTypography.display(
                            color: p.ink,
                            fontSize: 26,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Discover open-access papers across scholarly indices, inspect visual figures and tables, and verify every synthesized sentence before export.',
                          style: ScholarTypography.sans(
                            color: p.inkSecondary,
                            fontSize: 13.5,
                            height: 1.48,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Instant Live AI Assistant & Search Sheet + Demo Preview Option
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(
                              ScholarTheme.radiusMd,
                            ),
                            border: Border.all(color: p.borderStrong),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Instant AI assistant & paper search',
                                      style: ScholarTypography.sans(
                                        color: p.ink,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    studio.backendOnline
                                        ? '[Live · \$0]'
                                        : '[\$0.00]',
                                    style: ScholarTypography.mono(
                                      color: p.supported,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Ask any question and search OpenAlex, arXiv, Crossref & Semantic Scholar immediately — no PDF upload or account required.',
                                style: ScholarTypography.sans(
                                  color: p.inkSecondary,
                                  fontSize: 12.5,
                                  height: 1.44,
                                ),
                              ),
                              const SizedBox(height: 14),
                              ScholarActionButton(
                                key: const Key('btn_launch_live_assistant'),
                                expand: true,
                                icon: Icons.travel_explore_outlined,
                                label: 'Start Assistant & Search',
                                onPressed: () => _enterLiveAssistant(studio),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  key: const Key('btn_enter_showcase'),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(48),
                                    side: BorderSide(
                                      color: p.borderStrong,
                                      width: 1,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        ScholarTheme.radiusMd,
                                      ),
                                    ),
                                  ),
                                  icon: Icon(
                                    Icons.science_outlined,
                                    size: 16,
                                    color: p.inkSecondary,
                                  ),
                                  label: Text(
                                    'Open Interactive Showcase',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ScholarTypography.sans(
                                      color: p.ink,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  onPressed: () => _enterShowcase(studio),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Ruled Architectural Auth Sheet
                        Container(
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(
                              ScholarTheme.radiusMd,
                            ),
                            border: Border.all(color: p.border),
                          ),
                          child: AutofillGroup(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Ruled 3-Tab Architectural Mode Selector
                                Container(
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: p.border,
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      for (final item in const [
                                        (0, 'Sign in'),
                                        (1, 'Register'),
                                        (2, 'Device key'),
                                      ])
                                        Expanded(
                                          child: Semantics(
                                            button: true,
                                            selected: _modeIndex == item.$1,
                                            label:
                                                '${item.$2}, tab ${item.$1 + 1} of 3',
                                            excludeSemantics: true,
                                            onTap: () {
                                              studio.clearError();
                                              setState(
                                                () => _modeIndex = item.$1,
                                              );
                                            },
                                            child: InkWell(
                                              onTap: () {
                                                studio.clearError();
                                                setState(
                                                  () => _modeIndex = item.$1,
                                                );
                                              },
                                              child: Container(
                                                constraints:
                                                    const BoxConstraints(
                                                      minHeight: 48,
                                                    ),
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  color:
                                                      _modeIndex == item.$1
                                                          ? p.surfaceSubtle
                                                          : p.surface,
                                                  border: Border(
                                                    top: BorderSide(
                                                      color:
                                                          _modeIndex == item.$1
                                                              ? p.primary
                                                              : Colors
                                                                  .transparent,
                                                      width: 2.0,
                                                    ),
                                                  ),
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 6,
                                                    ),
                                                child: Text(
                                                  item.$2,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: ScholarTypography.sans(
                                                    color:
                                                        _modeIndex == item.$1
                                                            ? p.ink
                                                            : p.inkSecondary,
                                                    fontSize: 12.5,
                                                    fontWeight:
                                                        _modeIndex == item.$1
                                                            ? FontWeight.w600
                                                            : FontWeight.w400,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (studio.authError != null) ...[
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 14,
                                          ),
                                          child: ScholarSadPathBanner(
                                            kind: ScholarEdgeKind.authRejected,
                                            tag: '[CREDENTIALS · REJECTED]',
                                            message: studio.authError!,
                                            onDismiss: studio.clearError,
                                          ),
                                        ),
                                      ],
                                      if (_modeIndex == 0) ...[
                                        OutlinedButton.icon(
                                          key: const Key('btn_auth_entra'),
                                          onPressed:
                                              studio.isAuthenticating
                                                  ? null
                                                  : () =>
                                                      _enterWithEntra(studio),
                                          style: OutlinedButton.styleFrom(
                                            minimumSize: const Size.fromHeight(
                                              48,
                                            ),
                                            side: BorderSide(
                                              color: p.borderStrong,
                                              width: 1,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    ScholarTheme.radiusMd,
                                                  ),
                                            ),
                                          ),
                                          icon: Icon(
                                            Icons.verified_user_outlined,
                                            size: 16,
                                            color: p.supported,
                                          ),
                                          label: Text(
                                            'Sign in with Microsoft Entra ID',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: ScholarTypography.sans(
                                              color: p.ink,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Divider(
                                                color: p.border,
                                                height: 1,
                                              ),
                                            ),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                  ),
                                              child: Text(
                                                'or email',
                                                style: ScholarTypography.mono(
                                                  color: p.inkSecondary,
                                                  fontSize: 10.5,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Divider(
                                                color: p.border,
                                                height: 1,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                      ],
                                      if (_modeIndex == 2) ...[
                                        Text(
                                          'Device-only TLS header (X-SYNQRA-BYOK)',
                                          style: ScholarTypography.sans(
                                            color: p.ink,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Your API key remains in local device storage and is never persisted to PostgreSQL.',
                                          style: ScholarTypography.sans(
                                            color: p.inkSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        DropdownButtonFormField<ByokProviderId>(
                                          initialValue: _byokProvider,
                                          isExpanded: true,
                                          decoration: const InputDecoration(
                                            labelText: 'Model provider',
                                          ),
                                          items:
                                              ByokProviderId.values
                                                  .map(
                                                    (item) => DropdownMenuItem(
                                                      value: item,
                                                      child: Text(
                                                        '${item.label} (${item.defaultModel})',
                                                        maxLines: 1,
                                                        overflow:
                                                            TextOverflow
                                                                .ellipsis,
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                          onChanged: (val) {
                                            if (val != null) {
                                              setState(
                                                () => _byokProvider = val,
                                              );
                                            }
                                          },
                                        ),
                                        const SizedBox(height: 12),
                                        TextField(
                                          key: const Key('input_auth_byok_key'),
                                          controller: _byokKeyController,
                                          obscureText: true,
                                          enableSuggestions: false,
                                          autocorrect: false,
                                          decoration: const InputDecoration(
                                            labelText: 'Provider API key',
                                            hintText:
                                                'Paste AIza…, gsk_…, or sk-…',
                                          ),
                                          onSubmitted:
                                              (_) => _submitPrimaryAuth(studio),
                                        ),
                                      ] else ...[
                                        if (_modeIndex == 1) ...[
                                          TextField(
                                            key: const Key('input_auth_name'),
                                            controller: _nameController,
                                            autofillHints: const [
                                              AutofillHints.name,
                                            ],
                                            textInputAction:
                                                TextInputAction.next,
                                            decoration: const InputDecoration(
                                              labelText: 'Researcher name',
                                              hintText: 'Dr. Elena Rostova…',
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                        ],
                                        TextField(
                                          key: const Key('input_auth_email'),
                                          controller: _emailController,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          autofillHints: const [
                                            AutofillHints.email,
                                          ],
                                          autocorrect: false,
                                          textInputAction: TextInputAction.next,
                                          decoration: const InputDecoration(
                                            labelText:
                                                'Academic or personal email',
                                            hintText:
                                                'researcher@university.edu…',
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        TextField(
                                          key: const Key('input_auth_password'),
                                          controller: _passwordController,
                                          obscureText: _obscurePassword,
                                          autofillHints: [
                                            _modeIndex == 1
                                                ? AutofillHints.newPassword
                                                : AutofillHints.password,
                                          ],
                                          textInputAction: TextInputAction.done,
                                          onSubmitted:
                                              (_) => _submitPrimaryAuth(studio),
                                          decoration: InputDecoration(
                                            labelText: 'Password',
                                            hintText:
                                                'Enter password (paste supported)…',
                                            suffixIconConstraints:
                                                const BoxConstraints(
                                                  minWidth: 48,
                                                  minHeight: 48,
                                                ),
                                            suffixIcon: IconButton(
                                              constraints: const BoxConstraints(
                                                minWidth: 48,
                                                minHeight: 48,
                                              ),
                                              tooltip:
                                                  _obscurePassword
                                                      ? 'Show password'
                                                      : 'Hide password',
                                              onPressed: () {
                                                setState(() {
                                                  _obscurePassword =
                                                      !_obscurePassword;
                                                });
                                              },
                                              icon: Icon(
                                                _obscurePassword
                                                    ? Icons.visibility_outlined
                                                    : Icons
                                                        .visibility_off_outlined,
                                                size: 18,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 16),
                                      ScholarActionButton(
                                        key: const Key('btn_auth_submit'),
                                        expand: true,
                                        onPressed:
                                            studio.isAuthenticating
                                                ? null
                                                : () =>
                                                    _submitPrimaryAuth(studio),
                                        leading:
                                            studio.isAuthenticating
                                                ? ScholarLaserGlyph(
                                                  size: 16,
                                                  color: p.onPrimary,
                                                )
                                                : null,
                                        label:
                                            _modeIndex == 0
                                                ? 'Sign in to workspace'
                                                : (_modeIndex == 1
                                                    ? 'Create researcher account'
                                                    : 'Start device-key session'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: p.surfaceSubtle,
                          borderRadius: BorderRadius.circular(
                            ScholarTheme.radiusMd,
                          ),
                          border: Border.all(color: p.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                Text(
                                  '[Hybrid RRF]',
                                  style: ScholarTypography.mono(
                                    color: p.supported,
                                    fontSize: 11,
                                  ),
                                ),
                                Text(
                                  '[Page-level spans]',
                                  style: ScholarTypography.mono(
                                    color: p.provenance,
                                    fontSize: 11,
                                  ),
                                ),
                                Text(
                                  '[W3C OTel]',
                                  style: ScholarTypography.mono(
                                    color: p.inkSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '[\$0.00\u00A0stack] Azure\u00A0Container\u00A0Apps · Neon\u00A0pgvector · Cloudflare\u00A0R2 · Entra\u00A0ID\u00A0PKCE',
                              textAlign: TextAlign.left,
                              style: ScholarTypography.mono(
                                color: p.inkSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
            if (isMobile) {
              return Align(alignment: Alignment.topCenter, child: scrollView);
            }
            return Center(child: scrollView);
          },
        ),
      ),
    );
  }
}
