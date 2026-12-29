# SYNQRA Scholar — Ground-Up Studio Design System (`MASTER.md`)

> **Source of Truth:** Synthesized via `ui-ux-pro-max`, `frontend-design` (two-pass anti-cliché studio critique), `web-design-guidelines`, and `aura-check`.
> Check `design-system/synqra-scholar/pages/<page>.md` first for page-specific overrides; otherwise apply this master specification across Web, macOS, iOS, and Android.

---

## 1. Visual Direction & Anti-Cliché Studio Rationale

- **Platform Split Decision (v3):**
  - **Web (`RAG/web` React + Vite at `http://127.0.0.1:18421/`):** Preserved as-is on desktop/web for native semantic DOM, SEO, and wide multi-column tables.
  - **Mobile (`Flutter-Project` iOS / Android):** Built around the user-selected `2 · 2 · 2 · 5` architectural infographics (`ProvenanceMapGraphic`, `LiteratureConstellationGraphic`, `DivergingEvidenceButterflyGraphic`, and `DualCustodyPrivacySplit`), using `400`-weight editorial serif (`Iowan Old Style` / `Palatino`), `1px` ledger rules, `2px` active top indicators, `3px`–`6px` crisp architectural corners (zero squircles), and strictly theme-native monochromatic `ScholarActionButton` CTAs (**Warm Alabaster `#F8FAFC` → `#E2E8F0` with `#060A12` ink** on Obsidian Dark; **Deep Obsidian Ink `#1F262E` → `#11161C` with `#F7F7F4` vellum text** on Archival Vellum Light). **Permanent Ban:** Zero corporate/Tailwind blue (`#2563EB` / `#3B82F6`) anywhere in the UI.
- **What We Explicitly Rejected (`frontend-design` Pass 2):**
  - Rejected generic AI warm-terracotta (`#F4F1EA` + `#D97757`), neon-on-black terminal clichés, emoji icons (`☀️`/`🌙`), military cosplay copy (`"CLAIM CLEARANCE"` / `"ISSUE DOSSIER"`), and layout-shifting hover transforms.
- **Our Signature Hook (`aura-check`):**
  1. **Live Claim-to-Evidence Provenance Spine:** Every synthesized claim (`Supported`, `Partial`, `Contradicted`, `Unsupported`) links directly to an inspectable Evidence Span (`page`, `section`, `char offsets`, `Native Text` vs `Gemini Visual Figure`, `DOI`, `SHA-256`) in a pinned side-gutter on desktop (`>=1024px`) or modal sheet on mobile (`<640px`).
  2. **Zero-Credit (`$0.00`) Multi-Provider Slot Pulse:** Real-time header & diagnostics telemetry showing active provider/model (`Gemini`, `Groq`, `Cerebras`, `OpenRouter`), RPM/TPM headroom (`85%` auto-shift), EWMA latency (`tabular-nums`), W3C `traceparent` spans, and Dual-Mode BYOK (`X-SYNQRA-BYOK` ephemeral session vs `AES-256-GCM` server vault).

---

## 2. Semantic Color Tokens (WCAG AA >= 4.5:1 Verified in Both Modes)

### Light Theme — *Mineral Vellum Folio*
| Semantic Role | Hex | Contrast / Usage |
|---|---|---|
| `canvas` | `#F6F8FB` | Cool mineral paper background |
| `surface` | `#FFFFFF` | Primary manuscript & workspace sheets |
| `surfaceSubtle` | `#EEF2F7` | Filter rails, code/locator wells, secondary pills |
| `ink` | `#0F172A` | Primary body & headings (`16.8:1` on `#FFFFFF`) |
| `inkSecondary` | `#475569` | Metadata, secondary labels (`7.5:1` on `#FFFFFF`) |
| `border` | `#CBD5E1` | Structural `1px` dividers (`>=3:1` control boundaries) |
| `primary` | `#1D4ED8` | Prussian scholarly cobalt actions & active focus rings |
| `onPrimary` | `#FFFFFF` | Button foreground |
| `provenance` | `#B45309` | Citation chips `[1 · p.4]` & archival highlights |
| `supported` | `#047857` | Verified claim & healthy slot status |
| `partial` | `#B45309` | Partial support / warming slot status |
| `contradicted` | `#B91C1C` | Contradicted claim / error / destructive |

### Dark Theme — *Observatory Slate*
| Semantic Role | Hex | Contrast / Usage |
|---|---|---|
| `canvas` | `#090D16` | Deep observatory slate background |
| `surface` | `#111827` | Primary workspace & manuscript panels |
| `surfaceSubtle` | `#1E293B` | Secondary wells, input fields, code blocks |
| `ink` | `#F8FAFC` | Primary text (`17.4:1` on `#111827`) |
| `inkSecondary` | `#94A3B8` | Secondary metadata (`6.4:1` on `#111827`) |
| `border` | `#334155` | Crisp structural `1px` dividers |
| `primary` | `#3B82F6` | High-legibility cobalt primary CTA & focus ring |
| `onPrimary` | `#FFFFFF` | Primary button foreground |
| `provenance` | `#F59E0B` | Citation chips `[1 · p.4]` & DOI badges |
| `supported` | `#10B981` | Verified claim & healthy slot status |
| `partial` | `#F59E0B` | Partial support / near-limit slot |
| `contradicted` | `#EF4444` | Contradicted claim / cooldown / destructive |

---

## 3. Typography & Numeric Discipline

- **Display & Manuscript Headings:** `Crimson Pro` (fallback `Georgia`, serif) — scholarly authority, tight `-0.015em` tracking on `20px–28px` titles, generous `1.55` line-height on long-form literature drafts (`<= 76ch` max reading measure).
- **Interface & Controls:** `Plus Jakarta Sans` / `Inter` (system UI sans fallback) — clean sentence-case labels, `14px–15px` base UI text, `12px` minimum micro-label floor.
- **Telemetry, DOIs & Locators:** `JetBrains Mono` with `FontFeature.tabularFigures()` — aligned latencies (`38 ms`), chunk counts, `traceparent` IDs, `SHA-256` digests, and `[1 · p.4]` badges.

---

## 4. Adaptive Breakpoints & Spacing (`4/8dp` Rhythm)

- **`< 640px` (Mobile Portrait):** Bottom `NavigationBar` (`4` core destinations: `Library`, `Ask`, `Research`, `Orchestrator`) + safe-area insets + modal bottom sheets for Evidence Spans & BYOK Vault. Zero horizontal overflow (`375x812` verified).
- **`640px – 1023px` (Tablet / Compact Web):** Left `NavigationRail` (`72px`) + single master workspace with slide-over Evidence inspector.
- **`>= 1024px` (Desktop Web / macOS):** Expanded Workspace Header + Left `NavigationRail` + **2-Pane / 3-Pane Master-Detail Split** (e.g., Thread/Sources + Manuscript/Stream + Live Pinned Provenance Gutter).
- **Touch & Keyboard:** Minimum `48x48dp` interactive hit targets, visible focus rings, `Escape` modal dismissal, `Enter`/`Cmd+Enter` send, paste never blocked on auth/BYOK inputs, `MediaQuery.disableAnimationsOf(context)` honored everywhere.
