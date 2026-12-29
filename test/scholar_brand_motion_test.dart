import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_flutter_proj_dq/core/theme/scholar_theme.dart';
import 'package:my_flutter_proj_dq/presentation/widgets/scholar_brand_motion.dart';

String get _artifactDir {
  const localDir =
      '/Users/nithishkumarreddy/.gemini/antigravity/brain/2158fda2-72ee-415b-a5a6-de84384d9736';
  if (Directory(localDir).existsSync()) {
    return localDir;
  }
  final tmp = Directory('${Directory.systemTemp.path}/synqra_brand_motion');
  if (!tmp.existsSync()) tmp.createSync(recursive: true);
  return tmp.path;
}

Future<void> _loadFonts() async {
  final serif = <String>{
    'Iowan Old Style',
    'Palatino',
    'Noto Serif',
    'Georgia',
    for (final w in const [
      FontWeight.w400,
      FontWeight.w500,
      FontWeight.w600,
      FontWeight.w700,
    ])
      if (GoogleFonts.newsreader(fontWeight: w).fontFamily != null)
        GoogleFonts.newsreader(fontWeight: w).fontFamily!,
  };
  final mono = <String>{
    'SF Mono',
    'Menlo',
    'monospace',
    for (final w in const [
      FontWeight.w400,
      FontWeight.w500,
      FontWeight.w600,
      FontWeight.w700,
    ])
      if (GoogleFonts.jetBrainsMono(fontWeight: w).fontFamily != null)
        GoogleFonts.jetBrainsMono(fontWeight: w).fontFamily!,
  };
  Future<void> loadGroup(Iterable<String> fams, String path) async {
    final f = File(path);
    if (!f.existsSync()) return;
    final bytes = await f.readAsBytes();
    for (final fam in fams) {
      final l = FontLoader(fam)
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await l.load();
    }
  }

  await loadGroup(serif, '/System/Library/Fonts/Supplemental/Georgia.ttf');
  await loadGroup([
    'Helvetica Neue',
    '-apple-system',
  ], '/System/Library/Fonts/SFNS.ttf');
  await loadGroup(mono, '/System/Library/Fonts/SFNSMono.ttf');
  await loadGroup(
    ['MaterialIcons'],
    '/Users/nithishkumarreddy/Development/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
}

Future<void> _saveRepaintPng(
  WidgetTester tester,
  GlobalKey key,
  String filename,
) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final img = await boundary.toImage(pixelRatio: 2.0);
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    File(
      '$_artifactDir/$filename',
    ).writeAsBytesSync(bd!.buffer.asUint8List(), flush: true);
  });
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'Generates 1024x1024 SYNQRA launcher_icon, adaptive_foreground, and adaptive_monochrome PNGs',
    (tester) async {
      await tester.runAsync(() async {
        await generateSynqraLauncherPngs('assets/image');
      });

      for (final file in const [
        'assets/image/launcher_icon.png',
        'assets/image/adaptive_foreground.png',
        'assets/image/adaptive_monochrome.png',
      ]) {
        final f = File(file);
        expect(f.existsSync(), isTrue, reason: 'Missing generated icon $file');
        expect(f.lengthSync(), greaterThan(2048));
      }

      // Copy launcher_icon.png to artifact dir for visual inspection
      File(
        'assets/image/launcher_icon.png',
      ).copySync('$_artifactDir/synqra_logo_1024.png');
    },
  );

  testWidgets(
    'ScholarBootOverlay plays 3-stage calibration choreography, supports Skip & replay(), and captures boot frame',
    (tester) async {
      tester.view.physicalSize = const Size(448, 997);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.runAsync(_loadFonts);
      final key = GlobalKey();

      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ScholarTheme.build(isDark: true),
            home: const ScholarBootOverlay(
              isAppInitialized: true,
              forcePlayInTests: true,
              child: Scaffold(body: Center(child: Text('STUDIO_HOME_READY'))),
            ),
          ),
        ),
      );

      // Stage 1 (t = 0.20)
      await tester.pump(const Duration(milliseconds: 310));
      expect(find.byKey(const Key('scholar_boot_overlay')), findsOneWidget);
      expect(find.textContaining('[01/03]'), findsOneWidget);

      // Stage 2 (t = 0.58) -> capture canonical mid-boot calibration frame
      await tester.pump(const Duration(milliseconds: 590));
      expect(find.textContaining('[02/03]'), findsOneWidget);
      await _saveRepaintPng(tester, key, 'synqra_bootup_sequence.png');

      // Stage 3 (t = 0.80)
      await tester.pump(const Duration(milliseconds: 340));
      expect(find.textContaining('[03/03]'), findsOneWidget);

      // Complete sequence -> overlay auto-dismisses cleanly
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byKey(const Key('scholar_boot_overlay')), findsNothing);
      expect(find.text('STUDIO_HOME_READY'), findsOneWidget);

      // Replay brings boot overlay back, and Skip dismisses immediately
      ScholarBootOverlay.replay();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const Key('scholar_boot_overlay')), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_skip_boot')));
      await tester.pump();
      expect(find.byKey(const Key('scholar_boot_overlay')), findsNothing);
    },
  );

  testWidgets(
    'All 4 loading stages and all 10 sad-path & edge-case animations tick cleanly with zero overflow',
    (tester) async {
      tester.view.physicalSize = const Size(448, 1280);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.runAsync(_loadFonts);
      final key = GlobalKey();

      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ScholarMotionScope(
            forceAnimate: true,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ScholarTheme.build(isDark: true),
              home: Scaffold(
                backgroundColor: ScholarPalette.dark.canvas,
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: const [
                          SynqraLogoMark(size: 32),
                          SizedBox(width: 12),
                          ScholarLaserGlyph(size: 20),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const ScholarLoadingStageCard(
                        variant: ScholarLoadingVariant.pdfScan,
                        title: 'Extracting PDF spans & visual figures',
                        subtitle: 'Parsing equations, plots, and offsets…',
                        badge: '[OCR · RRF]',
                      ),
                      const SizedBox(height: 8),
                      const ScholarLoadingStageCard(
                        variant: ScholarLoadingVariant.constellationRadar,
                        title: 'Scanning federated scholarly indices',
                        subtitle: 'Querying OpenAlex, Crossref, and arXiv…',
                        badge: '[RADAR · LIVE]',
                      ),
                      const SizedBox(height: 8),
                      const ScholarLoadingStageCard(
                        variant: ScholarLoadingVariant.provenanceStream,
                        title: 'Retrieving & verifying indexed evidence spans',
                        subtitle: 'Aligning hybrid RRF passages to pages…',
                        badge: '[SSE · LIVE]',
                      ),
                      const SizedBox(height: 8),
                      const ScholarLoadingStageCard(
                        variant: ScholarLoadingVariant.synthesisPipeline,
                        title: 'Executing bounded multi-agent synthesis',
                        subtitle: 'Decomposing, retrieving, and auditing…',
                        badge: '[PIPELINE · LIVE]',
                      ),
                      const SizedBox(height: 12),
                      const ScholarSadPathBanner(
                        kind: ScholarEdgeKind.authRejected,
                        tag: '[CREDENTIALS · REJECTED]',
                        message:
                            'API key verification failed (HTTP 401). Check key prefix or switch to the shared \$0.00 pool.',
                      ),
                      const SizedBox(height: 8),
                      const ScholarSadPathBanner(
                        kind: ScholarEdgeKind.networkOffline,
                        tag: '[OFFLINE · SHOWCASE]',
                        warningTone: true,
                        message:
                            'FastAPI unreachable on localhost:8000 — routed automatically to deterministic \$0.00 showcase.',
                      ),
                      const SizedBox(height: 8),
                      const ScholarSadPathBanner(
                        kind: ScholarEdgeKind.manuscriptQuarantined,
                        tag: '[REVISION · REQUIRED]',
                        message:
                            'Draft quarantined — revise contradicted or unsupported claims before export.',
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final kind in ScholarEdgeKind.values)
                            ScholarEdgeSchematic(kind: kind, size: 46),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      // Advance multiple animation frames to verify live CustomPainters & shake
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 340));
      await _saveRepaintPng(tester, key, 'synqra_loading_and_sad_paths.png');
    },
  );
}
