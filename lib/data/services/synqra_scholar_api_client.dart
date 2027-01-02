import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/services/otel_telemetry_service.dart';
import '../../domain/models/scholar_models.dart';

class ScholarApiException implements Exception {
  final int statusCode;
  final String message;

  const ScholarApiException(this.statusCode, this.message);

  @override
  String toString() => 'HTTP $statusCode: $message';
}

/// Unified HTTP & SSE client for SYNQRA Scholar (`/api/v1/public/*`, `/api/v1/research/*`,
/// plus legacy `/documents` and `/questions/stream` compatibility).
/// Injects W3C `traceparent`, `Authorization: Bearer`, and `X-SYNQRA-BYOK` headers.
class SynqraScholarApiClient {
  final http.Client _client;
  final OtelTelemetryService _otel;

  SynqraScholarApiClient({
    http.Client? client,
    required OtelTelemetryService otel,
  }) : _client = client ?? http.Client(),
       _otel = otel;

  static const String productionBaseUrl = String.fromEnvironment(
    'SCHOLAR_API_URL',
    defaultValue:
        'https://synqra-api.grayplant-4c01bcbb.southeastasia.azurecontainerapps.io',
  );

  static const String legacyDuckDnsHost = 'synqra-api.duckdns.org';

  static const List<String> defaultCandidateUrls = <String>[
    productionBaseUrl,
    'http://127.0.0.1:18421',
    'http://localhost:18421',
    'http://10.0.2.2:18421',
    'http://localhost:8000',
  ];

  static String normalizeBaseUrl(String rawUrl) {
    var trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return productionBaseUrl;
    for (final suffix in [
      '/questions/stream',
      '/questions',
      '/documents',
      '/api/v1/research',
    ]) {
      if (trimmed.endsWith(suffix)) {
        trimmed = trimmed.substring(0, trimmed.length - suffix.length);
      }
    }
    return trimmed.replaceAll(RegExp(r'/+$'), '');
  }

  static bool isLocalDefaultUrl(String url) {
    final norm = normalizeBaseUrl(url).toLowerCase();
    return norm == 'http://localhost:8000' ||
        norm == 'http://127.0.0.1:8000' ||
        norm == 'http://127.0.0.1:18421' ||
        norm == 'http://localhost:18421' ||
        norm == 'http://10.0.2.2:18421';
  }

  static bool isLegacyDefaultUrl(String url) {
    final norm = normalizeBaseUrl(url).toLowerCase();
    return norm.contains(legacyDuckDnsHost) ||
        norm == 'http://localhost:8000' ||
        norm == 'http://127.0.0.1:8000' ||
        norm == 'http://127.0.0.1:18421' ||
        norm == 'http://localhost:18421' ||
        norm == 'http://10.0.2.2:18421';
  }

  Map<String, String> _headers({
    required String traceparent,
    String? bearerToken,
    EphemeralByokStore? byok,
    bool isJson = true,
    Map<String, String>? extra,
  }) {
    final map = <String, String>{
      'traceparent': traceparent,
      'Accept': 'application/json',
    };
    if (isJson) {
      map['Content-Type'] = 'application/json';
    }
    final cleanToken = bearerToken?.trim() ?? '';
    if (cleanToken.isNotEmpty && !RegExp(r'^[\*•\s]+$').hasMatch(cleanToken)) {
      map['Authorization'] = 'Bearer $cleanToken';
    }
    final byokHeader = byok?.toHeaderJson();
    if (byokHeader != null && byokHeader.isNotEmpty) {
      map['X-SYNQRA-BYOK'] = byokHeader;
    }
    if (extra != null) {
      map.addAll(extra);
    }
    return map;
  }

  Future<dynamic> requestJson({
    required String baseUrl,
    required String method,
    required String path,
    required String operation,
    String? bearerToken,
    EphemeralByokStore? byok,
    Object? body,
    Map<String, String>? extraHeaders,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final root = normalizeBaseUrl(baseUrl);
    final uri = Uri.parse('$root$path');
    final span = _otel.startTrace();
    final sw = Stopwatch()..start();
    final isByok = byok?.hasAnyKeys == true;

    try {
      final req = http.Request(method, uri);
      req.headers.addAll(
        _headers(
          traceparent: span.traceparent,
          bearerToken: bearerToken,
          byok: byok,
          extra: extraHeaders,
        ),
      );
      if (body != null) {
        req.body = body is String ? body : jsonEncode(body);
      }

      final streamed = await _client.send(req).timeout(timeout);
      final bytes = await streamed.stream.toBytes();
      sw.stop();
      final text = utf8.decode(bytes, allowMalformed: true);

      _otel.recordSpan(
        traceId: span.traceId,
        spanId: span.spanId,
        traceparent: span.traceparent,
        operation: operation,
        method: method,
        path: path,
        statusCode: streamed.statusCode,
        durationMs: sw.elapsedMilliseconds,
        isByok: isByok,
        error: streamed.statusCode >= 400 ? _parseErrorDetail(text) : null,
      );

      if (streamed.statusCode == 204) return null;
      if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
        return text.trim().isEmpty ? null : jsonDecode(text);
      }
      throw ScholarApiException(streamed.statusCode, _parseErrorDetail(text));
    } catch (e) {
      if (sw.isRunning) sw.stop();
      if (e is! ScholarApiException) {
        _otel.recordSpan(
          traceId: span.traceId,
          spanId: span.spanId,
          traceparent: span.traceparent,
          operation: operation,
          method: method,
          path: path,
          statusCode: 0,
          durationMs: sw.elapsedMilliseconds,
          isByok: isByok,
          error: e.toString(),
        );
      }
      rethrow;
    }
  }

  String _parseErrorDetail(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Request failed';
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map) {
        final detail =
            decoded['detail'] ?? decoded['message'] ?? decoded['error'];
        if (detail is Map && detail['message'] != null) {
          return detail['message'].toString();
        }
        if (detail != null) return detail.toString();
      }
    } catch (_) {}
    return trimmed;
  }

  Future<bool> checkHealth(String baseUrl) async {
    final normalized = normalizeBaseUrl(baseUrl);
    final timeout =
        isLocalDefaultUrl(normalized)
            ? const Duration(milliseconds: 2200)
            : const Duration(seconds: 20);
    try {
      final res = await requestJson(
        baseUrl: normalized,
        method: 'GET',
        path: '/health',
        operation: 'health.check',
        timeout: timeout,
      );
      return res is Map && res['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }

  Future<PublicBackendConfig?> fetchPublicConfig(String baseUrl) async {
    final normalized = normalizeBaseUrl(baseUrl);
    try {
      final res = await requestJson(
        baseUrl: normalized,
        method: 'GET',
        path: '/api/v1/public/config',
        operation: 'public.config',
        timeout: const Duration(seconds: 15),
      );
      if (res is Map<String, dynamic>) {
        return PublicBackendConfig.fromJson(res);
      }
    } catch (_) {}
    return null;
  }

  /// Resolves the live SYNQRA Scholar backend (Azure Container Apps production
  /// by default, with local fallbacks only when probing a local endpoint).
  Future<({bool online, String resolvedUrl})> resolveHealthyBackend(
    String preferredUrl,
  ) async {
    final normalized = normalizeBaseUrl(preferredUrl);
    if (await checkHealth(normalized)) {
      return (online: true, resolvedUrl: normalized);
    }
    if (isLocalDefaultUrl(normalized)) {
      for (final candidate in defaultCandidateUrls) {
        if (candidate == normalized || !isLocalDefaultUrl(candidate)) {
          continue;
        }
        if (await checkHealth(candidate)) {
          return (online: true, resolvedUrl: candidate);
        }
      }
    }
    return (online: false, resolvedUrl: normalized);
  }

  /// Direct $0.00 keyless HTTPS search against OpenAlex & Crossref when no local
  /// Python server is reachable (e.g., standalone mobile device on cellular/Wi-Fi).
  Future<
    ({
      List<ScholarSource> sources,
      List<EvidenceSpanItem> evidence,
      List<String> warnings,
    })
  >
  discoverPublicLiteratureDirect({
    required String workspaceId,
    required String query,
    required List<DiscoveryProviderId> providers,
  }) async {
    final clean = query.trim();
    final sources = <ScholarSource>[];
    final evidence = <EvidenceSpanItem>[];
    final warnings = <String>[];
    final encoded = Uri.encodeQueryComponent(clean);

    // 1. OpenAlex public API ($0, polite pool, full inverted-index abstracts)
    if (providers.contains(DiscoveryProviderId.openalex) || providers.isEmpty) {
      final span = _otel.startTrace();
      final sw = Stopwatch()..start();
      try {
        final uri = Uri.parse(
          'https://api.openalex.org/works?search=$encoded&per-page=6',
        );
        final resp = await _client
            .get(uri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 8));
        sw.stop();
        _otel.recordSpan(
          traceId: span.traceId,
          spanId: span.spanId,
          traceparent: span.traceparent,
          operation: 'public_search.openalex',
          method: 'GET',
          path: '/works',
          statusCode: resp.statusCode,
          durationMs: sw.elapsedMilliseconds,
        );
        if (resp.statusCode == 200) {
          final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
          final results = decoded is Map ? decoded['results'] : null;
          if (results is List) {
            for (final raw in results.whereType<Map<String, dynamic>>()) {
              final title =
                  (raw['display_name'] ?? raw['title'] ?? '').toString().trim();
              if (title.isEmpty) continue;
              final rawId =
                  (raw['id'] ?? '${DateTime.now().microsecondsSinceEpoch}')
                      .toString()
                      .split('/')
                      .last;
              final srcId = 'oa-$rawId';
              final rawDoi = raw['doi']?.toString().replaceFirst(
                RegExp(r'^https?://doi\.org/', caseSensitive: false),
                '',
              );
              final pubDate =
                  (raw['publication_date'] ??
                          raw['publication_year']?.toString())
                      ?.toString();
              final authors = <ScholarAuthor>[];
              final authorships = raw['authorships'];
              if (authorships is List) {
                for (final a in authorships.take(5)) {
                  if (a is Map && a['author'] is Map) {
                    final name =
                        (a['author']['display_name'] ?? '').toString().trim();
                    if (name.isNotEmpty) {
                      authors.add(ScholarAuthor(name: name));
                    }
                  }
                }
              }
              final abstractText = _reconstructOpenAlexAbstract(
                raw['abstract_inverted_index'],
              );
              final isOa =
                  raw['open_access'] is Map &&
                  raw['open_access']['is_oa'] == true;
              sources.add(
                ScholarSource(
                  sourceId: srcId,
                  workspaceId: workspaceId,
                  kind: 'scholarly_record',
                  title: title,
                  doi: rawDoi,
                  canonicalUrl: (raw['id'] ?? '').toString(),
                  provider: 'openalex',
                  publisher: 'OpenAlex',
                  publishedAt: pubDate,
                  authors: authors,
                  accessLevel: isOa ? 'open_access' : 'abstract_only',
                  ingestionStatus: 'indexed',
                  chunkCount: abstractText.isNotEmpty ? 1 : 0,
                ),
              );
              if (abstractText.isNotEmpty) {
                evidence.add(
                  EvidenceSpanItem(
                    evidenceId: 'ev-$srcId',
                    sourceId: srcId,
                    text: abstractText,
                    page: 1,
                    section: 'Abstract',
                    startOffset: 0,
                    endOffset: abstractText.length,
                    extractionMethod: 'openalex_abstract',
                    confidence: 0.94,
                  ),
                );
              }
            }
          }
        }
      } catch (e) {
        warnings.add('OpenAlex: $e');
      }
    }

    // 2. Crossref public API ($0, DOI metadata + JATS abstracts)
    if (providers.contains(DiscoveryProviderId.crossref) &&
        sources.length < 8) {
      final span = _otel.startTrace();
      final sw = Stopwatch()..start();
      try {
        final uri = Uri.parse(
          'https://api.crossref.org/works?query=$encoded&rows=4',
        );
        final resp = await _client
            .get(uri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 8));
        sw.stop();
        _otel.recordSpan(
          traceId: span.traceId,
          spanId: span.spanId,
          traceparent: span.traceparent,
          operation: 'public_search.crossref',
          method: 'GET',
          path: '/works',
          statusCode: resp.statusCode,
          durationMs: sw.elapsedMilliseconds,
        );
        if (resp.statusCode == 200) {
          final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
          final items =
              decoded is Map && decoded['message'] is Map
                  ? decoded['message']['items']
                  : null;
          if (items is List) {
            for (final item in items.whereType<Map<String, dynamic>>()) {
              final titles = item['title'];
              final title =
                  (titles is List && titles.isNotEmpty
                          ? titles.first.toString()
                          : '')
                      .trim();
              if (title.isEmpty) continue;
              final doi = item['DOI']?.toString();
              if (doi != null &&
                  sources.any(
                    (s) => s.doi?.toLowerCase() == doi.toLowerCase(),
                  )) {
                continue;
              }
              final srcId =
                  'cr-${(doi ?? title.hashCode.toString()).replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}';
              final rawAuthors = item['author'];
              final authors = <ScholarAuthor>[];
              if (rawAuthors is List) {
                for (final a in rawAuthors.take(5).whereType<Map>()) {
                  final given = (a['given'] ?? '').toString().trim();
                  final family = (a['family'] ?? '').toString().trim();
                  final full = '$given $family'.trim();
                  if (full.isNotEmpty) authors.add(ScholarAuthor(name: full));
                }
              }
              final rawAbs =
                  (item['abstract'] ?? '')
                      .toString()
                      .replaceAll(RegExp(r'<[^>]+>'), ' ')
                      .replaceAll(RegExp(r'\s+'), ' ')
                      .trim();
              String? year;
              final issued = item['issued'];
              if (issued is Map &&
                  issued['date-parts'] is List &&
                  (issued['date-parts'] as List).isNotEmpty) {
                final firstPart = (issued['date-parts'] as List).first;
                if (firstPart is List && firstPart.isNotEmpty) {
                  year = firstPart.first.toString();
                }
              }
              sources.add(
                ScholarSource(
                  sourceId: srcId,
                  workspaceId: workspaceId,
                  kind: 'scholarly_record',
                  title: title,
                  doi: doi,
                  canonicalUrl: item['URL']?.toString(),
                  provider: 'crossref',
                  publisher: (item['publisher'] ?? 'Crossref').toString(),
                  publishedAt: year,
                  authors: authors,
                  accessLevel:
                      rawAbs.isNotEmpty ? 'abstract_only' : 'metadata_only',
                  ingestionStatus: 'indexed',
                  chunkCount: rawAbs.isNotEmpty ? 1 : 0,
                ),
              );
              if (rawAbs.isNotEmpty) {
                evidence.add(
                  EvidenceSpanItem(
                    evidenceId: 'ev-$srcId',
                    sourceId: srcId,
                    text: rawAbs,
                    page: 1,
                    section: 'Abstract',
                    startOffset: 0,
                    endOffset: rawAbs.length,
                    extractionMethod: 'crossref_abstract',
                    confidence: 0.91,
                  ),
                );
              }
            }
          }
        }
      } catch (e) {
        warnings.add('Crossref: $e');
      }
    }

    return (sources: sources, evidence: evidence, warnings: warnings);
  }

  static String _reconstructOpenAlexAbstract(Object? inverted) {
    if (inverted is! Map) return '';
    var maxIndex = -1;
    inverted.forEach((word, positions) {
      if (positions is List) {
        for (final p in positions) {
          if (p is int && p > maxIndex) maxIndex = p;
        }
      }
    });
    if (maxIndex < 0 || maxIndex > 4000) return '';
    final tokens = List<String>.filled(maxIndex + 1, '');
    inverted.forEach((word, positions) {
      if (positions is List) {
        final w = word.toString();
        for (final p in positions) {
          if (p is int && p >= 0 && p <= maxIndex) {
            tokens[p] = w;
          }
        }
      }
    });
    return tokens.where((t) => t.isNotEmpty).join(' ').trim();
  }

  Future<List<OrchestratorSlot>> fetchOrchestratorSlots({
    required String baseUrl,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    dynamic res;
    final hasAuth =
        (bearerToken?.trim().isNotEmpty == true) || (byok?.hasAnyKeys == true);
    if (hasAuth) {
      try {
        res = await requestJson(
          baseUrl: baseUrl,
          method: 'GET',
          path: '/api/v1/research/orchestrator/health',
          operation: 'orchestrator.health',
          bearerToken: bearerToken,
          byok: byok,
          timeout: const Duration(seconds: 12),
        );
      } catch (_) {}
    }
    res ??= await requestJson(
      baseUrl: baseUrl,
      method: 'GET',
      path: '/api/v1/public/orchestrator-health',
      operation: 'public.orchestrator_health',
      timeout: const Duration(seconds: 12),
    );
    if (res is Map<String, dynamic> && res['slots'] is List) {
      return (res['slots'] as List)
          .whereType<Map<String, dynamic>>()
          .map(OrchestratorSlot.fromJson)
          .toList();
    }
    return const [];
  }

  Future<List<ScholarWorkspace>> listWorkspaces({
    required String baseUrl,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'GET',
      path: '/api/v1/research/workspaces',
      operation: 'workspaces.list',
      bearerToken: bearerToken,
      byok: byok,
    );
    if (res is List) {
      return res
          .whereType<Map<String, dynamic>>()
          .map(ScholarWorkspace.fromJson)
          .toList();
    }
    return const [];
  }

  Future<ScholarWorkspace> createWorkspace({
    required String baseUrl,
    required String title,
    String? description,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'POST',
      path: '/api/v1/research/workspaces',
      operation: 'workspaces.create',
      bearerToken: bearerToken,
      byok: byok,
      body: {
        'title': title.trim(),
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
      },
    );
    return ScholarWorkspace.fromJson(res as Map<String, dynamic>);
  }

  Future<List<ScholarSource>> listSources({
    required String baseUrl,
    required String workspaceId,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'GET',
      path: '/api/v1/research/workspaces/$workspaceId/sources',
      operation: 'sources.list',
      bearerToken: bearerToken,
      byok: byok,
    );
    if (res is List) {
      return res
          .whereType<Map<String, dynamic>>()
          .map(ScholarSource.fromJson)
          .toList();
    }
    return const [];
  }

  Future<({List<ScholarSource> sources, List<String> providerErrors})>
  discoverSources({
    required String baseUrl,
    required String workspaceId,
    required String query,
    required List<DiscoveryProviderId> providers,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'POST',
      path: '/api/v1/research/workspaces/$workspaceId/discover',
      operation: 'sources.discover',
      bearerToken: bearerToken,
      byok: byok,
      body: {
        'query': query.trim(),
        'providers': providers.map((p) => p.wire).toList(),
        'limit_per_provider': 8,
        'max_results': 32,
      },
      timeout: const Duration(seconds: 35),
    );
    final map = res as Map<String, dynamic>;
    final rawSources = map['sources'];
    final rawErrors = map['provider_errors'];
    return (
      sources:
          rawSources is List
              ? rawSources
                  .whereType<Map<String, dynamic>>()
                  .map(ScholarSource.fromJson)
                  .toList()
              : const <ScholarSource>[],
      providerErrors:
          rawErrors is List
              ? rawErrors
                  .whereType<Map<String, dynamic>>()
                  .map((e) => '${e['provider']}: ${e['message']}')
                  .toList()
              : const <String>[],
    );
  }

  Future<ScholarSource> uploadWorkspacePdf({
    required String baseUrl,
    required String workspaceId,
    required String filename,
    List<int>? bytes,
    String? filePath,
    required bool analyzeVisuals,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final root = normalizeBaseUrl(baseUrl);
    final path = '/api/v1/research/workspaces/$workspaceId/sources/pdf';
    final uri = Uri.parse('$root$path');
    final span = _otel.startTrace();
    final sw = Stopwatch()..start();

    final req = http.MultipartRequest('POST', uri);
    req.headers.addAll(
      _headers(
        traceparent: span.traceparent,
        bearerToken: bearerToken,
        byok: byok,
        isJson: false,
      ),
    );
    req.fields['analyze_visuals'] = analyzeVisuals ? 'true' : 'false';
    if (bytes != null) {
      req.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: filename),
      );
    } else if (filePath != null && filePath.isNotEmpty) {
      req.files.add(
        await http.MultipartFile.fromPath('file', filePath, filename: filename),
      );
    } else {
      throw ArgumentError('PDF bytes or file path required');
    }

    final streamed = await _client
        .send(req)
        .timeout(const Duration(seconds: 90));
    final respBytes = await streamed.stream.toBytes();
    sw.stop();
    final text = utf8.decode(respBytes, allowMalformed: true);
    _otel.recordSpan(
      traceId: span.traceId,
      spanId: span.spanId,
      traceparent: span.traceparent,
      operation: 'sources.upload_pdf',
      method: 'POST',
      path: path,
      statusCode: streamed.statusCode,
      durationMs: sw.elapsedMilliseconds,
      isByok: byok?.hasAnyKeys == true,
      error: streamed.statusCode >= 400 ? _parseErrorDetail(text) : null,
    );

    if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
      return ScholarSource.fromJson(jsonDecode(text) as Map<String, dynamic>);
    }
    throw ScholarApiException(streamed.statusCode, _parseErrorDetail(text));
  }

  Future<List<EvidenceSpanItem>> listSourceEvidence({
    required String baseUrl,
    required String sourceId,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'GET',
      path: '/api/v1/research/sources/$sourceId/evidence',
      operation: 'sources.evidence',
      bearerToken: bearerToken,
      byok: byok,
    );
    if (res is List) {
      return res
          .whereType<Map<String, dynamic>>()
          .map(EvidenceSpanItem.fromJson)
          .toList();
    }
    return const [];
  }

  Future<void> deleteSource({
    required String baseUrl,
    required String sourceId,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    await requestJson(
      baseUrl: baseUrl,
      method: 'DELETE',
      path: '/api/v1/research/sources/$sourceId',
      operation: 'sources.delete',
      bearerToken: bearerToken,
      byok: byok,
    );
  }

  Future<List<ScholarThread>> listThreads({
    required String baseUrl,
    required String workspaceId,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'GET',
      path: '/api/v1/research/workspaces/$workspaceId/threads',
      operation: 'threads.list',
      bearerToken: bearerToken,
      byok: byok,
    );
    if (res is List) {
      return res
          .whereType<Map<String, dynamic>>()
          .map(ScholarThread.fromJson)
          .toList();
    }
    return const [];
  }

  Future<ScholarThread> createThread({
    required String baseUrl,
    required String workspaceId,
    String? title,
    List<String> sourceIds = const [],
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'POST',
      path: '/api/v1/research/workspaces/$workspaceId/threads',
      operation: 'threads.create',
      bearerToken: bearerToken,
      byok: byok,
      body: {
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        'source_ids': sourceIds,
      },
    );
    return ScholarThread.fromJson(res as Map<String, dynamic>);
  }

  Future<List<ScholarMessage>> listMessages({
    required String baseUrl,
    required String threadId,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'GET',
      path: '/api/v1/research/threads/$threadId/messages',
      operation: 'messages.list',
      bearerToken: bearerToken,
      byok: byok,
    );
    if (res is List) {
      return res
          .whereType<Map<String, dynamic>>()
          .map(ScholarMessage.fromJson)
          .toList();
    }
    return const [];
  }

  /// Streams grounded SSE tokens from `/api/v1/research/threads/{id}/messages/stream`
  /// with automatic fallback to `/questions/stream`.
  Stream<Map<String, dynamic>> streamThreadReply({
    required String baseUrl,
    required String threadId,
    required String content,
    List<String> sourceIds = const [],
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async* {
    final root = normalizeBaseUrl(baseUrl);
    final primaryPath = '/api/v1/research/threads/$threadId/messages/stream';
    final span = _otel.startTrace();
    final sw = Stopwatch()..start();

    http.StreamedResponse response;
    String usedPath = primaryPath;
    try {
      final req = http.Request('POST', Uri.parse('$root$primaryPath'));
      req.headers.addAll(
        _headers(
          traceparent: span.traceparent,
          bearerToken: bearerToken,
          byok: byok,
          extra: {'Accept': 'text/event-stream'},
        ),
      );
      req.body = jsonEncode({
        'content': content,
        if (sourceIds.isNotEmpty) 'source_ids': sourceIds,
      });
      response = await _client.send(req).timeout(const Duration(seconds: 35));

      if (response.statusCode == 404) {
        await response.stream.drain<void>();
        usedPath = '/questions/stream';
        final fallbackReq = http.Request('POST', Uri.parse('$root$usedPath'));
        fallbackReq.headers.addAll(
          _headers(
            traceparent: span.traceparent,
            bearerToken: bearerToken,
            byok: byok,
            extra: {'Accept': 'text/event-stream'},
          ),
        );
        fallbackReq.body = jsonEncode({
          'question': content,
          if (sourceIds.length == 1) 'document_id': sourceIds.first,
          if (sourceIds.length > 1) 'document_ids': sourceIds,
        });
        response = await _client
            .send(fallbackReq)
            .timeout(const Duration(seconds: 35));
      }
    } catch (e) {
      sw.stop();
      _otel.recordSpan(
        traceId: span.traceId,
        spanId: span.spanId,
        traceparent: span.traceparent,
        operation: 'chat.stream',
        method: 'POST',
        path: usedPath,
        statusCode: 0,
        durationMs: sw.elapsedMilliseconds,
        isByok: byok?.hasAnyKeys == true,
        error: e.toString(),
      );
      rethrow;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final errBytes = await response.stream.toBytes();
      sw.stop();
      final errStr = utf8.decode(errBytes, allowMalformed: true);
      final detail = _parseErrorDetail(errStr);
      _otel.recordSpan(
        traceId: span.traceId,
        spanId: span.spanId,
        traceparent: span.traceparent,
        operation: 'chat.stream',
        method: 'POST',
        path: usedPath,
        statusCode: response.statusCode,
        durationMs: sw.elapsedMilliseconds,
        isByok: byok?.hasAnyKeys == true,
        error: detail,
      );
      throw ScholarApiException(response.statusCode, detail);
    }

    String? providerUsed;
    String? modelUsed;
    var buffer = '';

    await for (final chunk in response.stream.transform(utf8.decoder)) {
      buffer += chunk.replaceAll('\r\n', '\n');
      while (buffer.contains('\n\n')) {
        final idx = buffer.indexOf('\n\n');
        final block = buffer.substring(0, idx);
        buffer = buffer.substring(idx + 2);

        String eventName = 'message';
        final dataLines = <String>[];
        for (final line in block.split('\n')) {
          if (line.startsWith('event:')) {
            eventName = line.substring(6).trim();
          } else if (line.startsWith('data:')) {
            dataLines.add(line.substring(5).trimLeft());
          }
        }
        final rawData = dataLines.join('\n').trim();
        if (rawData.isEmpty) continue;
        if (rawData == '[DONE]' || eventName == 'done') break;
        try {
          final parsed = jsonDecode(rawData);
          if (parsed is Map<String, dynamic>) {
            if (eventName == 'meta') {
              providerUsed = parsed['provider']?.toString();
              modelUsed = parsed['model']?.toString();
            }
            yield {'event': eventName, 'data': parsed};
          }
        } catch (_) {
          yield {
            'event': 'answer_chunk',
            'data': {'text': rawData},
          };
        }
      }
    }

    sw.stop();
    _otel.recordSpan(
      traceId: span.traceId,
      spanId: span.spanId,
      traceparent: span.traceparent,
      operation: 'chat.stream',
      method: 'POST',
      path: usedPath,
      statusCode: 200,
      durationMs: sw.elapsedMilliseconds,
      providerUsed: providerUsed,
      modelUsed: modelUsed,
      isByok: byok?.hasAnyKeys == true,
    );
  }

  Future<ScholarResearchRun> submitRun({
    required String baseUrl,
    required String workspaceId,
    required String question,
    int maxSources = 15,
    int maxToolCalls = 18,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final idem = 'run-${DateTime.now().millisecondsSinceEpoch}';
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'POST',
      path: '/api/v1/research/workspaces/$workspaceId/runs',
      operation: 'runs.submit',
      bearerToken: bearerToken,
      byok: byok,
      extraHeaders: {'Idempotency-Key': idem},
      body: {
        'question': question.trim(),
        'max_sources': maxSources,
        'max_tool_calls': maxToolCalls,
        'max_runtime_seconds': 600,
      },
    );
    return ScholarResearchRun.fromJson(res as Map<String, dynamic>);
  }

  Future<ScholarResearchRun> getRun({
    required String baseUrl,
    required String runId,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'GET',
      path: '/api/v1/research/runs/$runId',
      operation: 'runs.get',
      bearerToken: bearerToken,
      byok: byok,
    );
    return ScholarResearchRun.fromJson(res as Map<String, dynamic>);
  }

  Future<List<ScholarRunEvent>> listRunEvents({
    required String baseUrl,
    required String runId,
    int afterEventId = 0,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'GET',
      path: '/api/v1/research/runs/$runId/events?after_event_id=$afterEventId',
      operation: 'runs.events',
      bearerToken: bearerToken,
      byok: byok,
    );
    if (res is List) {
      return res
          .whereType<Map<String, dynamic>>()
          .map(ScholarRunEvent.fromJson)
          .toList();
    }
    return const [];
  }

  Future<ScholarResearchRun> cancelRun({
    required String baseUrl,
    required String runId,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'POST',
      path: '/api/v1/research/runs/$runId/cancel',
      operation: 'runs.cancel',
      bearerToken: bearerToken,
      byok: byok,
    );
    return ScholarResearchRun.fromJson(res as Map<String, dynamic>);
  }

  Future<ScholarPaperDraft?> getRunDraft({
    required String baseUrl,
    required String runId,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'GET',
      path: '/api/v1/research/runs/$runId/draft',
      operation: 'drafts.by_run',
      bearerToken: bearerToken,
      byok: byok,
    );
    if (res is Map<String, dynamic>) {
      return ScholarPaperDraft.fromJson(res);
    }
    return null;
  }

  Future<ScholarPaperDraft> updateDraft({
    required String baseUrl,
    required String draftId,
    required String title,
    required List<ScholarPaperSection> sections,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'PATCH',
      path: '/api/v1/research/paper-drafts/$draftId',
      operation: 'drafts.update',
      bearerToken: bearerToken,
      byok: byok,
      body: {
        'title': title.trim(),
        'sections': sections.map((s) => s.toJson()).toList(),
      },
    );
    return ScholarPaperDraft.fromJson(res as Map<String, dynamic>);
  }

  Future<ScholarPaperDraft> reviewDraft({
    required String baseUrl,
    required String draftId,
    required String reviewStatus,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'POST',
      path: '/api/v1/research/paper-drafts/$draftId/review',
      operation: 'drafts.review',
      bearerToken: bearerToken,
      byok: byok,
      body: {'review_status': reviewStatus},
    );
    return ScholarPaperDraft.fromJson(res as Map<String, dynamic>);
  }

  Future<String> exportDraftContent({
    required String baseUrl,
    required String draftId,
    required ExportFormatId format,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final root = normalizeBaseUrl(baseUrl);
    final path =
        '/api/v1/research/paper-drafts/$draftId/export?output_format=${format.wire}';
    final span = _otel.startTrace();
    final sw = Stopwatch()..start();
    final req = http.Request('GET', Uri.parse('$root$path'));
    req.headers.addAll(
      _headers(
        traceparent: span.traceparent,
        bearerToken: bearerToken,
        byok: byok,
        isJson: false,
      ),
    );
    final resp = await _client.send(req).timeout(const Duration(seconds: 20));
    final bytes = await resp.stream.toBytes();
    sw.stop();
    final bodyStr = utf8.decode(bytes, allowMalformed: true);
    _otel.recordSpan(
      traceId: span.traceId,
      spanId: span.spanId,
      traceparent: span.traceparent,
      operation: 'drafts.export.${format.wire}',
      method: 'GET',
      path: path,
      statusCode: resp.statusCode,
      durationMs: sw.elapsedMilliseconds,
    );
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return bodyStr;
    }
    throw ScholarApiException(resp.statusCode, _parseErrorDetail(bodyStr));
  }

  Future<List<VaultByokKey>> listVaultKeys({
    required String baseUrl,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'GET',
      path: '/api/v1/research/byok/keys',
      operation: 'byok.vault.list',
      bearerToken: bearerToken,
      byok: byok,
    );
    if (res is List) {
      return res
          .whereType<Map<String, dynamic>>()
          .map(VaultByokKey.fromJson)
          .toList();
    }
    return const [];
  }

  Future<VaultByokKey> saveVaultKey({
    required String baseUrl,
    required ByokProviderId provider,
    required String apiKey,
    String? label,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'POST',
      path: '/api/v1/research/byok/keys',
      operation: 'byok.vault.save',
      bearerToken: bearerToken,
      byok: byok,
      body: {
        'provider': provider.wire,
        'api_key': apiKey.trim(),
        if (label != null && label.trim().isNotEmpty) 'label': label.trim(),
        'default_model': provider.defaultModel,
      },
    );
    return VaultByokKey.fromJson(res as Map<String, dynamic>);
  }

  Future<void> deleteVaultKey({
    required String baseUrl,
    required String keyId,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    await requestJson(
      baseUrl: baseUrl,
      method: 'DELETE',
      path: '/api/v1/research/byok/keys/$keyId',
      operation: 'byok.vault.delete',
      bearerToken: bearerToken,
      byok: byok,
    );
  }

  Future<({bool valid, int latencyMs, String model, String? error})> verifyKey({
    required String baseUrl,
    required ByokProviderId provider,
    required String apiKey,
    String? bearerToken,
    EphemeralByokStore? byok,
  }) async {
    final res = await requestJson(
      baseUrl: baseUrl,
      method: 'POST',
      path: '/api/v1/research/byok/verify',
      operation: 'byok.verify',
      bearerToken: bearerToken,
      byok: byok,
      body: {
        'provider': provider.wire,
        'api_key': apiKey.trim(),
        'model': provider.defaultModel,
      },
    );
    final map = res as Map<String, dynamic>;
    return (
      valid: map['valid'] == true,
      latencyMs:
          map['latency_ms'] is num ? (map['latency_ms'] as num).round() : 0,
      model: (map['model'] ?? provider.defaultModel).toString(),
      error: map['error']?.toString(),
    );
  }
}
