import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_flutter_proj_dq/core/services/entra_auth_service.dart';
import 'package:my_flutter_proj_dq/core/services/otel_telemetry_service.dart';
import 'package:my_flutter_proj_dq/core/theme/app_theme.dart';
import 'package:my_flutter_proj_dq/core/theme/scholar_theme.dart';
import 'package:my_flutter_proj_dq/data/services/synqra_scholar_api_client.dart';
import 'package:my_flutter_proj_dq/domain/models/scholar_models.dart';
import 'package:my_flutter_proj_dq/presentation/providers/scholar_studio_provider.dart';
import 'package:my_flutter_proj_dq/presentation/screens/scholar/adaptive_scholar_shell.dart';
import 'package:my_flutter_proj_dq/presentation/screens/scholar/scholar_auth_screen.dart';

Widget buildScholarTestHarness({bool startSignedIn = false}) {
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

  return MultiProvider(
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
          home:
              prov.isSignedIn
                  ? AdaptiveScholarShell(onSignedOut: () {})
                  : ScholarAuthScreen(onAuthenticated: () {}),
        );
      },
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SYNQRA Scholar Ground-Up UI & Responsive Verification', () {
    testWidgets(
      'Mobile 375x812: Zero-token Showcase entry and all 4 tabs render with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildScholarTestHarness(startSignedIn: false));
        await tester.pumpAndSettle();

        expect(find.byType(ScholarAuthScreen), findsOneWidget);

        // Enter Zero-Token Interactive Showcase ($0.00)
        final showcaseBtn = find.byKey(const Key('btn_enter_showcase'));
        await tester.ensureVisible(showcaseBtn);
        await tester.tap(showcaseBtn);
        await tester.pumpAndSettle();

        expect(find.byType(AdaptiveScholarShell), findsOneWidget);
        expect(find.byKey(const Key('scholar_bottom_nav')), findsOneWidget);
        expect(
          find.byKey(const Key('graphic_literature_constellation')),
          findsOneWidget,
        );
        expect(find.byType(ScholarActionButton), findsWidgets);

        // Navigate across Ask, Research, Orchestrator, and verify 2-2-2-5 graphics
        await tester.tap(find.byKey(const Key('nav_ask')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('input_grounded_prompt')), findsOneWidget);
        expect(find.byKey(const Key('graphic_provenance_map')), findsOneWidget);

        await tester.tap(find.byKey(const Key('nav_research')));
        await tester.pumpAndSettle();
        final researchScroll = find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('graphic_evidence_butterfly')),
          260,
          scrollable: researchScroll.first,
          maxScrolls: 20,
        );
        expect(
          find.byKey(const Key('graphic_evidence_butterfly')),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('btn_approve_draft')),
          260,
          scrollable: researchScroll.first,
          maxScrolls: 30,
        );
        expect(find.byKey(const Key('btn_approve_draft')), findsOneWidget);

        await tester.tap(find.byKey(const Key('nav_orchestrator')));
        await tester.pumpAndSettle();
        final orchScroll = find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        );
        if (find
            .byKey(const Key('graphic_dual_custody_split'))
            .evaluate()
            .isEmpty) {
          await tester.scrollUntilVisible(
            find.byKey(const Key('graphic_dual_custody_split')),
            260,
            scrollable: orchScroll.first,
            maxScrolls: 20,
          );
        }
        expect(
          find.byKey(const Key('graphic_dual_custody_split')),
          findsOneWidget,
        );
        if (find.byKey(const Key('input_byok_api_key')).evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            find.byKey(const Key('input_byok_api_key')),
            260,
            scrollable: orchScroll.first,
            maxScrolls: 20,
          );
        }
        expect(find.byKey(const Key('input_byok_api_key')), findsOneWidget);

        // Toggle between Obsidian dark (default) and Archival Vellum light theme
        await tester.tap(find.byKey(const Key('header_theme_toggle_btn')));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'Desktop 1440x900: NavigationRail and master-detail split panes render cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildScholarTestHarness(startSignedIn: true));
        await tester.pumpAndSettle();

        // Desktop uses NavigationRail instead of bottom NavigationBar
        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byKey(const Key('scholar_bottom_nav')), findsNothing);

        // Trigger scholarly discovery and verify OTel span recorded
        await tester.enterText(
          find.byKey(const Key('input_discovery_query')),
          'topological stabilizer codes',
        );
        await tester.tap(find.byKey(const Key('btn_run_discovery')));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        final ctx = tester.element(find.byType(AdaptiveScholarShell));
        final otel = Provider.of<OtelTelemetryService>(ctx, listen: false);
        expect(otel.spans, isNotEmpty);
        expect(otel.latestSpan!.traceparent, startsWith('00-'));
      },
    );

    testWidgets(
      'Research Studio: Draft export unlocks after researcher approval and generates BibTeX/Markdown',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildScholarTestHarness(startSignedIn: true));
        await tester.pumpAndSettle();

        final ctx = tester.element(find.byType(AdaptiveScholarShell));
        final studio = Provider.of<ScholarStudioProvider>(ctx, listen: false);

        expect(studio.activeDraft!.isApproved, isFalse);

        // Approve draft via provider/UI gate
        await studio.reviewActiveDraft('approved');
        await tester.pumpAndSettle();

        expect(studio.activeDraft!.isApproved, isTrue);
        final bib = await studio.generateExportPayload(ExportFormatId.bibtex);
        expect(bib, contains('@article{'));
        expect(bib, contains('10.1038/s41586-024-08449-y'));
      },
    );

    testWidgets(
      'Zero-PDF Assistant & Search: launches directly into Ask, auto-discovers papers, and streams cited answer without any PDF upload',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        const wsUuid = '11111111-2222-3333-4444-555555555555';
        const thrUuid = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';
        const srcUuid = '99999999-8888-7777-6666-555555555555';
        var discovered = false;
        String? capturedAuthHeader;
        String? capturedByokHeader;

        final otel = OtelTelemetryService();
        final liveMock = MockClient((req) async {
          final p = req.url.path;
          capturedAuthHeader ??= req.headers['Authorization'];
          if (req.headers['X-SYNQRA-BYOK'] != null) {
            capturedByokHeader = req.headers['X-SYNQRA-BYOK'];
          }
          if (p == '/health') {
            return http.Response('{"status":"ok"}', 200);
          }
          if (p == '/api/v1/public/config') {
            return http.Response(
              '{"app_env":"production","identity_provider":"entra_id","entra_tenant_id":"2f0550be-2612-465e-be20-3dcbfa2a8efd","entra_spa_client_id":"e2881867-2e8c-4206-b450-37ec275dae0f","entra_api_audience":"api://ed5c9f51-f747-4154-bbc4-8292f42a7c60","allow_visitor_byok":true}',
              200,
            );
          }
          if (p.contains('orchestrator')) {
            return http.Response(
              '{"slots":[{"slot_id":"s1","provider":"gemini","model":"gemini-2.5-flash","status":"healthy","rpd_used":4,"rpd_limit":1000,"utilization_pct":0.4,"ewma_latency_ms":21}]}',
              200,
            );
          }
          if (p == '/api/v1/research/workspaces' && req.method == 'GET') {
            return http.Response('[]', 200);
          }
          if (p == '/api/v1/research/workspaces' && req.method == 'POST') {
            return http.Response(
              '{"workspace_id":"$wsUuid","title":"Research Assistant & Search","created_at":"2026-12-29T12:00:00Z"}',
              201,
            );
          }
          if (p == '/api/v1/research/workspaces/$wsUuid/sources') {
            return http.Response(
              discovered
                  ? '[{"source_id":"$srcUuid","workspace_id":"$wsUuid","kind":"scholarly_record","title":"Correctness vs Faithfulness in RAG","provider":"openalex","publisher":"OpenAlex","published_at":"2026-03-01","authors":[{"name":"E. Chen"}],"access_level":"open_access","ingestion_status":"indexed","chunk_count":1}]'
                  : '[]',
              200,
            );
          }
          if (p == '/api/v1/research/workspaces/$wsUuid/discover') {
            discovered = true;
            return http.Response(
              '{"sources":[{"source_id":"$srcUuid","workspace_id":"$wsUuid","kind":"scholarly_record","title":"Correctness vs Faithfulness in RAG","doi":"10.48550/arXiv.2603.001","provider":"openalex","publisher":"OpenAlex","published_at":"2026-03-01","authors":[{"name":"E. Chen"}],"access_level":"open_access","ingestion_status":"indexed","chunk_count":1}],"provider_errors":[]}',
              200,
            );
          }
          if (p == '/api/v1/research/sources/$srcUuid/evidence') {
            return http.Response(
              '[{"evidence_id":"ev-1","source_id":"$srcUuid","text":"Citation faithfulness requires sentence-level span verification beyond answer accuracy.","locator":{"page":1,"section":"Abstract","start_offset":0,"end_offset":87},"extraction_method":"openalex_abstract"}]',
              200,
            );
          }
          if (p == '/api/v1/research/workspaces/$wsUuid/threads' &&
              req.method == 'GET') {
            return http.Response('[]', 200);
          }
          if (p == '/api/v1/research/workspaces/$wsUuid/threads' &&
              req.method == 'POST') {
            return http.Response(
              '{"thread_id":"$thrUuid","workspace_id":"$wsUuid","title":"Assistant & Literature Search","created_at":"2026-12-29T12:00:00Z"}',
              201,
            );
          }
          if (p == '/api/v1/research/threads/$thrUuid/messages') {
            return http.Response('[]', 200);
          }
          if (p == '/api/v1/research/threads/$thrUuid/messages/stream') {
            const sse =
                'event: meta\ndata: {"provider":"gemini","model":"gemini-2.5-flash","auto_discovered_sources":1}\n\n'
                'event: answer_chunk\ndata: {"text":"Faithfulness requires span-level attribution [1]."}\n\n'
                'event: citations\ndata: {"citations":[{"document_id":"$srcUuid","filename":"Correctness vs Faithfulness in RAG","page":1}]}\n\n';
            return http.Response(
              sse,
              200,
              headers: {'content-type': 'text/event-stream'},
            );
          }
          if (p == '/api/v1/research/byok/keys') {
            return http.Response('[]', 200);
          }
          return http.Response('{}', 200);
        });

        final api = SynqraScholarApiClient(client: liveMock, otel: otel);
        final studio = ScholarStudioProvider(api: api, otel: otel);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: otel),
              ChangeNotifierProvider.value(value: studio),
            ],
            child: Consumer<ScholarStudioProvider>(
              builder: (context, prov, _) {
                return MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: ScholarTheme.build(isDark: false),
                  darkTheme: ScholarTheme.build(isDark: true),
                  themeMode: ThemeMode.dark,
                  home:
                      prov.isSignedIn
                          ? AdaptiveScholarShell(onSignedOut: () {})
                          : ScholarAuthScreen(onAuthenticated: () {}),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Enter BYOK Guest Mode (instant live Azure access via X-SYNQRA-BYOK)
        await studio.enterWithBrowserByok(
          provider: ByokProviderId.gemini,
          apiKey: 'AIzaTestGuestKey1234',
        );
        await tester.pumpAndSettle();

        expect(
          studio.baseUrl,
          'https://synqra-api.grayplant-4c01bcbb.southeastasia.azurecontainerapps.io',
        );
        expect(
          studio.entraRedirectUri,
          'msauth.com.example.my_flutter_proj_dq://auth',
        );
        expect(
          EntraAuthService.discoveryUrlForTenant(
            EntraAuthService.defaultTenantId,
          ),
          'https://login.microsoftonline.com/2f0550be-2612-465e-be20-3dcbfa2a8efd/v2.0/.well-known/openid-configuration',
        );
        expect(
          EntraAuthService.defaultApiScope,
          'api://ed5c9f51-f747-4154-bbc4-8292f42a7c60/access_as_user',
        );

        // Lands directly on Ask tab with clean workspace (0 showcase demo PDFs)
        expect(
          find.text('AI research assistant & paper search'),
          findsOneWidget,
        );
        expect(find.text('[Auto-search: ON]'), findsOneWidget);
        expect(studio.sources, isEmpty);

        // Ask a question with ZERO uploaded PDFs -> auto-searches & cites live paper
        await tester.enterText(
          find.byKey(const Key('input_grounded_prompt')),
          'How does RAG citation faithfulness differ from correctness?',
        );
        await tester.tap(find.byKey(const Key('btn_send_grounded_prompt')));
        await tester.pumpAndSettle();

        expect(discovered, isTrue);
        expect(
          capturedAuthHeader,
          isNull,
          reason:
              'BYOK Guest Mode on Azure must never send fake dev-user Authorization header',
        );
        expect(
          capturedByokHeader,
          contains('"gemini":["AIzaTestGuestKey1234"]'),
        );
        expect(capturedByokHeader, contains('"strict_byok":false'));
        expect(studio.sources, hasLength(1));
        expect(
          studio.sources.first.title,
          'Correctness vs Faithfulness in RAG',
        );
        expect(studio.messages.last.content, contains('Faithfulness requires'));
        expect(studio.messages.last.citations, hasLength(1));
        expect(
          studio.messages.last.citations.first.excerpt,
          contains('Citation faithfulness requires sentence-level'),
        );
      },
    );
  });
}
