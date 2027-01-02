import 'dart:convert';

enum DiscoveryProviderId {
  openalex('openalex', 'OpenAlex'),
  crossref('crossref', 'Crossref'),
  arxiv('arxiv', 'arXiv'),
  semanticScholar('semantic_scholar', 'Semantic Scholar'),
  pubmed('pubmed', 'PubMed'),
  searxng('searxng', 'SearXNG Web');

  final String wire;
  final String label;
  const DiscoveryProviderId(this.wire, this.label);

  static DiscoveryProviderId fromWire(String raw) {
    return DiscoveryProviderId.values.firstWhere(
      (p) => p.wire == raw,
      orElse: () => DiscoveryProviderId.openalex,
    );
  }
}

enum ByokProviderId {
  gemini('gemini', 'Google Gemini', 'gemini-2.5-flash'),
  groq('groq', 'Groq LPU', 'llama-3.3-70b-versatile'),
  cerebras('cerebras', 'Cerebras Wafer', 'llama-3.3-70b'),
  openrouter(
    'openrouter',
    'OpenRouter (:free)',
    'meta-llama/llama-3.3-70b-instruct:free',
  ),
  openai('openai', 'OpenAI Compatible', 'gpt-4o-mini');

  final String wire;
  final String label;
  final String defaultModel;
  const ByokProviderId(this.wire, this.label, this.defaultModel);

  static ByokProviderId fromWire(String raw) {
    return ByokProviderId.values.firstWhere(
      (p) => p.wire == raw.toLowerCase(),
      orElse: () => ByokProviderId.gemini,
    );
  }
}

enum ExportFormatId {
  markdown('markdown', 'Markdown', 'md'),
  docx('docx', 'Word DOCX', 'docx'),
  latex('latex', 'LaTeX', 'tex'),
  bibtex('bibtex', 'BibTeX', 'bib');

  final String wire;
  final String label;
  final String ext;
  const ExportFormatId(this.wire, this.label, this.ext);

  static ExportFormatId fromWire(String raw) {
    return ExportFormatId.values.firstWhere(
      (f) => f.wire == raw.toLowerCase(),
      orElse: () => ExportFormatId.markdown,
    );
  }
}

enum ClaimSupport {
  supported('supported', 'Supported'),
  partial('partial', 'Partial'),
  contradicted('contradicted', 'Contradicted'),
  unsupported('unsupported', 'Unsupported');

  final String wire;
  final String label;
  const ClaimSupport(this.wire, this.label);

  static ClaimSupport fromWire(String? raw) {
    return ClaimSupport.values.firstWhere(
      (c) => c.wire == raw?.toLowerCase(),
      orElse: () => ClaimSupport.supported,
    );
  }
}

class ScholarWorkspace {
  final String workspaceId;
  final String title;
  final String? description;
  final bool isDefaultLibrary;
  final DateTime createdAt;

  const ScholarWorkspace({
    required this.workspaceId,
    required this.title,
    this.description,
    this.isDefaultLibrary = false,
    required this.createdAt,
  });

  factory ScholarWorkspace.fromJson(Map<String, dynamic> json) {
    return ScholarWorkspace(
      workspaceId: (json['workspace_id'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Untitled Workspace').toString(),
      description: json['description']?.toString(),
      isDefaultLibrary: json['is_default_library'] == true,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class ScholarAuthor {
  final String name;
  final String? identifier;

  const ScholarAuthor({required this.name, this.identifier});

  factory ScholarAuthor.fromJson(Map<String, dynamic> json) {
    return ScholarAuthor(
      name: (json['name'] ?? 'Unknown Author').toString(),
      identifier: json['identifier']?.toString(),
    );
  }
}

class ScholarSource {
  final String sourceId;
  final String workspaceId;
  final String kind; // uploaded_pdf | scholarly_record | web_page
  final String title;
  final String? canonicalUrl;
  final String? doi;
  final String? provider;
  final String? openAccessUrl;
  final List<ScholarAuthor> authors;
  final String? publisher;
  final String? publishedAt;
  final String accessLevel;
  final String? license;
  final String? contentSha256;
  final String ingestionStatus;
  final int chunkCount;

  const ScholarSource({
    required this.sourceId,
    required this.workspaceId,
    required this.kind,
    required this.title,
    this.canonicalUrl,
    this.doi,
    this.provider,
    this.openAccessUrl,
    this.authors = const [],
    this.publisher,
    this.publishedAt,
    this.accessLevel = 'full_text',
    this.license,
    this.contentSha256,
    this.ingestionStatus = 'indexed',
    this.chunkCount = 0,
  });

  bool get isPdf => kind == 'uploaded_pdf';

  String get authorsLabel {
    if (authors.isEmpty) return publisher ?? provider ?? 'Primary Source';
    if (authors.length == 1) return authors.first.name;
    return '${authors.first.name} et al.';
  }

  factory ScholarSource.fromJson(Map<String, dynamic> json) {
    final rawAuthors = json['authors'];
    final parsedAuthors =
        rawAuthors is List
            ? rawAuthors
                .whereType<Map<String, dynamic>>()
                .map(ScholarAuthor.fromJson)
                .toList()
            : const <ScholarAuthor>[];
    return ScholarSource(
      sourceId: (json['source_id'] ?? json['document_id'] ?? '').toString(),
      workspaceId: (json['workspace_id'] ?? '').toString(),
      kind: (json['kind'] ?? 'scholarly_record').toString(),
      title:
          (json['title'] ?? json['filename'] ?? 'Untitled Source').toString(),
      canonicalUrl: json['canonical_url']?.toString(),
      doi: json['doi']?.toString(),
      provider: json['provider']?.toString(),
      openAccessUrl: json['open_access_url']?.toString(),
      authors: parsedAuthors,
      publisher: json['publisher']?.toString(),
      publishedAt: json['published_at']?.toString(),
      accessLevel: (json['access_level'] ?? 'metadata').toString(),
      license: json['license']?.toString(),
      contentSha256: json['content_sha256']?.toString(),
      ingestionStatus:
          (json['ingestion_status'] ?? json['status'] ?? 'indexed').toString(),
      chunkCount:
          json['chunk_count'] is int
              ? json['chunk_count'] as int
              : int.tryParse(
                    (json['chunk_count'] ?? json['chunks'] ?? '0').toString(),
                  ) ??
                  0,
    );
  }
}

class EvidenceSpanItem {
  final String evidenceId;
  final String sourceId;
  final int? page;
  final String? section;
  final int? startOffset;
  final int? endOffset;
  final String modality;
  final String text;
  final String extractionMethod;
  final double? confidence;

  const EvidenceSpanItem({
    required this.evidenceId,
    required this.sourceId,
    this.page,
    this.section,
    this.startOffset,
    this.endOffset,
    this.modality = 'text',
    required this.text,
    this.extractionMethod = 'pypdf_native',
    this.confidence,
  });

  String get locatorLabel {
    final parts = <String>[];
    if (page != null) parts.add('p.$page');
    if (section != null && section!.isNotEmpty) parts.add(section!);
    if (startOffset != null && endOffset != null) {
      parts.add('chars $startOffset–$endOffset');
    }
    return parts.isEmpty ? 'Document span' : parts.join(' · ');
  }

  factory EvidenceSpanItem.fromJson(Map<String, dynamic> json) {
    final loc =
        json['locator'] is Map<String, dynamic>
            ? json['locator'] as Map<String, dynamic>
            : const <String, dynamic>{};
    return EvidenceSpanItem(
      evidenceId: (json['evidence_id'] ?? '').toString(),
      sourceId: (json['source_id'] ?? '').toString(),
      page:
          loc['page'] is int
              ? loc['page'] as int
              : int.tryParse(loc['page']?.toString() ?? ''),
      section: loc['section']?.toString(),
      startOffset:
          loc['start_offset'] is int ? loc['start_offset'] as int : null,
      endOffset: loc['end_offset'] is int ? loc['end_offset'] as int : null,
      modality: (json['modality'] ?? 'text').toString(),
      text: (json['text'] ?? '').toString(),
      extractionMethod:
          (json['extraction_method'] ?? 'pypdf_native').toString(),
      confidence:
          json['confidence'] is num
              ? (json['confidence'] as num).toDouble()
              : null,
    );
  }
}

class ScholarCitation {
  final int index;
  final String? sourceId;
  final String? documentId;
  final String filename;
  final int? page;
  final String? section;
  final String excerpt;

  const ScholarCitation({
    required this.index,
    this.sourceId,
    this.documentId,
    required this.filename,
    this.page,
    this.section,
    required this.excerpt,
  });

  String get badgeLabel => page != null ? '[$index · p.$page]' : '[$index]';

  factory ScholarCitation.fromJson(Map<String, dynamic> json, int fallbackIdx) {
    return ScholarCitation(
      index:
          json['id'] is int
              ? json['id'] as int
              : int.tryParse(json['id']?.toString() ?? '') ?? fallbackIdx,
      sourceId: json['source_id']?.toString(),
      documentId: json['document_id']?.toString(),
      filename:
          (json['filename'] ?? json['source'] ?? 'Cited Document').toString(),
      page:
          json['page'] is int
              ? json['page'] as int
              : int.tryParse(json['page']?.toString() ?? ''),
      section: json['section']?.toString(),
      excerpt:
          (json['text'] ??
                  json['excerpt'] ??
                  'Verified passage extracted from indexed page.')
              .toString(),
    );
  }
}

class ScholarThread {
  final String threadId;
  final String workspaceId;
  final String title;
  final int messageCount;
  final DateTime createdAt;

  const ScholarThread({
    required this.threadId,
    required this.workspaceId,
    required this.title,
    this.messageCount = 0,
    required this.createdAt,
  });

  factory ScholarThread.fromJson(Map<String, dynamic> json) {
    return ScholarThread(
      threadId: (json['thread_id'] ?? '').toString(),
      workspaceId: (json['workspace_id'] ?? '').toString(),
      title: (json['title'] ?? 'Research Inquiry').toString(),
      messageCount:
          json['message_count'] is int ? json['message_count'] as int : 0,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class ScholarMessage {
  final String messageId;
  final String threadId;
  final String role; // user | assistant | system
  final String content;
  final List<ScholarCitation> citations;
  final String? providerUsed;
  final String? modelUsed;
  final bool isByok;
  final int? latencyMs;
  final DateTime createdAt;

  const ScholarMessage({
    required this.messageId,
    required this.threadId,
    required this.role,
    required this.content,
    this.citations = const [],
    this.providerUsed,
    this.modelUsed,
    this.isByok = false,
    this.latencyMs,
    required this.createdAt,
  });

  ScholarMessage copyWith({
    String? content,
    List<ScholarCitation>? citations,
    String? providerUsed,
    String? modelUsed,
    bool? isByok,
    int? latencyMs,
  }) {
    return ScholarMessage(
      messageId: messageId,
      threadId: threadId,
      role: role,
      content: content ?? this.content,
      citations: citations ?? this.citations,
      providerUsed: providerUsed ?? this.providerUsed,
      modelUsed: modelUsed ?? this.modelUsed,
      isByok: isByok ?? this.isByok,
      latencyMs: latencyMs ?? this.latencyMs,
      createdAt: createdAt,
    );
  }

  factory ScholarMessage.fromJson(Map<String, dynamic> json) {
    final rawCits = json['citations'];
    final parsedCits = <ScholarCitation>[];
    if (rawCits is List) {
      for (var i = 0; i < rawCits.length; i++) {
        final item = rawCits[i];
        if (item is Map<String, dynamic>) {
          parsedCits.add(ScholarCitation.fromJson(item, i + 1));
        }
      }
    }
    return ScholarMessage(
      messageId: (json['message_id'] ?? '').toString(),
      threadId: (json['thread_id'] ?? '').toString(),
      role: (json['role'] ?? 'assistant').toString(),
      content: (json['content'] ?? '').toString(),
      citations: parsedCits,
      providerUsed: json['provider_used']?.toString(),
      modelUsed: json['model_used']?.toString(),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class ScholarResearchRun {
  final String runId;
  final String workspaceId;
  final String question;
  final int maxSources;
  final int maxToolCalls;
  final int maxRuntimeSeconds;
  final String status;
  final List<String> subQuestions;
  final int reflectionRounds;
  final String? errorCode;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ScholarResearchRun({
    required this.runId,
    required this.workspaceId,
    required this.question,
    required this.maxSources,
    required this.maxToolCalls,
    required this.maxRuntimeSeconds,
    required this.status,
    this.subQuestions = const [],
    this.reflectionRounds = 0,
    this.errorCode,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isActive =>
      status == 'queued' ||
      status == 'planning' ||
      status == 'searching' ||
      status == 'ingesting' ||
      status == 'synthesizing';

  factory ScholarResearchRun.fromJson(Map<String, dynamic> json) {
    final rawSubs = json['sub_questions'];
    return ScholarResearchRun(
      runId: (json['run_id'] ?? '').toString(),
      workspaceId: (json['workspace_id'] ?? '').toString(),
      question: (json['question'] ?? '').toString(),
      maxSources: json['max_sources'] is int ? json['max_sources'] as int : 15,
      maxToolCalls:
          json['max_tool_calls'] is int ? json['max_tool_calls'] as int : 18,
      maxRuntimeSeconds:
          json['max_runtime_seconds'] is int
              ? json['max_runtime_seconds'] as int
              : 600,
      status: (json['status'] ?? 'queued').toString(),
      subQuestions:
          rawSubs is List
              ? rawSubs.map((e) => e.toString()).toList()
              : const [],
      reflectionRounds:
          json['reflection_rounds'] is int
              ? json['reflection_rounds'] as int
              : 0,
      errorCode: json['error_code']?.toString(),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updated_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class ScholarRunEvent {
  final int eventId;
  final String eventType;
  final Map<String, dynamic> payload;
  final DateTime createdAt;

  const ScholarRunEvent({
    required this.eventId,
    required this.eventType,
    required this.payload,
    required this.createdAt,
  });

  String get summary {
    final msg =
        payload['message'] ??
        payload['detail'] ??
        payload['query'] ??
        payload['stage'];
    if (msg != null && msg.toString().trim().isNotEmpty) {
      return msg.toString();
    }
    return eventType.replaceAll('_', ' ');
  }

  factory ScholarRunEvent.fromJson(Map<String, dynamic> json) {
    return ScholarRunEvent(
      eventId: json['event_id'] is int ? json['event_id'] as int : 0,
      eventType: (json['event_type'] ?? 'step').toString(),
      payload:
          json['payload'] is Map<String, dynamic>
              ? json['payload'] as Map<String, dynamic>
              : const {},
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class ScholarClaim {
  final String claimId;
  final String text;
  final List<String> evidenceIds;
  final ClaimSupport supportStatus;

  const ScholarClaim({
    required this.claimId,
    required this.text,
    required this.evidenceIds,
    required this.supportStatus,
  });

  factory ScholarClaim.fromJson(Map<String, dynamic> json) {
    final rawIds = json['evidence_ids'];
    return ScholarClaim(
      claimId: (json['claim_id'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
      evidenceIds:
          rawIds is List ? rawIds.map((e) => e.toString()).toList() : const [],
      supportStatus: ClaimSupport.fromWire(json['support_status']?.toString()),
    );
  }
}

class ScholarPaperSection {
  final String heading;
  final String content;
  final List<String> claimIds;
  final bool needsResearcherInput;

  const ScholarPaperSection({
    required this.heading,
    required this.content,
    this.claimIds = const [],
    this.needsResearcherInput = false,
  });

  ScholarPaperSection copyWith({String? heading, String? content}) {
    return ScholarPaperSection(
      heading: heading ?? this.heading,
      content: content ?? this.content,
      claimIds: claimIds,
      needsResearcherInput: needsResearcherInput,
    );
  }

  Map<String, dynamic> toJson() => {
    'heading': heading,
    'content': content,
    'claim_ids': claimIds,
    'needs_researcher_input': needsResearcherInput,
  };

  factory ScholarPaperSection.fromJson(Map<String, dynamic> json) {
    final rawIds = json['claim_ids'];
    return ScholarPaperSection(
      heading: (json['heading'] ?? 'Section').toString(),
      content: (json['content'] ?? '').toString(),
      claimIds:
          rawIds is List ? rawIds.map((e) => e.toString()).toList() : const [],
      needsResearcherInput: json['needs_researcher_input'] == true,
    );
  }
}

class ScholarPaperDraft {
  final String draftId;
  final String workspaceId;
  final String runId;
  final String title;
  final int version;
  final List<ScholarPaperSection> sections;
  final List<ScholarClaim> claims;
  final String reviewStatus; // needs_review | approved | rejected

  const ScholarPaperDraft({
    required this.draftId,
    required this.workspaceId,
    required this.runId,
    required this.title,
    this.version = 1,
    required this.sections,
    required this.claims,
    required this.reviewStatus,
  });

  bool get isApproved => reviewStatus == 'approved';
  bool get isRejected => reviewStatus == 'rejected';

  ScholarPaperDraft copyWith({
    String? title,
    int? version,
    List<ScholarPaperSection>? sections,
    String? reviewStatus,
  }) {
    return ScholarPaperDraft(
      draftId: draftId,
      workspaceId: workspaceId,
      runId: runId,
      title: title ?? this.title,
      version: version ?? this.version,
      sections: sections ?? this.sections,
      claims: claims,
      reviewStatus: reviewStatus ?? this.reviewStatus,
    );
  }

  factory ScholarPaperDraft.fromJson(Map<String, dynamic> json) {
    final rawSecs = json['sections'];
    final rawClaims = json['claims'];
    return ScholarPaperDraft(
      draftId: (json['draft_id'] ?? '').toString(),
      workspaceId: (json['workspace_id'] ?? '').toString(),
      runId: (json['run_id'] ?? '').toString(),
      title: (json['title'] ?? 'Literature Review Synthesis').toString(),
      version: json['version'] is int ? json['version'] as int : 1,
      sections:
          rawSecs is List
              ? rawSecs
                  .whereType<Map<String, dynamic>>()
                  .map(ScholarPaperSection.fromJson)
                  .toList()
              : const [],
      claims:
          rawClaims is List
              ? rawClaims
                  .whereType<Map<String, dynamic>>()
                  .map(ScholarClaim.fromJson)
                  .toList()
              : const [],
      reviewStatus: (json['review_status'] ?? 'needs_review').toString(),
    );
  }
}

class OrchestratorSlot {
  final String slotId;
  final String provider;
  final String model;
  final String tier;
  final String maskedKey;
  final int rpmUsed;
  final int rpmLimit;
  final int tpmUsed;
  final int tpmLimit;
  final int rpdUsed;
  final int rpdLimit;
  final double utilizationPct;
  final String status; // healthy | warming | near_limit | cooldown
  final int ewmaLatencyMs;
  final int totalCalls;
  final int total429s;

  const OrchestratorSlot({
    required this.slotId,
    required this.provider,
    required this.model,
    required this.tier,
    required this.maskedKey,
    required this.rpmUsed,
    required this.rpmLimit,
    required this.tpmUsed,
    required this.tpmLimit,
    required this.rpdUsed,
    required this.rpdLimit,
    required this.utilizationPct,
    required this.status,
    required this.ewmaLatencyMs,
    required this.totalCalls,
    required this.total429s,
  });

  factory OrchestratorSlot.fromJson(Map<String, dynamic> json) {
    return OrchestratorSlot(
      slotId: (json['slot_id'] ?? 'slot').toString(),
      provider: (json['provider'] ?? 'gemini').toString(),
      model: (json['model'] ?? 'gemini-2.5-flash').toString(),
      tier: (json['tier'] ?? 'quality').toString(),
      maskedKey: (json['masked_key'] ?? '••••').toString(),
      rpmUsed: json['rpm_used'] is int ? json['rpm_used'] as int : 0,
      rpmLimit: json['rpm_limit'] is int ? json['rpm_limit'] as int : 15,
      tpmUsed: json['tpm_used'] is int ? json['tpm_used'] as int : 0,
      tpmLimit: json['tpm_limit'] is int ? json['tpm_limit'] as int : 250000,
      rpdUsed: json['rpd_used'] is int ? json['rpd_used'] as int : 0,
      rpdLimit: json['rpd_limit'] is int ? json['rpd_limit'] as int : 1000,
      utilizationPct:
          json['utilization_pct'] is num
              ? (json['utilization_pct'] as num).toDouble()
              : 0.0,
      status: (json['status'] ?? 'healthy').toString(),
      ewmaLatencyMs:
          json['ewma_latency_ms'] is num
              ? (json['ewma_latency_ms'] as num).round()
              : 42,
      totalCalls: json['total_calls'] is int ? json['total_calls'] as int : 0,
      total429s: json['total_429s'] is int ? json['total_429s'] as int : 0,
    );
  }
}

class VaultByokKey {
  final String keyId;
  final ByokProviderId provider;
  final String maskedKey;
  final String? label;
  final String? defaultModel;
  final bool isActive;
  final DateTime createdAt;

  const VaultByokKey({
    required this.keyId,
    required this.provider,
    required this.maskedKey,
    this.label,
    this.defaultModel,
    this.isActive = true,
    required this.createdAt,
  });

  factory VaultByokKey.fromJson(Map<String, dynamic> json) {
    return VaultByokKey(
      keyId: (json['key_id'] ?? '').toString(),
      provider: ByokProviderId.fromWire(
        (json['provider'] ?? 'gemini').toString(),
      ),
      maskedKey: (json['masked_key'] ?? '••••••••').toString(),
      label: json['label']?.toString(),
      defaultModel: json['default_model']?.toString(),
      isActive: json['is_active'] != false,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class EphemeralByokStore {
  final Map<ByokProviderId, List<String>> keys;
  final bool strictByok;

  const EphemeralByokStore({this.keys = const {}, this.strictByok = false});

  bool get hasAnyKeys =>
      keys.values.any((list) => list.any((k) => k.trim().isNotEmpty));

  int get totalKeyCount => keys.values.fold<int>(
    0,
    (acc, list) => acc + list.where((k) => k.trim().isNotEmpty).length,
  );

  String? toHeaderJson() {
    final map = <String, dynamic>{};
    var hasValid = false;
    for (final entry in keys.entries) {
      final cleaned =
          entry.value.map((k) => k.trim()).where((k) => k.isNotEmpty).toList();
      if (cleaned.isNotEmpty) {
        map[entry.key.wire] = cleaned;
        hasValid = true;
      }
    }
    if (!hasValid && !strictByok) return null;
    map['strict_byok'] = strictByok;
    return jsonEncode(map);
  }

  EphemeralByokStore copyWith({
    Map<ByokProviderId, List<String>>? keys,
    bool? strictByok,
  }) {
    return EphemeralByokStore(
      keys: keys ?? this.keys,
      strictByok: strictByok ?? this.strictByok,
    );
  }
}

class PublicBackendConfig {
  final String appEnv;
  final String identityProvider;
  final String entraTenantId;
  final String entraSpaClientId;
  final String entraApiAudience;
  final bool allowVisitorByok;
  final List<String> supportedByokProviders;
  final List<String> supportedDiscoveryProviders;
  final List<String> supportedExportFormats;

  const PublicBackendConfig({
    this.appEnv = 'production',
    this.identityProvider = 'entra_id',
    this.entraTenantId = '2f0550be-2612-465e-be20-3dcbfa2a8efd',
    this.entraSpaClientId = 'e2881867-2e8c-4206-b450-37ec275dae0f',
    this.entraApiAudience = 'api://ed5c9f51-f747-4154-bbc4-8292f42a7c60',
    this.allowVisitorByok = true,
    this.supportedByokProviders = const [
      'gemini',
      'groq',
      'cerebras',
      'openrouter',
      'openai',
    ],
    this.supportedDiscoveryProviders = const [
      'openalex',
      'crossref',
      'arxiv',
      'semantic_scholar',
      'pubmed',
    ],
    this.supportedExportFormats = const ['markdown', 'docx', 'latex', 'bibtex'],
  });

  String get entraApiScope =>
      entraApiAudience.endsWith('/access_as_user')
          ? entraApiAudience
          : '$entraApiAudience/access_as_user';

  factory PublicBackendConfig.fromJson(Map<String, dynamic> json) {
    List<String> stringList(dynamic raw, List<String> fallback) {
      if (raw is List) {
        final parsed = raw.map((e) => e.toString()).toList();
        if (parsed.isNotEmpty) return parsed;
      }
      return fallback;
    }

    return PublicBackendConfig(
      appEnv: (json['app_env'] ?? 'production').toString(),
      identityProvider: (json['identity_provider'] ?? 'entra_id').toString(),
      entraTenantId:
          (json['entra_tenant_id'] ?? '2f0550be-2612-465e-be20-3dcbfa2a8efd')
              .toString(),
      entraSpaClientId:
          (json['entra_spa_client_id'] ??
                  'e2881867-2e8c-4206-b450-37ec275dae0f')
              .toString(),
      entraApiAudience:
          (json['entra_api_audience'] ??
                  'api://ed5c9f51-f747-4154-bbc4-8292f42a7c60')
              .toString(),
      allowVisitorByok: json['allow_visitor_byok'] != false,
      supportedByokProviders: stringList(
        json['supported_byok_providers'],
        const ['gemini', 'groq', 'cerebras', 'openrouter', 'openai'],
      ),
      supportedDiscoveryProviders: stringList(
        json['supported_discovery_providers'],
        const ['openalex', 'crossref', 'arxiv', 'semantic_scholar', 'pubmed'],
      ),
      supportedExportFormats: stringList(
        json['supported_export_formats'],
        const ['markdown', 'docx', 'latex', 'bibtex'],
      ),
    );
  }
}
