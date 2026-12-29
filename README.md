<div align="center">

<img src="docs/screenshots/scholar/logo_provenance_folio.png" width="96" height="96" alt="SYNQRA Scholar — Provenance Folio Aperture Logo" />

# SYNQRA Scholar

### Verifiable Scientific Literature Discovery, Hybrid `pgvector + tsvector` RAG & Page-Level Provenance Studio

*Every synthesized claim traced to the exact PDF page and character offset. Zero hallucinated citations. Zero mandatory cloud cost.*

---

<!-- CI, Quality & Live Docs -->
<p align="center">
  <a href="https://github.com/nithishkumar2022020/Synqra/actions/workflows/flutter-ci.yml"><img src="https://github.com/nithishkumar2022020/Synqra/actions/workflows/flutter-ci.yml/badge.svg?branch=Develop" alt="Flutter CI" /></a>
  <a href="https://github.com/nithishkumar2022020/Synqra/actions/workflows/deploy-docs.yml"><img src="https://github.com/nithishkumar2022020/Synqra/actions/workflows/deploy-docs.yml/badge.svg" alt="Deploy MkDocs" /></a>
  <a href="test/scholar_mobile_2225_test.dart"><img src="https://img.shields.io/badge/Tests-91%20Passing-10B981?style=flat-square&logo=checkmarx&logoColor=white" alt="91 Passing Tests" /></a>
  <a href="lib/core/theme/scholar_theme.dart"><img src="https://img.shields.io/badge/Accessibility-WCAG%202.2%20AA%20%C2%B7%201.6x%20Type-22D3EE?style=flat-square" alt="WCAG 2.2 AA & 1.6x Dynamic Type" /></a>
  <a href="https://nithishkumar2022020.github.io/Synqra/"><img src="https://img.shields.io/badge/Docs-MkDocs%20Material-0C121E?style=flat-square&logo=materialformkdocs&logoColor=10B981" alt="MkDocs Documentation" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-F8FAFC?style=flat-square" alt="MIT License" /></a>
</p>

<!-- Platform, Stack & Infrastructure Tags -->
<p align="center">
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.41+-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter 3.41+" /></a>
  <a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-3.7+-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart 3.7+" /></a>
  <img src="https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web%20%7C%20macOS-0C121E?style=for-the-badge&logo=googlechrome&logoColor=22D3EE" alt="Android | iOS | Web | macOS" />
  <img src="https://img.shields.io/badge/Backend-FastAPI%20%2B%20SSE-009688?style=for-the-badge&logo=fastapi&logoColor=white" alt="FastAPI + SSE" />
  <img src="https://img.shields.io/badge/Retrieval-PostgreSQL%2016%20pgvector%20%2B%20RRF-336791?style=for-the-badge&logo=postgresql&logoColor=white" alt="PostgreSQL 16 pgvector + tsvector RRF" />
  <img src="https://img.shields.io/badge/Auth-Firebase%20%2B%20Dual%20BYOK-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" alt="Firebase Auth + Dual BYOK" />
  <img src="https://img.shields.io/badge/Telemetry-W3C%20OpenTelemetry%20%2B%20CloudWatch-F59E0B?style=for-the-badge&logo=opentelemetry&logoColor=black" alt="W3C OpenTelemetry + AWS CloudWatch" />
  <img src="https://img.shields.io/badge/Cost%20Floor-%240.00%20Free%20Pool-10B981?style=for-the-badge" alt="$0.00 Free-Tier Pool" />
</p>

<!-- Searchable Topic Tags -->
<p align="center">
  <code>#rag</code> · <code>#scientific-research</code> · <code>#citation-verification</code> · <code>#flutter</code> · <code>#dart</code> · <code>#fastapi</code> · <code>#pgvector</code> · <code>#reciprocal-rank-fusion</code> · <code>#multi-agent-synthesis</code> · <code>#byok</code> · <code>#aes-256-gcm</code> · <code>#opentelemetry</code> · <code>#w3c-traceparent</code> · <code>#zero-cost-ai</code> · <code>#wcag-aa</code>
</p>

</div>

---

## Table of Contents

1. [Overview & Cross-Platform Ecosystem](#-1-overview--cross-platform-ecosystem)
2. [Website Snapshots — Desktop Research Web Studio](#-2-website-snapshots--desktop-research-web-studio)
3. [Mobile & Companion App Snapshots — Obsidian Dark & Archival Vellum Light](#-3-mobile--companion-app-snapshots--obsidian-dark--archival-vellum-light)
4. [Brand Identity, Cold-Boot Calibration & Sad-Path Motion System](#-4-brand-identity-cold-boot-calibration--sad-path-motion-system)
5. [System Architecture & Multi-Agent Verification Pipeline](#-5-system-architecture--multi-agent-verification-pipeline)
6. [Interactive Scientific Infographics (`2 · 2 · 2 · 5` Spec)](#-6-interactive-scientific-infographics-2--2--2--5-spec)
7. [Swiss-Editorial Design System & Accessibility Guardrails](#-7-swiss-editorial-design-system--accessibility-guardrails)
8. [Repository Structure & `/api/v1/*` Contract](#-8-repository-structure--apiv1-contract)
9. [Quick Start — Physical Device, Emulators, Web & Local Backend](#-9-quick-start--physical-device-emulators-web--local-backend)
10. [Testing, Accessibility Audit & CI Pipeline (`91/91` Passing)](#-10-testing-accessibility-audit--ci-pipeline-9191-passing)
11. [MkDocs Technical Documentation & License](#-11-mkdocs-technical-documentation--license)

---

## 🔬 1. Overview & Cross-Platform Ecosystem

Standard LLM wrappers fabricate DOIs, collapse contradictory findings into confident prose, stall on single-key `HTTP 429` rate limits, and force researchers to paste private API keys into opaque databases.

**SYNQRA Scholar** is engineered as a **peer-reviewed scientific instrument** rather than a chat wrapper. It pairs a **Desktop Research Web Studio** (`React + Vite`) with a native **Architectural Mobile & Multi-Platform App** (`Flutter` for Android, iOS, Web, and macOS) backed by a unified `FastAPI + PostgreSQL 16` verification engine:

- **5-Index Federated Literature Discovery**: Parallel fan-out across **OpenAlex**, **Crossref**, **arXiv**, **Semantic Scholar**, and **PubMed / Europe PMC** with canonical DOI + `SHA-256` deduplication and SSRF-safe open-access PDF ingestion (`pypdf` + `pypdfium2` visual figure/table captioning).
- **Single-Query Hybrid Vector + Lexical RRF**: Dense semantic embeddings (`pgvector` HNSW cosine) and exact scientific nomenclature/identifiers (`tsvector` GIN) live in the same ACID PostgreSQL table and fuse via **Reciprocal Rank Fusion** (`k = 60`) with zero dual-write drift.
- **Deterministic Page & Character-Offset Provenance**: Every inline citation chip (`[1 · p.4]`, `[2 · p.12]`) resolves to a verbatim primary-source excerpt, exact page number, and character span (`[chars 1120–1485]`).
- **Bounded Multi-Agent Research Synthesis & Human-in-the-Loop Gate**: Decomposes falsifiable questions (`QueryStrategist`), detects coverage gaps (`GapReflector`), audits every manuscript claim as **Supported**, **Partial**, **Contradicted**, or **Unsupported** (`ClaimAuditor`), and **locks publication export** (`Markdown`, `Word DOCX`, `LaTeX`, `BibTeX`) until a human researcher explicitly approves the draft.
- **`$0.00` Multi-Key Orchestrator & Dual-Custody BYOK**: Pre-emptively rotates across free-tier LLM slots (`Gemini 2.5 Flash`, `Flash-Lite`, `Groq Llama 3.3 70B`, `Cerebras`) at **85% RPM/TPM headroom**, while supporting both **zero-persistence TLS header keys** (`X-SYNQRA-BYOK`, never written to disk/DB) and **AES-256-GCM envelope-encrypted cloud vault keys**.

---

## 🌐 2. Website Snapshots — Desktop Research Web Studio

The desktop web application delivers wide-screen side-by-side claim auditing, multi-agent run replay traces, and live orchestrator pool telemetry.

### Hero & Live Claim ↔ Page-Span Verification Inspector
<p align="center">
  <a href="docs/screenshots/scholar/web_01_hero_provenance_inspector.png">
    <img src="docs/screenshots/scholar/web_01_hero_provenance_inspector.png" width="100%" alt="SYNQRA Scholar Website — Hero & Live Claim-to-Page-Span Verification Inspector" />
  </a>
</p>

### Interactive Demo, Multi-Agent `GapReflector`, Slot Pool & Dual-Mode BYOK Vault

| 01. Deterministic Claim Verification Ledger | 02. Multi-Agent Timeline & `GapReflector` Trace |
|:---:|:---:|
| <a href="docs/screenshots/scholar/web_02_interactive_demo_ledger.png"><img src="docs/screenshots/scholar/web_02_interactive_demo_ledger.png" width="100%" alt="Zero-Token Interactive Demo & Claim Verification Ledger" /></a> | <a href="docs/screenshots/scholar/web_03_agentic_run_replay.png"><img src="docs/screenshots/scholar/web_03_agentic_run_replay.png" width="100%" alt="7-Step Multi-Agent Run Replay & GapReflector" /></a> |
| **Zero-Token Paper Synthesis Demo**<br>Filter synthesized claims by `Supported`, `Partial`, or `Contradicted` and inspect bound primary-source spans with RRF scores and DOI links. | **Autonomous Coverage Gap Detection**<br>Step through `QueryStrategist → 5-Provider Discovery → GapReflector` follow-up queries backed by persisted JSON telemetry. |

| 03. 85%-Headroom Multi-Key LLM Slot Pool | 04. Dual-Mode BYOK Key Vault (`TLS` vs `AES-256-GCM`) |
|:---:|:---:|
| <a href="docs/screenshots/scholar/web_04_orchestrator_slot_pool.png"><img src="docs/screenshots/scholar/web_04_orchestrator_slot_pool.png" width="100%" alt="Live Multi-Key & Multi-Provider LLM Slot Pool" /></a> | <a href="docs/screenshots/scholar/web_05_dual_mode_byok_vault.png"><img src="docs/screenshots/scholar/web_05_dual_mode_byok_vault.png" width="100%" alt="Dual-Mode BYOK Key Vault & Orchestrator Studio" /></a> |
| **Zero Rate-Limit Stalls**<br>Live `GET /api/v1/public/orchestrator-health` telemetry with 85% sliding-window rotation and 1-click `Simulate 429 Failover` testing. | **Cryptographic Credential Isolation**<br>Side-by-side Mode 1 (`localStorage` + `X-SYNQRA-BYOK` TLS header) vs Mode 2 (`AES-256-GCM` sealed background worker vault). |

---

## 📱 3. Mobile & Companion App Snapshots — Obsidian Dark & Archival Vellum Light

Built in Flutter ([`lib/presentation/screens/scholar/`](lib/presentation/screens/scholar/)), the mobile companion translates the full research studio into a tactile, high-contrast handheld instrument verified on physical **Pixel 8 Pro** / **Pixel 9 Pro XL** (`448×997dp`), compact Android (`360×780 @ 1.6x` Dynamic Type), iPhone (`375×812`), and desktop split-pane (`1440×900`) viewports.

### Obsidian Dark Surface (`#060A12` — Primary Nocturne Studio)

| 01. Cold-Boot Calibration | 02. Auth & `$0.00` Showcase | 03. Sources & Constellation |
|:---:|:---:|:---:|
| <a href="docs/screenshots/scholar/app_00_bootup_sequence.png"><img src="docs/screenshots/scholar/app_00_bootup_sequence.png" width="250" alt="Cold-Boot Calibration Sequence" /></a> | <a href="docs/screenshots/scholar/app_01_auth_dark.png"><img src="docs/screenshots/scholar/app_01_auth_dark.png" width="250" alt="Auth Screen & Zero-Token Interactive Showcase" /></a> | <a href="docs/screenshots/scholar/app_02_sources_dark.png"><img src="docs/screenshots/scholar/app_02_sources_dark.png" width="250" alt="Sources Workspace & Literature Constellation" /></a> |
| **Path-Drawn Folio Boot**<br>1550ms Bezier mark trace, laser sweep & 3-stage RRF/OTel readiness bar (`Skip` enabled) | **Zero-Friction Entry**<br>1-tap `$0.00` interactive showcase + ruled `Sign in` / `Register` / `Device key` sheet | **Source Constellation**<br>Interactive orbital hub filtering `OpenAlex`, `arXiv`, `PubMed` & `Local PDFs` |

| 04. Ask & Provenance Map | 05. Verify & Evidence Butterfly | 06. Export Gate & `$0` Keys |
|:---:|:---:|:---:|
| <a href="docs/screenshots/scholar/app_03_ask_dark.png"><img src="docs/screenshots/scholar/app_03_ask_dark.png" width="250" alt="Grounded Ask & Page-Level Provenance Map" /></a> | <a href="docs/screenshots/scholar/app_04_verify_butterfly_dark.png"><img src="docs/screenshots/scholar/app_04_verify_butterfly_dark.png" width="250" alt="Verify Tab & Diverging Evidence Balance Butterfly Chart" /></a> | <a href="docs/screenshots/scholar/app_05_keys_dark.png"><img src="docs/screenshots/scholar/app_05_keys_dark.png" width="250" alt="Keys Tab — Dual-Custody Split & $0.00 Pool Routing" /></a> |
| **Bezier Provenance Map**<br>Links quantitative claims (`2.14×`, `1.1 µs`) directly to `Fig. 2b` slope & decoder tables | **Diverging Butterfly Chart**<br>Contrasts `-disputed/partial` (left) vs `+supporting` (right) spans per manuscript section | **Dual-Custody & Free Pool**<br>Toggle `Device-only key` vs `Encrypted vault`, inspect `Pool EWMA`, and trace W3C spans |

### Archival Vellum Light Surface (`#F7F7F4` — Daylight Paper Studio)

One tap on the header surface toggle switches the entire application into **Archival Vellum Light**, pairing warm archival paper (`#F7F7F4`) with Deep Charcoal Ink monochromatic CTAs (`#1F262E`) and WCAG `>= 3.0:1` ruled borders (`#848B94`):

| Sources (Vellum Light) | Ask (Vellum Light) | Verify (Vellum Light) | Keys (Vellum Light) |
|:---:|:---:|:---:|:---:|
| <a href="docs/screenshots/scholar/app_06_sources_light.png"><img src="docs/screenshots/scholar/app_06_sources_light.png" width="195" alt="Sources Tab — Archival Vellum Light" /></a> | <a href="docs/screenshots/scholar/app_07_ask_light.png"><img src="docs/screenshots/scholar/app_07_ask_light.png" width="195" alt="Ask Tab — Archival Vellum Light" /></a> | <a href="docs/screenshots/scholar/app_08_verify_light.png"><img src="docs/screenshots/scholar/app_08_verify_light.png" width="195" alt="Verify Tab — Archival Vellum Light" /></a> | <a href="docs/screenshots/scholar/app_09_keys_light.png"><img src="docs/screenshots/scholar/app_09_keys_light.png" width="195" alt="Keys Tab — Archival Vellum Light" /></a> |

---

## ✨ 4. Brand Identity, Cold-Boot Calibration & Sad-Path Motion System

Implemented in [`lib/presentation/widgets/scholar_brand_motion.dart`](lib/presentation/widgets/scholar_brand_motion.dart), every visual state in SYNQRA Scholar—from cold launch to network failure or claim quarantine—uses custom vector `CustomPainter` schematics rather than generic Material spinners:

| Provenance Folio Emblem (`1024×1024`) | Human-in-the-Loop Export Gate | Live Loading & 10 Sad-Path Animations |
|:---:|:---:|:---:|
| <a href="docs/screenshots/scholar/logo_provenance_folio.png"><img src="docs/screenshots/scholar/logo_provenance_folio.png" width="230" alt="SYNQRA Logo — Provenance Folio Aperture" /></a> | <a href="docs/screenshots/scholar/app_04b_verify_export_unlocked.png"><img src="docs/screenshots/scholar/app_04b_verify_export_unlocked.png" width="220" alt="Human-in-the-Loop Review Gate Unlocked" /></a> | <a href="docs/screenshots/scholar/app_10_loading_and_sad_paths.png"><img src="docs/screenshots/scholar/app_10_loading_and_sad_paths.png" width="220" alt="4 Loading Stages & 10 Edge-Case / Sad-Path Animations" /></a> |
| **The Provenance Folio Aperture**<br>Dog-ear archival sheet, `2.5px` emerald spine, manuscript rules, and S-curve provenance arc (`[■]` PDF span → `+` reticle → `[■]` verified claim). | **Governance Sign-Off**<br>Approving unlocks `Markdown`, `DOCX`, `LaTeX` & `BibTeX` (`Icons.lock_open_outlined`); rejecting triggers a crimson quarantine shutter. | **Zero Generic Spinners**<br>4 live stage cards (`[OCR · RRF]`, `[RADAR]`, `[SSE]`, `[PIPELINE]`) + 10 sad-path schematics & damped physics shudder. |

### Complete Sad-Path & Edge-Case Coverage
1. **`authRejected`**: One-shot `380ms` damped horizontal shudder + fractured crimson keyway on invalid credentials or rejected BYOK keys (`HTTP 401/403`).
2. **`networkOffline`**: Severed `[APP] ──✕── [API]` conduit with an animated emerald bypass arc routing seamlessly into deterministic `$0.00` showcase fixtures when FastAPI is unreachable.
3. **`rateLimit429`**: `85%` quota threshold gate deflecting packets off a throttled `[429]` provider slot onto healthy `$0` pool slots.
4. **`emptyFilterCluster`**: Rotating orbital radar sweeping an empty constellation sector (`0` matching sources in `PubMed` / filtered cluster) with 1-tap reset.
5. **`emptyCorpus`**: Open architectural folio blueprint with pulsing corner drop brackets when a new workspace has `0` indexed papers.
6. **`emptyInquiryThread`**: Dormant provenance bridge (`[?] ┄┄○┄┄ [p.1]`) when opening a fresh `+ New thread`.
7. **`unverifiedClaimSpan`**: Severed citation tether (`[clm] ╌✕╌ [?]`) inside the verification matrix when `0` workspace spans corroborate an `Unsupported` claim.
8. **`manuscriptQuarantined`**: Crimson lockdown bars + tactile attention shudder when a researcher clicks **`Reject draft`**, holding export until revised.
9. **`emptyVaultKeys`**: Pulsing zero-write local perimeter shield when `0` dedicated BYOK keys are stored.
10. **`emptyTraceBuffer`**: Live W3C oscilloscope baseline with traveling heartbeat blip when the OpenTelemetry ring buffer is cleared (`Clear spans`).
11. **Reduced-Motion & Deterministic Test Safety**: `ScholarMotionScope` automatically respects OS `MediaQuery.disableAnimations` and settles cleanly under `TestWidgetsFlutterBinding`.

---

## 🏗️ 5. System Architecture & Multi-Agent Verification Pipeline

```mermaid
flowchart TD
    subgraph Client["Flutter Mobile / Desktop / Web Studio + React Web"]
        UI["4-Module Studio Shell\nSources · Ask · Verify · Keys"]
        OTel["Client W3C traceparent\nRing Buffer & OTLP JSON"]
        BYOK["Dual-Custody BYOK\nLocal X-SYNQRA-BYOK | Vault"]
    end

    subgraph Discovery["Federated Scholarly Ingestion"]
        OA["5 Live Indices\nOpenAlex · Crossref · arXiv · S2 · PubMed"]
        PDF["SSRF-Safe PDF Parser\nSection Chunking + Figure/Table Analysis"]
    end

    subgraph Storage["PostgreSQL 16 Unified Hybrid Engine"]
        PGV["pgvector HNSW\nDense Semantic Cosine"]
        FTS["tsvector GIN\nExact Lexical & Formula Match"]
        RRF["Reciprocal Rank Fusion (k = 60)\nPage + Char-Offset Spans"]
        Vault["AES-256-GCM Envelope\nEncrypted BYOK Store"]
    end

    subgraph Agents["Bounded Multi-Agent Synthesis & Orchestrator"]
        Pool["85%-Headroom $0.00 Pool\nGemini · Groq · Cerebras · OpenRouter"]
        Pipe["QueryStrategist -> GapReflector ->\nPaperSynthesizer -> ClaimAuditor"]
        Gate["Human-in-the-Loop Review Gate\nMarkdown · DOCX · LaTeX · BibTeX"]
    end

    UI -->|"traceparent + Auth / BYOK"| Pool
    UI --> OTel
    BYOK --> Pool
    BYOK --> Vault
    OA --> PDF --> PGV & FTS
    PGV & FTS --> RRF
    RRF --> Pipe
    Pool --> Pipe --> Gate --> UI
```

### Single-Query Reciprocal Rank Fusion (`k = 60`)
Both dense semantic vectors and exact lexical tokens reside in the same PostgreSQL 16 table and fuse in a single query without external vector-DB synchronization drift:

$$\text{RRF}(d) = \frac{1}{60 + \text{rank}_{\text{HNSW}}(d)} + \frac{1}{60 + \text{rank}_{\text{FTS}}(d)}$$

---

## 📊 6. Interactive Scientific Infographics (`2 · 2 · 2 · 5` Spec)

Defined in [`lib/presentation/widgets/scholar_infographics.dart`](lib/presentation/widgets/scholar_infographics.dart), four interactive data-visualization primitives turn dense retrieval telemetry into scannable visual proof:

| Module | Widget | Visual & Interactive Behavior |
|---|---|---|
| **Sources** | `LiteratureConstellationGraphic` | Central `[N corpus]` hub wired to `OpenAlex`, `arXiv`, `PubMed`, and `Local PDFs` orbital nodes; tapping any node filters the bibliography ledger live (`[Show all]` resets). |
| **Ask** | `ProvenanceMapGraphic` | Top claim cards (`[Claim 01 · 99%]`, `[Claim 02 · HW]`) connected via color-coded Bezier S-curves (`Fig. 2b`, `Decoder table`) to miniature PDF slope plots and tabular specimens (`[p. 4 · 120–645]`). |
| **Verify** | `DivergingEvidenceButterflyGraphic` | Two-sided horizontal balance bars per manuscript section: crimson/amber left bars (`-disputed/partial spans`) vs emerald right bars (`+supporting spans`) around a central `0` spine. |
| **Keys** | `DualCustodyPrivacySplit` & `ZeroCostPoolLedgerGraphic` | Line-drawn architectural selector (`Device-only key` vs `Encrypted vault`) + ruled `$0.00` provider slot ledger with `85%`-tick quota bars and `Pool EWMA` latency bars. |

---

## 🎨 7. Swiss-Editorial Design System & Accessibility Guardrails

Codified in [`lib/core/theme/scholar_theme.dart`](lib/core/theme/scholar_theme.dart) and [`design-system/synqra-scholar/MASTER.md`](design-system/synqra-scholar/MASTER.md):

| Token Role | Obsidian Dark (`ScholarPalette.dark`) | Archival Vellum Light (`ScholarPalette.light`) | Purpose |
|---|---|---|---|
| `canvas` | `#060A12` | `#F7F7F4` | Primary workspace background |
| `surface` | `#0C121E` | `#FFFFFF` | Ruled ledger sheets & cards |
| `surfaceSubtle` | `#121B2B` | `#EFEFE9` | Nested specimens & secondary wells |
| `ink` / `inkSecondary` | `#F8FAFC` / `#94A3B8` | `#11161C` / `#525B65` | WCAG AA `>= 4.5:1` primary & secondary copy |
| `border` / `borderStrong` | `#1A253A` / `#586C8C` | `#E4E4DC` / `#848B94` | `1px` hairlines & WCAG 1.4.11 `>= 3.0:1` control borders |
| `ctaTop` → `ctaBottom` | `#F8FAFC` → `#E2E8F0` (`#060A12` ink) | `#1F262E` → `#11161C` (`#F7F7F4` ink) | Monochromatic theme-native primary CTAs |
| `supported` / `provenance` | `#10B981` / `#22D3EE` | `#047857` / `#0E7490` | Verified claims & PDF coordinate locators |
| `partial` / `contradicted` | `#F59E0B` / `#F43F5E` | `#A14807` / `#BE123C` | Quota/partial warnings & contradicted claims |

### Enforced Automated Design & Accessibility Rules
- **Editorial Typography**: `Newsreader` (`FontWeight.w400` strictly enforced on display headings) + `Inter`/system sans UI + `JetBrains Mono` (`FontFeature.tabularFigures()` on all metrics, latencies, offsets, and trace IDs).
- **Architectural Geometry**: Crisp `3px`–`6px` radii (`radiusSm = 3.0`, `radiusMd = 5.0`, `radiusLg = 6.0`) — zero bubbly squircles (`> 6px` banned by static test audit) and zero generic Tailwind blue (`#2563EB` / `#3B82F6` / `#1D4ED8` permanently banned by unit test).
- **Mobile Touch & Dynamic Type**: Every interactive target enforces `>= 48×48dp` with `2px` keyboard focus rings, single-stop `ExcludeSemantics`-backed screen-reader labels, and zero `RenderFlex` overflow across `320×640`, `360×780 @ 1.6x`, `375×812`, `412×915`, `448×997` (**Pixel 8 Pro / Pixel 9 Pro XL**), and `1440×900`.

---

## 📂 8. Repository Structure & `/api/v1/*` Contract

```text
Synqra/
├── lib/
│   ├── main.dart                                      # Firebase + OTel bootstrap & ScholarBootOverlay
│   ├── core/
│   │   ├── services/
│   │   │   ├── otel_telemetry_service.dart            # W3C traceparent generator & 60-span OTLP ring buffer
│   │   │   └── cloudwatch_service.dart                # SigV4 AWS CloudWatch dual-dispatch audit pipeline
│   │   └── theme/
│   │       └── scholar_theme.dart                     # Obsidian Dark & Archival Vellum tokens + ScholarActionButton
│   ├── domain/
│   │   └── models/scholar_models.dart                 # Workspaces, Sources, Citations, Runs, Drafts, BYOK & Slots
│   ├── data/
│   │   └── services/
│   │       ├── synqra_scholar_api_client.dart         # REST + SSE client (Authorization, X-SYNQRA-BYOK, traceparent)
│   │       └── scholar_showcase_fixtures.dart         # Deterministic $0.00 offline quantum-computing corpus fixtures
│   └── presentation/
│       ├── providers/scholar_studio_provider.dart     # Unified studio state machine & offline showcase fallback
│       ├── screens/scholar/
│       │   ├── scholar_auth_screen.dart               # Showcase entry + Sign in / Register / Device-key tabs
│       │   ├── adaptive_scholar_shell.dart            # Ruled mobile bottom tab bar (<640px) & desktop NavigationRail
│       │   ├── library_workspace_screen.dart          # Module 1: Sources, PDF upload, 5-index search & Constellation
│       │   ├── grounded_chat_screen.dart              # Module 2: SSE Grounded Ask, Provenance Map & Citation Sheet
│       │   ├── research_studio_screen.dart            # Module 3: Bounded Runs, Butterfly Chart, Claim Matrix & Export
│       │   └── orchestrator_vault_screen.dart         # Module 4: Dual BYOK Custody, $0 Pool Ledger & OTel Inspector
│       └── widgets/
│           ├── scholar_infographics.dart              # 2-2-2-5 CustomPainter & interactive scientific infographics
│           └── scholar_brand_motion.dart              # Logo mark, Cold-Boot overlay, Laser loaders & 10 Sad-Path states
├── test/
│   ├── scholar_mobile_2225_test.dart                  # Anti-slop, WCAG AA/1.4.11, 1.6x Dynamic Type & 448x997 suite
│   ├── scholar_brand_motion_test.dart                 # 1024px icon generator, Boot choreography & Sad-Path animation tests
│   └── scholar_studio_test.dart                       # Provider, API fallback, citation & export governance unit tests
├── docs/                                              # MkDocs Material technical chapters & app/website screenshots
├── design-system/synqra-scholar/                      # W3C DTCG tokens.json & MASTER.md specification
└── .github/workflows/                                 # Automated Flutter CI (format, analyze, test, APK) & MkDocs deploy
```

### Core Backend Endpoints (`SynqraScholarApiClient`)
| Method & Endpoint | Purpose | Headers |
|---|---|---|
| `GET /health` | Liveness & latency probe (triggers `$0.00` showcase fallback if offline) | `traceparent` |
| `GET /api/v1/workspaces` · `POST /api/v1/workspaces` | List & create isolated research workspaces | `Authorization`, `traceparent` |
| `POST /api/v1/sources/upload` · `POST /api/v1/discovery/search` | Ingest multipart PDFs & query 5 scholarly indices | `Authorization`, `X-SYNQRA-BYOK`, `traceparent` |
| `POST /api/v1/chat/threads/{id}/messages/stream` | Stream SSE grounded synthesis tokens + page-level citations | `Authorization`, `X-SYNQRA-BYOK`, `traceparent` |
| `POST /api/v1/research/runs` · `GET /api/v1/research/runs/{id}` | Launch & poll bounded multi-agent synthesis runs | `Authorization`, `X-SYNQRA-BYOK`, `traceparent` |
| `POST /api/v1/drafts/{id}/review` · `GET /api/v1/drafts/{id}/export` | Approve/reject human review gate & export `.md`/`.docx`/`.tex`/`.bib` | `Authorization`, `traceparent` |
| `GET /api/v1/public/orchestrator-health` · `POST /api/v1/byok/verify` | Inspect `$0` slot pool telemetry & verify/seal BYOK credentials | `Authorization`, `X-SYNQRA-BYOK`, `traceparent` |

---

## 🚀 9. Quick Start — Physical Device, Emulators, Web & Local Backend

### Prerequisites
- **Flutter SDK**: `>= 3.41.0` (Dart `>= 3.7.0`)
- **Platforms**: Android (`API 24+`), iOS (`14+`), Web (`Chrome` / `Edge`), or macOS Desktop
- *(Optional)* Local `FastAPI` backend on `http://localhost:8000` — **not required** to explore the app, as SYNQRA includes a complete **Zero-Token Interactive Showcase** offline fallback!

### 1. Clone & Install Dependencies
```bash
git clone https://github.com/nithishkumar2022020/Synqra.git
cd Synqra
flutter pub get
```

### 2. Launch on Connected Phone, Emulator, Web, or Desktop
```bash
# List connected physical devices (e.g. Pixel 8 Pro) or emulators
flutter devices

# Run on physical Android / iOS device or booted simulator
flutter run -d <device-id>

# Run in Chrome (mobile or desktop viewport)
flutter run -d chrome

# Point at a custom FastAPI backend URL (defaults to http://localhost:8000 with $0 showcase fallback)
flutter run --dart-define=SCHOLAR_API_URL=https://synqra-api.duckdns.org
```

### 3. Build Release Artifacts
```bash
# Android Debug / Release APK
flutter build apk --debug
flutter build apk --release

# Production Web Bundle (CanvasKit / Wasm-ready)
flutter build web --release
```

---

## 🧪 10. Testing, Accessibility Audit & CI Pipeline (`91/91` Passing)

Every push and pull request runs [`.github/workflows/flutter-ci.yml`](.github/workflows/flutter-ci.yml) on Ubuntu with JDK 17 + Flutter Stable:

```bash
# 1. Strict formatting check (0 unformatted files allowed)
dart format --output=none --set-exit-if-changed lib/core lib/data lib/domain lib/presentation test

# 2. Static analysis (0 errors, 0 warnings, 0 lints)
flutter analyze

# 3. Full 91-test unit, widget, accessibility, Dynamic Type & motion suite
flutter test --reporter expanded
```

**What the 91 automated tests verify:**
- **Theme & Anti-Slop Contrast Audit**: Zero banned Tailwind blues, `borderRadius <= 6px`, `FontWeight.w400` serif headings, WCAG AA `>= 4.5:1` text contrast, and WCAG 1.4.11 `>= 3.0:1` `borderStrong` contrast in both Obsidian Dark and Archival Vellum Light.
- **Multi-Viewport & `1.6x` Dynamic Type Matrix**: Zero `RenderFlex` overflows across `320×640`, `360×780 @ 1.6x`, `375×812`, `412×915`, `448×997` (**Pixel 8 Pro / Pixel 9 Pro XL**), and `1440×900` across Auth + all 4 studio modules.
- **Interactive Infographic & Governance Flows**: Constellation cluster filtering, Provenance Map span selection, Diverging Butterfly section highlighting, `Approve draft` (`Icons.lock_open_outlined`) vs `Reject draft` quarantine lock, and single-stop TalkBack/VoiceOver semantics on `DualCustodyPrivacySplit`.
- **Brand Identity & Motion Suite**: `1024×1024` vector icon generation, 3-stage `ScholarBootOverlay` choreography (`Skip` + `Replay boot`), all 4 `ScholarLoadingStageCard` variants, and all 10 `ScholarEdgeKind` sad-path schematics.

---

## 📚 11. MkDocs Technical Documentation & License

In-depth architectural chapters remain available via **MkDocs Material**:

- **Live Documentation Site**: [https://nithishkumar2022020.github.io/Synqra/](https://nithishkumar2022020.github.io/Synqra/)
- **Local Preview**:
  ```bash
  pip install -r requirements-docs.txt
  mkdocs serve
  ```
- **Chapters**: [Application Canvases](docs/canvases.md) · [Architecture Blueprint](docs/architecture.md) · [Authentication](docs/auth.md) · [Telemetry](docs/cloudwatch.md) · [API Contract](docs/api.md) · [Design System](docs/design-system.md) · [Getting Started](docs/getting-started.md) · [Testing & QA](docs/testing.md)

### License
Distributed under the **MIT License**. See [`LICENSE`](LICENSE) for full terms.
