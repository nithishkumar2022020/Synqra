import '../../domain/models/scholar_models.dart';

/// Deterministic scholarly showcase fixtures mirroring `/api/v1/public/showcase`
/// so researchers can explore every workflow immediately even before starting Docker.
class ScholarShowcaseFixtures {
  static final ScholarWorkspace showcaseWorkspace = ScholarWorkspace(
    workspaceId: 'ws-qec-surface-codes-2026',
    title: 'Fault-Tolerant Surface Codes & Neural Decoders',
    description:
        'Empirical comparison of sub-threshold superconducting d=5..7 surface codes, '
        'correlated syndrome decoding, and quasiparticle burst mitigation.',
    isDefaultLibrary: true,
    createdAt: DateTime.utc(2026, 12, 29, 4, 0),
  );

  static final List<ScholarSource> showcaseSources = [
    const ScholarSource(
      sourceId: 'src-nature-qec-2024',
      workspaceId: 'ws-qec-surface-codes-2026',
      kind: 'uploaded_pdf',
      title: 'Quantum error correction below the surface code threshold',
      doi: '10.1038/s41586-024-08449-y',
      provider: 'openalex',
      publisher: 'Nature Portfolio',
      publishedAt: '2024-12-09',
      authors: [
        ScholarAuthor(name: 'R. Acharya'),
        ScholarAuthor(name: 'D. Abanin'),
      ],
      accessLevel: 'user_provided',
      license: 'CC-BY-4.0',
      contentSha256:
          '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08',
      ingestionStatus: 'indexed',
      chunkCount: 48,
    ),
    const ScholarSource(
      sourceId: 'src-arxiv-neural-decoder',
      workspaceId: 'ws-qec-surface-codes-2026',
      kind: 'scholarly_record',
      title:
          'Accurate neural network decoding of surface codes for quantum memory',
      doi: '10.1038/s41586-024-08148-8',
      provider: 'arxiv',
      publisher: 'arXiv / Nature',
      publishedAt: '2024-11-20',
      openAccessUrl: 'https://arxiv.org/pdf/2310.05900',
      authors: [
        ScholarAuthor(name: 'J. Bausch'),
        ScholarAuthor(name: 'T. Senior'),
      ],
      accessLevel: 'full_text',
      license: 'CC-BY-4.0',
      ingestionStatus: 'indexed',
      chunkCount: 36,
    ),
    const ScholarSource(
      sourceId: 'src-prx-burst-mitigation',
      workspaceId: 'ws-qec-surface-codes-2026',
      kind: 'scholarly_record',
      title:
          'Overcoming correlated cosmic-ray bursts in superconducting lattices',
      doi: '10.1103/PRXQuantum.5.030322',
      provider: 'crossref',
      publisher: 'APS PRX Quantum',
      publishedAt: '2024-08-14',
      authors: [
        ScholarAuthor(name: 'M. McEwen'),
        ScholarAuthor(name: 'K. Satzinger'),
      ],
      accessLevel: 'abstract',
      license: 'CC-BY-4.0',
      ingestionStatus: 'indexed',
      chunkCount: 22,
    ),
  ];

  static final List<EvidenceSpanItem> showcaseEvidence = [
    const EvidenceSpanItem(
      evidenceId: 'ev-p4-lambda-suppression',
      sourceId: 'src-nature-qec-2024',
      page: 4,
      section: 'Results · Sub-threshold scaling',
      startOffset: 1120,
      endOffset: 1485,
      modality: 'text',
      extractionMethod: 'pypdf_native',
      confidence: 0.98,
      text:
          'Scaling the superconducting surface code memory from distance d=3 to d=5 and d=7 '
          'suppresses the logical error per cycle by a factor of Lambda = 2.14 +/- 0.02, '
          'demonstrating exponential error suppression below threshold across 10^6 cycles.',
    ),
    const EvidenceSpanItem(
      evidenceId: 'ev-p4-fig2b-visual',
      sourceId: 'src-nature-qec-2024',
      page: 4,
      section: 'Figure 2b · Visual analysis',
      startOffset: 1490,
      endOffset: 1810,
      modality: 'figure',
      extractionMethod: 'gemini_visual_analysis',
      confidence: 0.94,
      text:
          '[Visual analysis] Log-linear sweep plot of logical error per cycle epsilon_L '
          'versus syndrome rounds up to 10^6: d=7 trace (0.143% per cycle) remains strictly '
          'below d=5 (0.302%) and physical qubit T1/T2 decay curve.',
    ),
    const EvidenceSpanItem(
      evidenceId: 'ev-p12-neural-latency',
      sourceId: 'src-arxiv-neural-decoder',
      page: 12,
      section: 'Real-time decoding benchmarks',
      startOffset: 410,
      endOffset: 780,
      modality: 'table',
      extractionMethod: 'pypdf_native',
      confidence: 0.93,
      text:
          'Transformer-recurrent neural ensemble decoders lower logical error rates by 18% '
          'relative to minimum-weight perfect matching (MWPM) at d=5 and d=7, while hardware '
          'FPGA synthesis maintains <1.1 us cycle latency up to d=7 (d>=11 evaluated offline).',
    ),
    const EvidenceSpanItem(
      evidenceId: 'ev-p9-cosmic-bursts',
      sourceId: 'src-prx-burst-mitigation',
      page: 9,
      section: 'Correlated quasiparticle events',
      startOffset: 880,
      endOffset: 1210,
      modality: 'text',
      extractionMethod: 'pypdf_native',
      confidence: 0.96,
      text:
          'High-energy substrate impacts generate correlated quasiparticle bursts spanning '
          'millimeter radii every ~10 seconds, violating uncorrelated Pauli noise assumptions '
          'and requiring multi-level leakage reset alongside gap engineering.',
    ),
  ];

  static final ScholarThread showcaseThread = ScholarThread(
    threadId: 'thr-qec-scaling-01',
    workspaceId: 'ws-qec-surface-codes-2026',
    title: 'Distance-7 logical error suppression & decoder latency',
    messageCount: 2,
    createdAt: DateTime.utc(2026, 12, 29, 4, 15),
  );

  static final List<ScholarMessage> showcaseMessages = [
    ScholarMessage(
      messageId: 'msg-01',
      threadId: 'thr-qec-scaling-01',
      role: 'user',
      content:
          'How does logical error suppression scale from d=5 to d=7 surface codes, and what limits long-horizon stability?',
      createdAt: DateTime.utc(2026, 12, 29, 4, 15),
    ),
    ScholarMessage(
      messageId: 'msg-02',
      threadId: 'thr-qec-scaling-01',
      role: 'assistant',
      providerUsed: 'gemini',
      modelUsed: 'gemini-2.5-flash',
      latencyMs: 38,
      content:
          'Below the physical error threshold, increasing surface-code distance from d=5 to d=7 '
          'suppresses logical error per cycle by a factor of Lambda = 2.14 +/- 0.02, lowering the '
          'per-cycle logical error to 0.143% across 10^6 syndrome extraction rounds [1].\n\n'
          'Neural ensemble decoders improve accuracy by 18% over MWPM while meeting sub-1.1 us '
          'real-time cryogenic cycle budgets up to d=7 [2]. However, long-horizon memory lifetime '
          'is bounded by correlated substrate quasiparticle bursts (~0.1 Hz), which violate '
          'memoryless Pauli assumptions and require active multi-level leakage reset [3].',
      citations: const [
        ScholarCitation(
          index: 1,
          sourceId: 'src-nature-qec-2024',
          filename: 'Acharya et al. (Nature 2024)',
          page: 4,
          section: 'Results & Fig. 2b',
          excerpt:
              'Scaling the superconducting surface code memory from d=5 to d=7 suppresses logical error per cycle by Lambda = 2.14 +/- 0.02.',
        ),
        ScholarCitation(
          index: 2,
          sourceId: 'src-arxiv-neural-decoder',
          filename: 'Bausch et al. (Neural QEC 2024)',
          page: 12,
          section: 'Real-time decoding benchmarks',
          excerpt:
              'Neural ensemble decoders lower logical error rates by 18% relative to MWPM while maintaining <1.1 us FPGA cycle latency at d<=7.',
        ),
        ScholarCitation(
          index: 3,
          sourceId: 'src-prx-burst-mitigation',
          filename: 'McEwen et al. (PRX Quantum 2024)',
          page: 9,
          section: 'Correlated quasiparticle events',
          excerpt:
              'High-energy substrate impacts generate correlated quasiparticle bursts every ~10 s, violating uncorrelated Pauli noise models.',
        ),
      ],
      createdAt: DateTime.utc(2026, 12, 29, 4, 15, 2),
    ),
  ];

  static final ScholarResearchRun showcaseRun = ScholarResearchRun(
    runId: 'run-qec-synthesis-001',
    workspaceId: 'ws-qec-surface-codes-2026',
    question:
        'Synthesize peer-reviewed evidence on sub-threshold d=7 surface code scaling, real-time neural decoders, and correlated burst floors.',
    maxSources: 15,
    maxToolCalls: 18,
    maxRuntimeSeconds: 600,
    status: 'completed',
    subQuestions: const [
      'Empirical Lambda error-suppression factor from d=5 to d=7 below threshold',
      'Hardware cycle-latency envelopes of neural vs MWPM syndrome decoders',
      'Failure modes of stationary Pauli models under cosmic-ray substrate bursts',
    ],
    reflectionRounds: 2,
    createdAt: DateTime.utc(2026, 12, 29, 4, 10),
    updatedAt: DateTime.utc(2026, 12, 29, 4, 11, 18),
  );

  static final List<ScholarRunEvent> showcaseEvents = [
    ScholarRunEvent(
      eventId: 1,
      eventType: 'planning_completed',
      payload: const {
        'message': 'Decomposed inquiry into 3 falsifiable sub-questions',
      },
      createdAt: DateTime.utc(2026, 12, 29, 4, 10, 4),
    ),
    ScholarRunEvent(
      eventId: 2,
      eventType: 'discovery_completed',
      payload: const {
        'message':
            'Queried OpenAlex, Crossref & arXiv -> 29 candidates deduplicated by DOI',
      },
      createdAt: DateTime.utc(2026, 12, 29, 4, 10, 19),
    ),
    ScholarRunEvent(
      eventId: 3,
      eventType: 'evidence_indexed',
      payload: const {
        'message':
            'Hybrid pgvector HNSW (768-D) + tsvector GIN RRF (k=60) ranked top 12 spans',
      },
      createdAt: DateTime.utc(2026, 12, 29, 4, 10, 44),
    ),
    ScholarRunEvent(
      eventId: 4,
      eventType: 'reflection_verified',
      payload: const {
        'message':
            'Reflection round 2 audited 4 claims against located evidence IDs (0 fabricated IDs)',
      },
      createdAt: DateTime.utc(2026, 12, 29, 4, 11, 12),
    ),
  ];

  static final ScholarPaperDraft showcaseDraft = ScholarPaperDraft(
    draftId: 'drf-qec-review-v1',
    workspaceId: 'ws-qec-surface-codes-2026',
    runId: 'run-qec-synthesis-001',
    title:
        'Sub-Threshold Surface Code Scaling and Correlated Syndrome Decoding: A Grounded Synthesis',
    version: 1,
    reviewStatus: 'needs_review',
    sections: const [
      ScholarPaperSection(
        heading: '1. Exponential Error Suppression Below Threshold',
        content:
            'Recent superconducting planar memory experiments confirm exponential suppression of logical '
            'errors as code distance increases from d=3 to d=5 and d=7. Across 10^6 syndrome extraction '
            'cycles, distance-7 arrays achieve a suppression factor of Lambda = 2.14 +/- 0.02 per step, '
            'extending logical lifetime past break-even.',
        claimIds: ['clm-01'],
      ),
      ScholarPaperSection(
        heading: '2. Real-Time Neural vs Graph-Matching Decoders',
        content:
            'Recurrent-transformer neural decoders exploit multi-round syndrome correlations to reduce '
            'logical error rates by 18% compared to MWPM. However, hardware synthesis within the 1.1 us '
            'superconducting cycle budget is currently demonstrated only up to d=7, leaving d>=11 '
            'real-time routing an open systems problem.',
        claimIds: ['clm-02'],
      ),
      ScholarPaperSection(
        heading: '3. Correlated Quasiparticle Bursts & Leakage Reset',
        content:
            'Stationary, uncorrelated Pauli noise models fail to predict observed logical error floors '
            'because ionizing impacts trigger millimeter-scale quasiparticle bursts every ~10 seconds. '
            'Sustaining fault tolerance requires pairing active multi-level leakage removal with phonon-gap engineering.',
        claimIds: ['clm-03', 'clm-04'],
      ),
    ],
    claims: const [
      ScholarClaim(
        claimId: 'clm-01',
        text:
            'Scaling surface codes from d=5 to d=7 suppresses logical error per cycle by Lambda = 2.14 +/- 0.02 across 10^6 cycles.',
        evidenceIds: ['ev-p4-lambda-suppression', 'ev-p4-fig2b-visual'],
        supportStatus: ClaimSupport.supported,
      ),
      ScholarClaim(
        claimId: 'clm-02',
        text:
            'Neural ensemble decoders achieve 18% lower logical error than MWPM within a <1.1 us cycle budget up to d=7, while d>=11 hardware routing remains unverified.',
        evidenceIds: ['ev-p12-neural-latency'],
        supportStatus: ClaimSupport.partial,
      ),
      ScholarClaim(
        claimId: 'clm-03',
        text:
            'Memoryless uncorrelated Pauli noise models accurately bound long-horizon superconducting surface-code error floors.',
        evidenceIds: ['ev-p9-cosmic-bursts', 'ev-p4-lambda-suppression'],
        supportStatus: ClaimSupport.contradicted,
      ),
      ScholarClaim(
        claimId: 'clm-04',
        text:
            'Topological color codes on neutral-atom arrays outperform superconducting d=7 lattices at room-temperature control.',
        evidenceIds: [],
        supportStatus: ClaimSupport.unsupported,
      ),
    ],
  );

  static final List<OrchestratorSlot> showcaseSlots = [
    const OrchestratorSlot(
      slotId: 'gemini-primary-01',
      provider: 'gemini',
      model: 'gemini-2.5-flash',
      tier: 'quality',
      maskedKey: 'AIza••••9Q2k',
      rpmUsed: 3,
      rpmLimit: 15,
      tpmUsed: 42000,
      tpmLimit: 250000,
      rpdUsed: 84,
      rpdLimit: 1500,
      utilizationPct: 5.6,
      status: 'healthy',
      ewmaLatencyMs: 38,
      totalCalls: 84,
      total429s: 0,
    ),
    const OrchestratorSlot(
      slotId: 'gemini-vision-02',
      provider: 'gemini',
      model: 'gemini-2.5-flash-lite',
      tier: 'fast',
      maskedKey: 'AIza••••4M7p',
      rpmUsed: 5,
      rpmLimit: 30,
      tpmUsed: 31000,
      tpmLimit: 250000,
      rpdUsed: 112,
      rpdLimit: 1500,
      utilizationPct: 7.5,
      status: 'healthy',
      ewmaLatencyMs: 24,
      totalCalls: 112,
      total429s: 0,
    ),
    const OrchestratorSlot(
      slotId: 'groq-lpu-01',
      provider: 'groq',
      model: 'llama-3.3-70b-versatile',
      tier: 'quality',
      maskedKey: 'gsk_••••8Vx1',
      rpmUsed: 11,
      rpmLimit: 30,
      tpmUsed: 48000,
      tpmLimit: 120000,
      rpdUsed: 190,
      rpdLimit: 1000,
      utilizationPct: 19.0,
      status: 'healthy',
      ewmaLatencyMs: 19,
      totalCalls: 190,
      total429s: 0,
    ),
    const OrchestratorSlot(
      slotId: 'cerebras-wafer-01',
      provider: 'cerebras',
      model: 'llama-3.3-70b',
      tier: 'fast',
      maskedKey: 'csk-••••3Tz9',
      rpmUsed: 26,
      rpmLimit: 30,
      tpmUsed: 52000,
      tpmLimit: 60000,
      rpdUsed: 410,
      rpdLimit: 1000,
      utilizationPct: 41.0,
      status: 'near_limit',
      ewmaLatencyMs: 14,
      totalCalls: 410,
      total429s: 1,
    ),
  ];
}
