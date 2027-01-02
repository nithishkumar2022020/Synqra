import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/scholar_theme.dart';
import '../../providers/scholar_studio_provider.dart';
import '../../widgets/scholar_brand_motion.dart';
import 'grounded_chat_screen.dart';
import 'library_workspace_screen.dart';
import 'orchestrator_vault_screen.dart';
import 'research_studio_screen.dart';

class AdaptiveScholarShell extends StatefulWidget {
  final VoidCallback onSignedOut;

  const AdaptiveScholarShell({super.key, required this.onSignedOut});

  @override
  State<AdaptiveScholarShell> createState() => _AdaptiveScholarShellState();
}

class _AdaptiveScholarShellState extends State<AdaptiveScholarShell> {
  int _selectedIndex = 0;
  bool _didSetInitialTab = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didSetInitialTab) {
      _didSetInitialTab = true;
      final authMode = context.read<ScholarStudioProvider>().authMode;
      // Live Assistant / signed-in sessions open directly on Ask (Assistant & Search);
      // static Showcase keeps Tab 0 (Sources) for fixture walkthroughs and unit tests.
      _selectedIndex = authMode == 'showcase' ? 0 : 1;
    }
  }

  void _selectTab(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final studio = context.watch<ScholarStudioProvider>();

    final screens = <Widget>[
      LibraryWorkspaceScreen(onNavigateToAsk: () => _selectTab(1)),
      GroundedChatScreen(onOpenLibrary: () => _selectTab(0)),
      const ResearchStudioScreen(),
      OrchestratorVaultScreen(onSignedOut: widget.onSignedOut),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 640;
        final isExpandedDesktop = constraints.maxWidth >= 1180;
        final appBarHeight = math.max(
          52.0,
          MediaQuery.textScalerOf(context).scale(50.0),
        );

        return Scaffold(
          backgroundColor: p.canvas,
          appBar: PreferredSize(
            preferredSize: Size.fromHeight(appBarHeight),
            child: Container(
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(bottom: BorderSide(color: p.border, width: 1)),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 14 : 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const SynqraLogoMark(size: 20),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Synqra',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ScholarTypography.display(
                                  color: p.ink,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                            if (!isMobile) ...[
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  studio.activeWorkspace.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ScholarTypography.sans(
                                    color: p.inkSecondary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Center(
                        widthFactor: 1.0,
                        child: Semantics(
                          button: true,
                          excludeSemantics: true,
                          label:
                              'Open Orchestrator and BYOK status (${studio.backendOnline ? 'Live' : 'Showcase'}, ${studio.healthySlotCount} of ${studio.slots.length} healthy \$0 slots)',
                          onTap: () => _selectTab(3),
                          child: Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              key: const Key('header_slot_pulse_btn'),
                              borderRadius: BorderRadius.circular(
                                ScholarTheme.radiusSm,
                              ),
                              onTap: () => _selectTab(3),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                child: Center(
                                  widthFactor: 1.0,
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minHeight: 26,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.supportedSoft,
                                      borderRadius: BorderRadius.circular(
                                        ScholarTheme.radiusSm,
                                      ),
                                      border: Border.all(
                                        color: p.supported.withValues(
                                          alpha: 0.45,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Text(
                                          isMobile
                                              ? (studio.backendOnline &&
                                                      studio.authMode !=
                                                          'showcase'
                                                  ? '[Live · ${studio.healthySlotCount}/${studio.slots.length}]'
                                                  : '[\$0 · ${studio.healthySlotCount}/${studio.slots.length}]')
                                              : (studio.backendOnline
                                                  ? '[Live · ${studio.healthySlotCount}/${studio.slots.length} \$0]'
                                                  : '[Showcase · ${studio.healthySlotCount} \$0]'),
                                          style: ScholarTypography.mono(
                                            color: p.supported,
                                            fontSize: 11.5,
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
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        key: const Key('header_theme_toggle_btn'),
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
                          size: 19,
                          color: p.inkSecondary,
                        ),
                      ),
                      if (!isMobile) ...[
                        const SizedBox(width: 4),
                        Center(
                          widthFactor: 1.0,
                          child: Semantics(
                            button: true,
                            label:
                                'Open researcher session (${studio.userName})',
                            excludeSemantics: true,
                            onTap: () => _selectTab(3),
                            child: Material(
                              type: MaterialType.transparency,
                              child: InkWell(
                                key: const Key('header_operator_pill'),
                                borderRadius: BorderRadius.circular(
                                  ScholarTheme.radiusSm,
                                ),
                                onTap: () => _selectTab(3),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  child: Center(
                                    widthFactor: 1.0,
                                    child: Container(
                                      constraints: const BoxConstraints(
                                        minHeight: 26,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: p.surfaceSubtle,
                                        borderRadius: BorderRadius.circular(
                                          ScholarTheme.radiusSm,
                                        ),
                                        border: Border.all(color: p.border),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Text(
                                            '[${studio.userInitials}]',
                                            style: ScholarTypography.mono(
                                              color: p.primary,
                                              fontSize: 11,
                                              height: 1.15,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              maxWidth: 120,
                                            ),
                                            child: Text(
                                              studio.userName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: ScholarTypography.sans(
                                                color: p.ink,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                height: 1.15,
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
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          body: Column(
            children: [
              if (studio.errorBanner != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    isMobile ? 12 : 20,
                    8,
                    isMobile ? 12 : 20,
                    0,
                  ),
                  child: ScholarSadPathBanner(
                    kind: ScholarEdgeKind.networkOffline,
                    tag: '[NETWORK · NOTICE]',
                    message: studio.errorBanner!,
                    onDismiss: studio.clearError,
                  ),
                ),
              Expanded(
                child: Row(
                  children: [
                    if (!isMobile)
                      Container(
                        decoration: BoxDecoration(
                          color: p.surface,
                          border: Border(
                            right: BorderSide(color: p.border, width: 1),
                          ),
                        ),
                        child: NavigationRail(
                          extended: isExpandedDesktop,
                          minExtendedWidth: 188,
                          selectedIndex: _selectedIndex,
                          onDestinationSelected: _selectTab,
                          labelType:
                              isExpandedDesktop
                                  ? NavigationRailLabelType.none
                                  : NavigationRailLabelType.all,
                          destinations: const [
                            NavigationRailDestination(
                              icon: Icon(Icons.hub_outlined),
                              selectedIcon: Icon(Icons.hub),
                              label: Text('Sources'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.chat_bubble_outline),
                              selectedIcon: Icon(Icons.chat_bubble),
                              label: Text('Ask'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.fact_check_outlined),
                              selectedIcon: Icon(Icons.fact_check),
                              label: Text('Verify'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.lock_outline),
                              selectedIcon: Icon(Icons.lock),
                              label: Text('Keys'),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: IndexedStack(
                        index: _selectedIndex,
                        children: [
                          for (var i = 0; i < screens.length; i++)
                            TickerMode(
                              enabled: _selectedIndex == i,
                              child: RepaintBoundary(child: screens[i]),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar:
              isMobile
                  ? _ArchitecturalBottomTabBar(
                    key: const Key('scholar_bottom_nav'),
                    selectedIndex: _selectedIndex,
                    onSelect: _selectTab,
                  )
                  : null,
        );
      },
    );
  }
}

/// Architectural Ruled Bottom Tab Bar (1px top border, 2px active top rule, zero squircles).
class _ArchitecturalBottomTabBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _ArchitecturalBottomTabBar({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
  });

  static const _items =
      <({Key key, String label, IconData icon, IconData selectedIcon})>[
        (
          key: Key('nav_library'),
          label: 'Sources',
          icon: Icons.hub_outlined,
          selectedIcon: Icons.hub,
        ),
        (
          key: Key('nav_ask'),
          label: 'Ask',
          icon: Icons.chat_bubble_outline,
          selectedIcon: Icons.chat_bubble,
        ),
        (
          key: Key('nav_research'),
          label: 'Verify',
          icon: Icons.fact_check_outlined,
          selectedIcon: Icons.fact_check,
        ),
        (
          key: Key('nav_orchestrator'),
          label: 'Keys',
          icon: Icons.lock_outline,
          selectedIcon: Icons.lock,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: IntrinsicHeight(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: selectedIndex == i,
                      label: _items[i].label,
                      excludeSemantics: true,
                      onTap: () => onSelect(i),
                      child: InkWell(
                        key: _items[i].key,
                        onTap: () => onSelect(i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 6,
                            horizontal: 4,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color:
                                    selectedIndex == i
                                        ? p.supported
                                        : Colors.transparent,
                                width: 2.0,
                              ),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ExcludeSemantics(
                                child: Icon(
                                  selectedIndex == i
                                      ? _items[i].selectedIcon
                                      : _items[i].icon,
                                  size: 18,
                                  color:
                                      selectedIndex == i
                                          ? p.ink
                                          : p.inkSecondary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _items[i].label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ScholarTypography.sans(
                                  color:
                                      selectedIndex == i
                                          ? p.ink
                                          : p.inkSecondary,
                                  fontSize: 11.5,
                                  fontWeight:
                                      selectedIndex == i
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                ),
                              ),
                            ],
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
  }
}
