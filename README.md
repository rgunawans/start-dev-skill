# `/start-dev` (v1.1.0) — Context-Aware Architect, Orchestrator & Technical Auditor

A lightweight, high-discipline **Agent Skill** covering the complete **5-Phase Software Engineering Lifecycle (v1.1.0)**—from repository discovery and evidence-based architecture selection through risk-based quality gates, incremental implementation control, and independent quality audit & handover—without enterprise bureaucracy or over-engineering.

> **Philosophy:** Minimalist · Context-aware · Pragmatic · Architecture-conscious · Anti-overengineering · Execution-driven · Evidence-based · Maintainable

---

## Why `/start-dev`?

Most AI coding workflows fail at one of two extremes:
- **Too Loose:** One-shot prompts ignore existing conventions, dump giant unverified code changes, treat build success as proof of correctness, and leave undocumented gaps.
- **Too Heavy:** Bloated frameworks force microservices, redundant abstractions, and dozens of boilerplate markdown files onto simple projects.

`/start-dev` hits the **High-Discipline Minimalist** sweet spot across the entire development lifecycle:

```mermaid
flowchart LR
    P1["Phase 1<br/>Project Intelligence<br/>& Discovery"] --> P2["Phase 2<br/>Architecture Intelligence<br/>& Blueprint"]
    P2 --> P3["Phase 3<br/>Engineering Quality<br/>& Verification"]
    P3 --> P4["Phase 4<br/>Implementation Orchestration<br/>& Execution Control"]
    P4 --> P5["Phase 5<br/>Independent Quality Audit<br/>& Handover"]
```

| Phase | Purpose | Core Deliverable |
| :--- | :--- | :--- |
| **Phase 1 — Project Intelligence & Discovery** | Detect intent, inspect existing repos safely/proportionately, ask 0–4 adaptive questions. | Inline **Project Intelligence Report** (`VERIFIED` / `INFERRED` / `UNKNOWN`) or greenfield Context Summary. |
| **Phase 2 — Architecture Intelligence & Blueprint** | Evaluate 12 context factors, select or preserve architecture with trade-offs, validate design. | Proportional **`QUICK` / `STANDARD` / `COMPREHENSIVE` Blueprint**, Decision Matrix, optional ADRs, self-contained **Master Prompt**. |
| **Phase 3 — Engineering Quality & Verification** | Embed risk-based testing, OWASP security checks, adaptive Quality Gates, and honest evidence rules. | `Given / When / Then` criteria, Quality Gates (`GATE 1`–`GATE 6`), **Verification Evidence Report** (`PASS`..`NOT APPLICABLE`). |
| **Phase 4 — Implementation Orchestration & Execution Control** | Break blueprints into 11-field tasks, manage dependencies/checkpoints, protect git/DB/infra, recover cleanly. | Dependency-ordered **Implementation Plan**, **Checkpoint Progress Reports**, safe incremental execution. |
| **Phase 5 — Quality Audit & Handover** | Independently verify requirements, architecture compliance, security, tech debt, release readiness, and onboarding docs. | Non-destructive **Final Audit Report**, Acceptance & Release Verdicts, proportional **Handover Package**. |

---

## Installation

### Option 1: Universal Skills CLI (Recommended)
Works across Antigravity IDE, GitHub Copilot, Cursor, Claude Code, and OpenClaw:

```bash
# Install globally from GitHub across all projects
npx skills add rgunawans/start-dev-skill -g

# Or install into the current workspace only
npx skills add rgunawans/start-dev-skill

# Or install globally from a local clone
git clone https://github.com/rgunawans/start-dev-skill.git
cd start-dev-skill
npx skills add . -g
```

### Option 2: PowerShell (Zero Node.js Dependency)
Clone the repo and run `install.ps1`:

```powershell
git clone https://github.com/rgunawans/start-dev-skill.git
cd start-dev-skill

# Install globally for Antigravity, Copilot, Cursor, and Claude
.\install.ps1 -Global

# Or target a specific tool (antigravity | copilot | cursor | claude)
.\install.ps1 -Target antigravity -Global

# Or install into the current workspace only
.\install.ps1
```

| Target | Workspace Path (default) | Global Path (`-Global`) |
| :--- | :--- | :--- |
| **Universal / Antigravity (`npx skills`)** | `.\.agents\skills\start-dev` | `~\.agents\skills\start-dev` |
| **Antigravity (`install.ps1`)** | `.\.agents\skills\start-dev` | `~\.gemini\antigravity\skills\start-dev` |
| **GitHub Copilot** | `.\.github\skills\start-dev` | `~\.copilot\skills\start-dev` |
| **Cursor** | `.\.cursor\skills\start-dev` | `~\.cursor\skills\start-dev` |
| **Claude Code** | `.\.claude\skills\start-dev` | `~\.claude\skills\start-dev` |

---

## Quick Usage Cheat Sheet

Open any new or existing project folder in your AI IDE and invoke `/start-dev`:

```text
# New project (auto-runs Phase 1 Discovery -> Phase 2 Blueprint -> Master Prompt)
/start-dev Build a multi-module inventory & billing app with .NET 10 and PostgreSQL

# Existing project feature (auto-preserves architecture & inspects only relevant slices)
/start-dev Add CSV export for low-stock products on the Products page

# Focused bug fix (narrow inspection, 0 unnecessary questions, repro test first)
/start-dev POST /api/orders returns 500 when discountCode is empty string instead of optional

# Plan-only mode (task breakdown & dependency graph, zero source edits)
/start-dev plan only for refactoring ProductService to decouple pricing calculation

# Independent read-only audit & handover review
/start-dev Run a release readiness audit and prepare handover documentation
```

---

## Lifecycle Details

### Phase 1: Project Intelligence & Discovery
1. **Intent Detection** — Classifies the request and workspace into six intents:
   - **New Project (`NEW_PROJECT`)** · **Existing Project (`EXISTING_PROJECT`)** · **New Feature (`NEW_FEATURE`)** · **Bug Fix (`BUG_FIX`)** · **Refactoring (`REFACTORING`)** · **Modernization / Migration (`MODERNIZATION`)**.
2. **Proportionate Read-Only Inspection (Existing Repos Only)** — Prioritizes manifests, config structure (keys only), entry points, test setup, and task-relevant modules; verifies architecture from actual code/project references (never folder names alone); respects `.gitignore`; enforces **zero secret exposure**; never runs unknown scripts or installs dependencies.
3. **Adaptive Discovery (0–4 Questions Max)** — Reuses user-supplied and `VERIFIED` repo facts so known details are never re-asked; asks 0 questions when inputs are clear, or 1–2 clarifying questions if intent is ambiguous.
4. **Context Confirmation** — Outputs a concise inline **Project Intelligence Report** (`VERIFIED` / `INFERRED` / `UNKNOWN`) before any architectural recommendation.

### Phase 2: Architecture Intelligence & Blueprint
- **Supported Patterns:** `Simple Layered`, `Modular Monolith`, `Clean Architecture`, `Vertical Slice`, `Domain-Driven Design (DDD)`, `Microservices` *(only when genuinely justified—otherwise `/start-dev` pushes back constructively)*, and pragmatic hybrids.
- **Evidence-Based Selection:** Evaluates 12 project/context factors, explains every choice via a **7-point rationale** + plain-language **Technical Decision Matrix** (zero arbitrary numeric scores), preserves established architectures on existing repositories, and emits lightweight **ADRs** (`docs/decisions/ADR-NNN-<slug>.md`) only for significant decisions (`Discovered Existing` | `Proposed (AI)` | `Requires User Approval`).
- **Proportional Blueprint Output Modes (Auto-Selected, User-Overridable):**
  - **`QUICK`** — Small CRUD apps, narrow features, focused bug fixes, single-module refactorings.
  - **`STANDARD`** — Multi-module business apps, cross-layer features, standard modernizations.
  - **`COMPREHENSIVE`** — Complex enterprise platforms, regulated domains, high-risk migrations.
- **Data, API & Security Modeling:** Enforces 10 pragmatic DB rules (`CONFIRMED EXISTING` / `PROPOSED NEW` / `UNKNOWN`, DTO boundary separation), server-side authorization enforcement, proportional threat controls, grounded NFRs (no invented SLAs), and a **10-Point Blueprint Validation Gate**.

### Phase 3: Engineering Quality & Verification
**Core Principle:** A successful build does not automatically mean a successful implementation.

- **Risk-Based Testing Categories:** `Unit`, `Integration`, `Functional/E2E`, `API`, `Database` *(never against production data)*, `UI/Accessibility`, and impact-scoped `Regression`—reusing existing repo frameworks (`dotnet test`, `vitest`, `pytest`, `JUnit`, `PHPUnit`) with zero unnecessary tool installs.
- **Adaptive Quality Gates (`GATE 1 — BUILD` through `GATE 6 — DOCUMENTATION`):** Irrelevant gates are marked `NOT APPLICABLE` (e.g., docs-only changes skip Build/Tests/DB/Security; UI-only changes skip DB/Performance). Findings use justified severities (`CRITICAL`, `HIGH`, `MEDIUM`, `LOW`, `INFO`).
- **Definition of Done & Standardized Statuses:** Tracks 5 distinct milestones (`Development complete`, `Build verified`, `Tests verified`, `Acceptance verified`, `Security checks completed`) using exact statuses: `PASS` · `FAIL` · `BLOCKED` · `NOT RUN` · `NOT APPLICABLE`.

```markdown
| Gate | Status | Basis / Summary |
| :--- | :--- | :--- |
| **GATE 1 — BUILD** | `PASS` | `tsc --noEmit` exited 0 |
| **GATE 2 — AUTOMATED TESTS** | `FAIL` | `vitest run` — 1 assertion failed on empty `discountCode` |
| **GATE 3 — STATIC QUALITY** | `NOT RUN` | No ESLint config present (not auto-installed) |
| **GATE 4 — SECURITY** | `NOT APPLICABLE` | No auth/secret path modified |
| **GATE 5 — ACCEPTANCE** | `FAIL` | Empty-string `discountCode` still triggers HTTP 500 |
| **GATE 6 — DOCUMENTATION** | `NOT APPLICABLE` | Localized bug fix |
```

### Phase 4: Implementation Orchestration & Execution Control
- **Three Execution Modes:**
  - **`PLAN_MODE`** — Generates task breakdown, dependency graph, risks, and checks with **zero source code edits**.
  - **`GUIDED_EXECUTION`** *(Default)* — Executes tasks incrementally with visibility and meaningful milestone checkpoints.
  - **`AUTONOMOUS_EXECUTION`** — Runs dependency-ordered tasks continuously with quality gates, halting immediately for architectural drift, blockers, or destructive/irreversible operations.
- **Task Lifecycle & Dependencies:** 11-field meaningful tasks ordered by architecture; disjoint independent tasks may run in parallel while **shared-file tasks are strictly serialized**. Runs the 7-step atomic loop (`Context Review -> Plan -> Implement -> Verify -> Review -> Progress Update -> Next Task`), keeping task statuses (`PENDING`, `READY`, `IN_PROGRESS`, `BLOCKED`, `DONE`, `FAILED`, `SKIPPED`) strictly separate from verification statuses.
- **Safety, Change Control & Recovery:** Protects uncommitted user `git` edits (no destructive resets/force-pushes); blocks automatic production DB migrations and unapproved destructive/infra edits; separates `REQUIRED_CHANGE`, logged-only `DISCOVERED_IMPROVEMENT`, and halting `BLOCKING_ISSUE`; recovers via a 7-step failure protocol without blind retries or weakening tests; reports actual task counts with zero arbitrary percentages.

```text
T-001 (Scaffold host & PostgreSQL config) [READY]
   |
   +--> Checkpoint 1: Foundation Complete
   |
   +--> T-002 (Inventory module slices & DB) [PENDING]  ||  T-003 (Billing module slices & DB) [PENDING]
   |      (Disjoint module files — parallel-safe once T-001 is DONE)
   |
   +--> Checkpoint 2: Core Modules Complete
   |
   +--> T-004 (Cross-module integration & RBAC verification) [PENDING]
   |
   +--> Checkpoint 3: Integration & Quality Gates Complete
```

### Phase 5: Quality Audit & Handover
- **Execution vs. Independent Audit:** Phase 4 builds and verifies tasks incrementally inside approved scope. Phase 5 defaults to **`READ_ONLY_AUDIT`** (audit and report only—zero silent code rewrites, TODO deletions, test tweaks, or deployments). Remediation occurs **only when explicitly authorized by the user**, and a finding becomes `RESOLVED` only after verification passes (otherwise `UNVERIFIED`). Phase 4 tasks marked `DONE` never automatically equal `ACCEPTED`.
- **5 Adaptive Audit Scopes:** `FULL_PROJECT_AUDIT`, `FEATURE_AUDIT`, `BUG_FIX_AUDIT`, `REFACTORING_AUDIT`, and `RELEASE_READINESS_AUDIT`.
- **Traceability, Compliance, Security, Tech Debt & Attribution:** Maps requirements (`IMPLEMENTED` | `PARTIALLY IMPLEMENTED` | `NOT IMPLEMENTED` | `NOT VERIFIED` | `NOT APPLICABLE` | `UNKNOWN`) + **Orphan Implementations**; flags architecture drift and contextual `TODO`s without auto-deletion; audits OWASP security & DB migration risks with zero secret reproduction; classifies technical debt (`CRITICAL`..`LOW`); attributes findings against Git history (`INTRODUCED` | `PRE-EXISTING` | `REGRESSION` | `UNATTRIBUTED`).
- **Separate Verdicts (Zero Arbitrary Numeric Quality Scores):**
  - **Final Acceptance:** `ACCEPTED` · `ACCEPTED WITH CONDITIONS` · `REJECTED` · `INSUFFICIENT EVIDENCE`
  - **Release Readiness:** `READY` · `READY WITH CONDITIONS` · `NOT READY` · `INSUFFICIENT EVIDENCE` *(never claims "production-certified" and never deploys automatically)*.
- **Proportional Handover Package:** Generates/updates only documents relevant to the project (`HANDOVER_REPORT.md`, `PROJECT_SUMMARY.md`, `ARCHITECTURE.md`, `DEVELOPMENT_GUIDE.md`, `CONFIGURATION_GUIDE.md` [zero secrets], `DEPLOYMENT_GUIDE.md` [zero invented commands], `DATABASE_GUIDE.md`, `KNOWN_ISSUES.md`, `RELEASE_NOTES.md`) with verified file-path onboarding maps—skipping multi-file handbooks on focused bug-fix or refactoring audits.

---

## End-to-End Examples

### Example 1: New Multi-Module Business App (Full 5-Phase Lifecycle)
1. **You:** `/start-dev Build a multi-module business app covering inventory and billing for a mid-size distributor using .NET 10 and PostgreSQL`
2. **Phase 1 (Discovery):** Detects `NEW_PROJECT`, skips stack/domain questions already answered, and asks only 2 remaining questions (UI density & auth/compliance constraints).
3. **Phases 2–4 (Blueprint, Quality Gates & Guided Execution):** Recommends **Modular Monolith + Vertical Slices** (7-point rationale, Decision Matrix, `ADR-001`), embeds Given/When/Then criteria & Quality Gates (`GATE 1`–`GATE 6`), decomposes into `T-001..T-004` with 3 checkpoints, and emits a self-contained **Master Prompt**.
4. **Phase 5 (Independent Audit & Handover):** Runs `FULL_PROJECT_AUDIT`, verifies requirement traceability & execution evidence, issues independent Acceptance (`ACCEPTED`) and Release Readiness (`READY`) verdicts, and produces proportional handover docs (`HANDOVER_REPORT.md`, `ARCHITECTURE.md`, `DEVELOPMENT_GUIDE.md`, `CONFIGURATION_GUIDE.md`, `DATABASE_GUIDE.md`, `RELEASE_NOTES.md`).

### Example 2: Existing Project — Focused Bug Fix & Audit
1. **You:** `/start-dev POST /api/orders returns 500 when discountCode is empty string instead of optional`
2. **Phases 1–4:** Classifies `BUG_FIX`, inspects only the orders slice (`package.json`, `orders.ts`, `orderService.ts`, `orders.test.ts`), asks **0 unnecessary questions**, skips `IMPLEMENTATION_PLAN.md` bloat, schedules `T-001` (failing Vitest repro test) -> `T-002` (Zod fix + verify), and marks unrelated docs/perf gates `NOT APPLICABLE`.
3. **Phase 5:** Runs `BUG_FIX_AUDIT` confirming root cause, fix, and Vitest regression evidence—generating **0 unnecessary full-project handover handbooks**.

### Example 3: Existing Repository — Release Readiness Audit
1. **You:** `/start-dev Run a release readiness audit on this repository`
2. **Phase 5 (`READ_ONLY_AUDIT`):** Inspects build/test evidence, environment keys (redacting all secret values), dependencies, and migration safety; attributes legacy CVEs as `PRE-EXISTING` and new gaps as `INTRODUCED`; issues honest `Release Readiness: NOT READY` with concrete blockers and remediation verification steps without touching source code or production infrastructure.

---

## Repository & Skill Structure

```text
start-dev-skill/
├── install.ps1                                 # Zero-dependency PowerShell installer (local/global)
├── skills/start-dev/                           # Lean installed skill package (tests/ excluded)
│   ├── SKILL.md                                # Concise 76-line v1.1.0 lifecycle orchestrator
│   ├── references/                             # 14 modular phase reference guides
│   │   ├── project-intelligence.md             # Phase 1: intent, read-only inspection, report, preservation
│   │   ├── discovery-strategy.md               # Phase 1: 0–4 adaptive questions & context confirmation
│   │   ├── architecture-intelligence.md        # Phase 2: 12 factors, 6 patterns, Decision Matrix, ADRs
│   │   ├── domain-data-api-security.md         # Phase 2: 10 DB rules, DTO APIs, Security by Design
│   │   ├── blueprint-generation.md             # Phase 2: QUICK/STANDARD/COMPREHENSIVE & 10-point gate
│   │   ├── clean-solid.md                      # Core: Clean Architecture, Vertical Slice, SOLID, YAGNI
│   │   ├── anti-slop-ui.md                     # Core: zero placeholders, intentional UI & state coverage
│   │   ├── engineering-quality.md              # Phase 3: A–H quality, DoD, static checks, perf & a11y
│   │   ├── testing-strategy.md                 # Phase 3: risk-based testing categories & principles
│   │   ├── quality-gates-and-security.md       # Phase 3: OWASP baseline, Gates 1–6, 5 evidence statuses
│   │   ├── implementation-orchestration.md     # Phase 4: 11-field tasks, deps, 3 modes, 7-step loop
│   │   ├── execution-safety-and-recovery.md    # Phase 4: change control, git/DB/infra safety, recovery
│   │   ├── quality-audit.md                    # Phase 5: scopes, traceability, drift, debt, attribution
│   │   └── release-and-handover.md             # Phase 5: acceptance, release readiness, handover docs
│   └── templates/                              # 7 reusable output templates
│       ├── architecture-decision-record.md
│       ├── master-prompt.md
│       ├── verification-report.md
│       ├── implementation-plan.md
│       ├── progress-report.md
│       ├── audit-report.md
│       └── handover-report.md
└── tests/                                      # Automated PowerShell validation suites & realistic fixtures
    ├── fixtures/                               # Mock repos (.NET Blazor, SQL Server EF, Node, Python, legacy, secrets, monorepo)
    ├── Invoke-StartDev*.ps1                    # Deterministic phase evaluators
    └── Run-Phase1Tests.ps1 .. Run-Phase5Tests.ps1
```

---

## Validation Tests

Run all five automated phase test suites (`228+` checks total; PowerShell, zero external dependencies):

```powershell
powershell -ExecutionPolicy Bypass -File .\tests\Run-Phase1Tests.ps1
powershell -ExecutionPolicy Bypass -File .\tests\Run-Phase2Tests.ps1
powershell -ExecutionPolicy Bypass -File .\tests\Run-Phase3Tests.ps1
powershell -ExecutionPolicy Bypass -File .\tests\Run-Phase4Tests.ps1
powershell -ExecutionPolicy Bypass -File .\tests\Run-Phase5Tests.ps1
```

---

## License

MIT
