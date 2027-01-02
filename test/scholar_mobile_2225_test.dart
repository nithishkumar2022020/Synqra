import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_flutter_proj_dq/core/services/otel_telemetry_service.dart';
import 'package:my_flutter_proj_dq/core/theme/app_theme.dart';
import 'package:my_flutter_proj_dq/core/theme/scholar_theme.dart';
import 'package:my_flutter_proj_dq/data/services/scholar_showcase_fixtures.dart';
import 'package:my_flutter_proj_dq/data/services/synqra_scholar_api_client.dart';
import 'package:my_flutter_proj_dq/presentation/providers/scholar_studio_provider.dart';
import 'package:my_flutter_proj_dq/presentation/screens/scholar/adaptive_scholar_shell.dart';
import 'package:my_flutter_proj_dq/presentation/screens/scholar/research_studio_screen.dart';
import 'package:my_flutter_proj_dq/presentation/screens/scholar/scholar_auth_screen.dart';
import 'package:my_flutter_proj_dq/presentation/widgets/scholar_infographics.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

String get _kArtifactDir {
  const localDir =
      '/Users/nithishkumarreddy/.gemini/antigravity/brain/eb62a27b-9c55-4f5e-87fd-82bf61e62ba9';
  if (Directory('/Users/nithishkumarreddy/.gemini/antigravity').existsSync()) {
    return localDir;
  }
  return '${Directory.systemTemp.path}/synqra_scholar_screenshots';
}

const Set<int> _kBannedTailwindBlues = <int>{
  0xFF2563EB,
  0xFF3B82F6,
  0xFF1D4ED8,
};

double wcagContrastRatio(Color foreground, Color background) {
  final l1 = foreground.computeLuminance();
  final l2 = background.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

List<({String name, Color color})> paletteNamedColors(ScholarPalette p) => [
  (name: 'canvas', color: p.canvas),
  (name: 'surface', color: p.surface),
  (name: 'surfaceSubtle', color: p.surfaceSubtle),
  (name: 'ink', color: p.ink),
  (name: 'inkSecondary', color: p.inkSecondary),
  (name: 'border', color: p.border),
  (name: 'borderStrong', color: p.borderStrong),
  (name: 'primary', color: p.primary),
  (name: 'primarySoft', color: p.primarySoft),
  (name: 'ctaTop', color: p.ctaTop),
  (name: 'ctaBottom', color: p.ctaBottom),
  (name: 'ctaBorder', color: p.ctaBorder),
  (name: 'onPrimary', color: p.onPrimary),
  (name: 'provenance', color: p.provenance),
  (name: 'provenanceSoft', color: p.provenanceSoft),
  (name: 'supported', color: p.supported),
  (name: 'supportedSoft', color: p.supportedSoft),
  (name: 'partial', color: p.partial),
  (name: 'partialSoft', color: p.partialSoft),
  (name: 'contradicted', color: p.contradicted),
  (name: 'contradictedSoft', color: p.contradictedSoft),
];

Widget buildScholar2225Harness({
  bool startSignedIn = false,
  double textScale = 1.0,
  GlobalKey? repaintBoundaryKey,
}) {
  final otel = OtelTelemetryService();
  final offlineClient = MockClient(
    (_) async => http.Response('{"status":"offline"}', 503),
  );
  final api = SynqraScholarApiClient(client: offlineClient, otel: otel);
  final studio = ScholarStudioProvider(
    api: api,
    otel: otel,
    startSignedIn: startSignedIn,
  );

  final app = MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: otel),
      ChangeNotifierProvider.value(value: studio),
    ],
    child: Consumer<ScholarStudioProvider>(
      builder: (context, prov, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          scrollBehavior: const SynqraScrollBehavior(),
          theme: ScholarTheme.build(isDark: false),
          darkTheme: ScholarTheme.build(isDark: true),
          themeMode: prov.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            );
          },
          home:
              prov.isSignedIn
                  ? AdaptiveScholarShell(onSignedOut: () {})
                  : ScholarAuthScreen(onAuthenticated: () {}),
        );
      },
    ),
  );

  if (repaintBoundaryKey != null) {
    return RepaintBoundary(key: repaintBoundaryKey, child: app);
  }
  return app;
}

Future<void> _selectTabOnViewport(
  WidgetTester tester, {
  required int index,
  required bool isMobile,
}) async {
  const mobileKeys = <Key>[
    Key('nav_library'),
    Key('nav_ask'),
    Key('nav_research'),
    Key('nav_orchestrator'),
  ];
  if (isMobile) {
    await tester.tap(find.byKey(mobileKeys[index]));
  } else {
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    rail.onDestinationSelected?.call(index);
  }
  await tester.pumpAndSettle();
}

Future<void> _ensureGraphicBuiltInActiveTab(
  WidgetTester tester,
  Key graphicKey,
) async {
  final target = find.byKey(graphicKey);
  if (target.evaluate().isNotEmpty) return;

  final listViews = find.byType(ListView);
  final scrollables =
      listViews.evaluate().isNotEmpty
          ? find.descendant(
            of: listViews.first,
            matching: find.byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            ),
          )
          : find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          );
  if (scrollables.evaluate().isEmpty) return;

  final state = tester.state<ScrollableState>(scrollables.first);
  final pos = state.position;
  for (var offset = 0.0; offset <= pos.maxScrollExtent + 600; offset += 420) {
    pos.jumpTo(offset.clamp(0.0, pos.maxScrollExtent));
    await tester.pump();
    if (target.evaluate().isNotEmpty) {
      await tester.pumpAndSettle();
      return;
    }
    if (offset >= pos.maxScrollExtent) break;
  }
  await tester.pumpAndSettle();
}

Future<void> _verifyZeroOverflowAcrossShell({
  required WidgetTester tester,
  required Size size,
  required double scale,
  required String label,
}) async {
  final overflowErrors = <FlutterErrorDetails>[];
  final prevOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    overflowErrors.add(details);
    prevOnError?.call(details);
  };

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    FlutterError.onError = prevOnError;
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final isMobile = size.width < 640;

  await tester.pumpWidget(
    buildScholar2225Harness(startSignedIn: false, textScale: scale),
  );
  await tester.pumpAndSettle();

  expect(find.byType(ScholarAuthScreen), findsOneWidget);

  // Exercise all 3 auth mode tabs (Sign in / Register / Device key)
  for (final tabLabel in const <String>['Register', 'Device key', 'Sign in']) {
    final modeTab = find.text(tabLabel);
    if (modeTab.evaluate().isNotEmpty) {
      await tester.ensureVisible(modeTab.first);
      await tester.tap(modeTab.first);
      await tester.pumpAndSettle();
    }
  }

  // Enter showcase workspace
  final showcaseBtn = find.byKey(const Key('btn_enter_showcase'));
  await tester.ensureVisible(showcaseBtn);
  await tester.tap(showcaseBtn);
  await tester.pumpAndSettle();

  expect(find.byType(AdaptiveScholarShell), findsOneWidget);
  if (isMobile) {
    expect(find.byKey(const Key('scholar_bottom_nav')), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  } else {
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byKey(const Key('scholar_bottom_nav')), findsNothing);
  }

  const expectedGraphics = <Key>[
    Key('graphic_literature_constellation'),
    Key('graphic_provenance_map'),
    Key('graphic_evidence_butterfly'),
    Key('graphic_dual_custody_split'),
  ];

  // Verify all 4 tabs in Obsidian Dark
  for (var tab = 0; tab < 4; tab++) {
    await _selectTabOnViewport(tester, index: tab, isMobile: isMobile);
    await _ensureGraphicBuiltInActiveTab(tester, expectedGraphics[tab]);
    expect(find.byKey(expectedGraphics[tab]), findsOneWidget);
  }

  // Switch to Archival Vellum Light and re-verify all 4 tabs
  await tester.tap(find.byKey(const Key('header_theme_toggle_btn')));
  await tester.pumpAndSettle();
  for (var tab = 0; tab < 4; tab++) {
    await _selectTabOnViewport(tester, index: tab, isMobile: isMobile);
    await _ensureGraphicBuiltInActiveTab(tester, expectedGraphics[tab]);
    expect(find.byKey(expectedGraphics[tab]), findsOneWidget);
  }

  expect(
    overflowErrors,
    isEmpty,
    reason:
        'Unexpected FlutterError / RenderFlex overflow on $label @ ${scale}x',
  );
}

Future<void> _loadReadableFontsForScreenshots() async {
  final serifFamilies =
      <String>{
        'Iowan Old Style',
        'Palatino',
        'Noto Serif',
        'Georgia',
        for (final w in const <FontWeight>[
          FontWeight.w400,
          FontWeight.w500,
          FontWeight.w600,
          FontWeight.w700,
        ])
          if (GoogleFonts.newsreader(fontWeight: w).fontFamily != null)
            GoogleFonts.newsreader(fontWeight: w).fontFamily!,
      }.toList();

  final monoFamilies =
      <String>{
        'SF Mono',
        'Menlo',
        'monospace',
        for (final w in const <FontWeight>[
          FontWeight.w400,
          FontWeight.w500,
          FontWeight.w600,
          FontWeight.w700,
        ])
          if (GoogleFonts.jetBrainsMono(fontWeight: w).fontFamily != null)
            GoogleFonts.jetBrainsMono(fontWeight: w).fontFamily!,
      }.toList();

  final fontGroups = <({List<String> families, List<String> paths})>[
    (
      families: serifFamilies,
      paths: <String>[
        '/System/Library/Fonts/Supplemental/Georgia.ttf',
        '/System/Library/Fonts/Supplemental/Times New Roman.ttf',
      ],
    ),
    (
      families: <String>['Helvetica Neue', '-apple-system'],
      paths: <String>[
        '/System/Library/Fonts/SFNS.ttf',
        '/System/Library/Fonts/Supplemental/Arial.ttf',
      ],
    ),
    (
      families: monoFamilies,
      paths: <String>[
        '/System/Library/Fonts/Monaco.ttf',
        '/System/Library/Fonts/SFNSMono.ttf',
        '/System/Library/Fonts/Supplemental/Andale Mono.ttf',
        '/System/Library/Fonts/Supplemental/Courier New.ttf',
      ],
    ),
    (
      families: <String>['MaterialIcons'],
      paths: <String>[
        '/Users/nithishkumarreddy/Development/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ],
    ),
  ];

  for (final group in fontGroups) {
    Uint8List? loadedBytes;
    for (final path in group.paths) {
      try {
        final file = File(path);
        if (!await file.exists()) continue;
        loadedBytes = await file.readAsBytes();
        if (loadedBytes.isNotEmpty) break;
      } catch (_) {}
    }
    if (loadedBytes == null) continue;
    for (final family in group.families) {
      try {
        final loader = FontLoader(family)
          ..addFont(Future<ByteData>.value(ByteData.sublistView(loadedBytes)));
        await loader.load();
      } catch (_) {}
    }
  }
}

Future<File> _captureBoundaryPng({
  required WidgetTester tester,
  required GlobalKey boundaryKey,
  required String filename,
}) async {
  await tester.pumpAndSettle();
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;

  File? savedFile;
  await tester.runAsync(() async {
    final dir = Directory(_kArtifactDir);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final ui.Image image = await boundary.toImage(pixelRatio: 2.0);
    final ByteData? byteData = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    image.dispose();
    expect(byteData, isNotNull, reason: 'PNG encoding failed for $filename');
    final bytes = byteData!.buffer.asUint8List();
    expect(
      bytes.length,
      greaterThan(1024),
      reason: 'Captured PNG $filename was unexpectedly empty',
    );
    final outFile = File('${dir.path}/$filename');
    await outFile.writeAsBytes(bytes, flush: true);
    savedFile = outFile;
  });

  return savedFile!;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('1. Strict Theme, Anti-Slop Color Ban & WCAG AA / 1.4.11 Contrast Audit', () {
    test(
      'ScholarPalette.dark and ScholarPalette.light contain zero banned Tailwind blues, pass WCAG AA >= 4.5:1 text and >= 3.0:1 borderStrong',
      () {
        for (final entry in <({String mode, ScholarPalette palette})>[
          (mode: 'Obsidian Dark', palette: ScholarPalette.dark),
          (mode: 'Archival Vellum Light', palette: ScholarPalette.light),
        ]) {
          final p = entry.palette;
          for (final token in paletteNamedColors(p)) {
            final argb = token.color.toARGB32();
            expect(
              _kBannedTailwindBlues.contains(argb),
              isFalse,
              reason:
                  '${entry.mode} token "${token.name}" used banned blue 0x${argb.toRadixString(16).toUpperCase()}',
            );
          }

          final theme = ScholarTheme.build(
            isDark: entry.mode == 'Obsidian Dark',
          );
          final schemeColors = <Color>[
            theme.colorScheme.primary,
            theme.colorScheme.onPrimary,
            theme.colorScheme.secondary,
            theme.colorScheme.surface,
            theme.colorScheme.onSurface,
            theme.colorScheme.error,
          ];
          for (final c in schemeColors) {
            expect(
              _kBannedTailwindBlues.contains(c.toARGB32()),
              isFalse,
              reason: '${entry.mode} ColorScheme leaked banned Tailwind blue',
            );
          }

          final inkOnSurface = wcagContrastRatio(p.ink, p.surface);
          final inkOnCanvas = wcagContrastRatio(p.ink, p.canvas);
          final secondaryOnSurface = wcagContrastRatio(
            p.inkSecondary,
            p.surface,
          );
          final ctaBottomContrast = wcagContrastRatio(p.onPrimary, p.ctaBottom);
          final ctaTopContrast = wcagContrastRatio(p.onPrimary, p.ctaTop);
          final borderStrongOnSurface = wcagContrastRatio(
            p.borderStrong,
            p.surface,
          );
          final borderStrongOnCanvas = wcagContrastRatio(
            p.borderStrong,
            p.canvas,
          );

          expect(
            inkOnSurface,
            greaterThanOrEqualTo(4.5),
            reason: '${entry.mode} ink/surface failed WCAG AA ($inkOnSurface)',
          );
          expect(
            inkOnCanvas,
            greaterThanOrEqualTo(4.5),
            reason: '${entry.mode} ink/canvas failed WCAG AA ($inkOnCanvas)',
          );
          expect(
            secondaryOnSurface,
            greaterThanOrEqualTo(4.5),
            reason:
                '${entry.mode} inkSecondary/surface failed WCAG AA ($secondaryOnSurface)',
          );
          expect(
            ctaBottomContrast,
            greaterThanOrEqualTo(4.5),
            reason:
                '${entry.mode} onPrimary/ctaBottom failed WCAG AA ($ctaBottomContrast)',
          );
          expect(
            ctaTopContrast,
            greaterThanOrEqualTo(4.5),
            reason:
                '${entry.mode} onPrimary/ctaTop failed WCAG AA ($ctaTopContrast)',
          );
          expect(
            borderStrongOnSurface,
            greaterThanOrEqualTo(3.0),
            reason:
                '${entry.mode} borderStrong/surface failed WCAG 1.4.11 >= 3:1 ($borderStrongOnSurface)',
          );
          expect(
            borderStrongOnCanvas,
            greaterThanOrEqualTo(3.0),
            reason:
                '${entry.mode} borderStrong/canvas failed WCAG 1.4.11 >= 3:1 ($borderStrongOnCanvas)',
          );
        }

        // Architectural geometry & editorial display discipline
        expect(ScholarTheme.radiusSm, lessThanOrEqualTo(6.0));
        expect(ScholarTheme.radiusMd, lessThanOrEqualTo(6.0));
        expect(ScholarTheme.radiusLg, lessThanOrEqualTo(6.0));
        expect(
          ScholarTypography.display(
            color: ScholarPalette.dark.ink,
            fontWeight: FontWeight.w700,
          ).fontWeight,
          equals(FontWeight.w400),
        );
      },
    );

    testWidgets(
      'ScholarActionButton enforces >= 48dp touch height and ZeroCostPoolLedgerGraphic renders cleanly',
      (tester) async {
        var tapCount = 0;
        for (final isDark in <bool>[true, false]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: ScholarTheme.build(isDark: isDark),
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ScholarActionButton(
                        key: const Key('test_cta_enabled'),
                        icon: Icons.check,
                        label: 'Verify provenance',
                        onPressed: () => tapCount++,
                      ),
                      const SizedBox(height: 12),
                      const ScholarActionButton(
                        key: Key('test_cta_disabled'),
                        label: 'Disabled action',
                        onPressed: null,
                      ),
                      const SizedBox(height: 16),
                      ZeroCostPoolLedgerGraphic(
                        slots: ScholarShowcaseFixtures.showcaseSlots,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final enabledFinder = find.byKey(const Key('test_cta_enabled'));
          final disabledFinder = find.byKey(const Key('test_cta_disabled'));
          expect(enabledFinder, findsOneWidget);
          expect(disabledFinder, findsOneWidget);
          expect(
            tester.getSize(enabledFinder).height,
            greaterThanOrEqualTo(48.0),
          );
          expect(
            tester.getSize(disabledFinder).height,
            greaterThanOrEqualTo(48.0),
          );
          expect(
            find.byKey(const Key('graphic_zero_cost_pool_ledger')),
            findsOneWidget,
          );

          final before = tapCount;
          await tester.tap(enabledFinder);
          await tester.pump();
          expect(tapCount, equals(before + 1));

          await tester.tap(disabledFinder);
          await tester.pump();
          expect(tapCount, equals(before + 1));
        }
      },
    );
  });

  group('2. Multi-Viewport & Dynamic Type Zero-Overflow Matrix', () {
    const viewports = <({String label, Size size})>[
      (label: '320x640 compact phone', size: Size(320, 640)),
      (label: '375x812 iPhone', size: Size(375, 812)),
      (label: '412x915 Pixel', size: Size(412, 915)),
      (label: '448x997 Pixel 9 Pro XL / Pixel 8 Pro', size: Size(448, 997)),
      (label: '1440x900 desktop split', size: Size(1440, 900)),
    ];

    for (final vp in viewports) {
      for (final scale in <double>[1.0, 1.2]) {
        testWidgets(
          '${vp.label} @ ${scale}x text scale: Auth + Sources, Ask, Verify, Keys render with zero overflow',
          (tester) async {
            await _verifyZeroOverflowAcrossShell(
              tester: tester,
              size: vp.size,
              scale: scale,
              label: vp.label,
            );
          },
        );
      }
    }

    testWidgets(
      '360x780 Android phone @ 1.6x Dynamic Type text scale: Auth + all 4 tabs render with zero overflow',
      (tester) async {
        await _verifyZeroOverflowAcrossShell(
          tester: tester,
          size: const Size(360, 780),
          scale: 1.6,
          label: '360x780 Dynamic Type',
        );
      },
    );
  });

  group('3. Interactive 2-2-2-5 Infographic & Review Gate Flows', () {
    testWidgets(
      'LiteratureConstellationGraphic filters repository clusters (OpenAlex, arXiv, PubMed, Local PDFs)',
      (tester) async {
        tester.view.physicalSize = const Size(412, 2800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildScholar2225Harness(startSignedIn: true));
        await tester.pumpAndSettle();

        final constellation = find.byKey(
          const Key('graphic_literature_constellation'),
        );
        expect(constellation, findsOneWidget);

        const natureCard = Key('source_card_src-nature-qec-2024');
        const arxivCard = Key('source_card_src-arxiv-neural-decoder');
        const prxCard = Key('source_card_src-prx-burst-mitigation');

        // Default 'all': all 3 showcase sources visible
        expect(find.byKey(natureCard), findsOneWidget);
        expect(find.byKey(arxivCard), findsOneWidget);
        expect(find.byKey(prxCard), findsOneWidget);

        // Tap OpenAlex node -> only OpenAlex source matches
        await tester.tap(
          find.descendant(of: constellation, matching: find.text('OpenAlex')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(natureCard), findsOneWidget);
        expect(find.byKey(arxivCard), findsNothing);
        expect(find.byKey(prxCard), findsNothing);

        // Tap arXiv node -> only arXiv source matches
        await tester.tap(
          find.descendant(of: constellation, matching: find.text('arXiv')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(natureCard), findsNothing);
        expect(find.byKey(arxivCard), findsOneWidget);
        expect(find.byKey(prxCard), findsNothing);

        // Tap PubMed node -> 0 showcase sources match PubMed
        await tester.tap(
          find.descendant(of: constellation, matching: find.text('PubMed')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(natureCard), findsNothing);
        expect(find.byKey(arxivCard), findsNothing);
        expect(find.byKey(prxCard), findsNothing);

        // Tap Local PDFs node -> only uploaded_pdf source matches
        await tester.tap(
          find.descendant(of: constellation, matching: find.text('Local PDFs')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(natureCard), findsOneWidget);
        expect(find.byKey(arxivCard), findsNothing);
        expect(find.byKey(prxCard), findsNothing);

        // Tap Local PDFs again -> resets filter to all 3 sources
        await tester.tap(
          find.descendant(of: constellation, matching: find.text('Local PDFs')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(natureCard), findsOneWidget);
        expect(find.byKey(arxivCard), findsOneWidget);
        expect(find.byKey(prxCard), findsOneWidget);
      },
    );

    testWidgets(
      'ProvenanceMapGraphic, DivergingEvidenceButterflyGraphic, Review Gate lock icon, and DualCustodyPrivacySplit respond cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(412, 3400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildScholar2225Harness(startSignedIn: true));
        await tester.pumpAndSettle();

        final shellCtx = tester.element(find.byType(AdaptiveScholarShell));
        final studio = Provider.of<ScholarStudioProvider>(
          shellCtx,
          listen: false,
        );

        // 1. Ask Tab -> ProvenanceMapGraphic claim & PDF specimen node taps
        await _selectTabOnViewport(tester, index: 1, isMobile: true);
        final provMap = find.byKey(const Key('graphic_provenance_map'));
        expect(provMap, findsOneWidget);

        await tester.tap(
          find
              .descendant(of: provMap, matching: find.textContaining('1.1'))
              .first,
        );
        await tester.pumpAndSettle();
        expect(studio.selectedCitation?.index, equals(2));
        expect(
          find.byKey(const Key('sheet_citation_evidence')),
          findsOneWidget,
        );

        Navigator.of(
          tester.element(find.byKey(const Key('sheet_citation_evidence'))),
        ).pop();
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('sheet_citation_evidence')), findsNothing);

        await tester.tap(
          find
              .descendant(of: provMap, matching: find.textContaining('Nature'))
              .first,
        );
        await tester.pumpAndSettle();
        expect(studio.selectedCitation?.index, equals(1));
        expect(
          find.byKey(const Key('sheet_citation_evidence')),
          findsOneWidget,
        );

        Navigator.of(
          tester.element(find.byKey(const Key('sheet_citation_evidence'))),
        ).pop();
        await tester.pumpAndSettle();

        // 2. Verify Tab -> DivergingEvidenceButterflyGraphic + Approve Draft lock_open_outlined transition
        await _selectTabOnViewport(tester, index: 2, isMobile: true);
        final butterfly = find.byKey(const Key('graphic_evidence_butterfly'));
        expect(butterfly, findsOneWidget);
        await tester.ensureVisible(butterfly);
        await tester.pumpAndSettle();

        await tester.tap(
          find
              .descendant(
                of: butterfly,
                matching: find.textContaining('Real-Time Neural'),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: butterfly,
            matching: find.textContaining('Real-Time Neural'),
          ),
          findsAtLeastNWidgets(2),
        );

        await tester.tap(
          find
              .descendant(
                of: butterfly,
                matching: find.textContaining('Correlated Quasiparticle'),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: butterfly,
            matching: find.textContaining('Correlated Quasiparticle'),
          ),
          findsAtLeastNWidgets(2),
        );

        // Verify Review Gate banner switches from Icons.lock_outline -> Icons.lock_open_outlined upon approval
        final approveBtn = find.byKey(const Key('btn_approve_draft'));
        if (approveBtn.evaluate().isEmpty) {
          final studioScroll = find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          );
          await tester.scrollUntilVisible(
            approveBtn,
            300,
            scrollable: studioScroll.first,
            maxScrolls: 30,
          );
          await tester.pumpAndSettle();
        }
        final studioScreen = find.byType(ResearchStudioScreen);
        expect(
          find.descendant(
            of: studioScreen,
            matching: find.byIcon(Icons.lock_outline),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: studioScreen,
            matching: find.byIcon(Icons.lock_open_outlined),
          ),
          findsNothing,
        );

        await tester.ensureVisible(approveBtn);
        await tester.tap(approveBtn);
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: studioScreen,
            matching: find.byIcon(Icons.lock_open_outlined),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: studioScreen,
            matching: find.byIcon(Icons.lock_outline),
          ),
          findsNothing,
        );
        expect(find.text('Draft approved'), findsOneWidget);

        // 3. Keys Tab -> DualCustodyPrivacySplit toggle between Device-only key and Encrypted vault
        await _selectTabOnViewport(tester, index: 3, isMobile: true);
        final custodySplit = find.byKey(
          const Key('graphic_dual_custody_split'),
        );
        expect(custodySplit, findsOneWidget);
        await tester.ensureVisible(custodySplit);
        await tester.pumpAndSettle();

        final deviceTile = find.descendant(
          of: custodySplit,
          matching: find.text('Device-only key'),
        );
        final vaultTile = find.descendant(
          of: custodySplit,
          matching: find.text('Encrypted vault'),
        );
        expect(deviceTile, findsOneWidget);
        expect(vaultTile, findsOneWidget);

        // Tap Encrypted vault -> Semantics selected flips to Encrypted vault
        await tester.tap(vaultTile);
        await tester.pumpAndSettle();
        final vaultSemanticsWidget = tester.widget<Semantics>(
          find
              .ancestor(
                of: vaultTile,
                matching: find.byWidgetPredicate(
                  (w) => w is Semantics && w.properties.button == true,
                ),
              )
              .first,
        );
        expect(vaultSemanticsWidget.properties.selected, isTrue);

        // Tap Device-only key -> toggles back to local TLS header mode
        await tester.tap(deviceTile);
        await tester.pumpAndSettle();
        final deviceSemanticsWidget = tester.widget<Semantics>(
          find
              .ancestor(
                of: deviceTile,
                matching: find.byWidgetPredicate(
                  (w) => w is Semantics && w.properties.button == true,
                ),
              )
              .first,
        );
        expect(deviceSemanticsWidget.properties.selected, isTrue);
      },
    );
  });

  group('4. Timeline Screenshot Capture (375x812 Dark & Light PNGs)', () {
    testWidgets(
      'Captures all 4 mobile 2-2-2-5 screens in Obsidian Dark and Archival Vellum Light at 2.0x pixelRatio',
      (tester) async {
        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.runAsync(_loadReadableFontsForScreenshots);

        final boundaryKey = GlobalKey();
        await tester.pumpWidget(
          buildScholar2225Harness(
            startSignedIn: true,
            repaintBoundaryKey: boundaryKey,
          ),
        );
        await tester.pumpAndSettle();

        Future<void> frameInfographicForTab(int tabIndex) async {
          await _selectTabOnViewport(tester, index: tabIndex, isMobile: true);
          if (tabIndex == 0) {
            final constellation = find.byKey(
              const Key('graphic_literature_constellation'),
            );
            if (constellation.evaluate().isNotEmpty) {
              await Scrollable.ensureVisible(
                tester.element(constellation),
                alignment: 0.35,
              );
              await tester.pumpAndSettle();
            }
          } else if (tabIndex == 2) {
            await _ensureGraphicBuiltInActiveTab(
              tester,
              const Key('graphic_evidence_butterfly'),
            );
            final butterfly = find.byKey(
              const Key('graphic_evidence_butterfly'),
            );
            if (butterfly.evaluate().isNotEmpty) {
              await Scrollable.ensureVisible(
                tester.element(butterfly),
                alignment: 0.06,
              );
              await tester.pumpAndSettle();
            }
          }
        }

        const darkFiles = <String>[
          'mobile_01_sources_obsidian_dark.png',
          'mobile_02_ask_obsidian_dark.png',
          'mobile_03_verify_obsidian_dark.png',
          'mobile_04_keys_obsidian_dark.png',
        ];
        for (var i = 0; i < 4; i++) {
          await frameInfographicForTab(i);
          final out = await _captureBoundaryPng(
            tester: tester,
            boundaryKey: boundaryKey,
            filename: darkFiles[i],
          );
          expect(out.existsSync(), isTrue);
        }

        // Toggle to Archival Vellum Light surface
        await tester.tap(find.byKey(const Key('header_theme_toggle_btn')));
        await tester.pumpAndSettle();

        const lightFiles = <String>[
          'mobile_05_sources_vellum_light.png',
          'mobile_06_ask_vellum_light.png',
          'mobile_07_verify_vellum_light.png',
          'mobile_08_keys_vellum_light.png',
        ];
        for (var i = 0; i < 4; i++) {
          await frameInfographicForTab(i);
          final out = await _captureBoundaryPng(
            tester: tester,
            boundaryKey: boundaryKey,
            filename: lightFiles[i],
          );
          expect(out.existsSync(), isTrue);
        }
      },
    );
  });
}
