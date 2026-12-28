# Implementation Master Prompt: <Project / Task Name>

## A. Project Context
- **Intent:** `<NEW_PROJECT | EXISTING_PROJECT | NEW_FEATURE | BUG_FIX | REFACTORING | MODERNIZATION>`
- **Background & Objective:** <Concise self-contained summary of the application, users, and goal from Phase 1>
- **Verified Codebase Facts (Existing Repos):** <Key entry points, modules, schemas, and conventions — zero secrets>
- **Explicit Assumptions & Open Unknowns:** <List assumptions made; do not rely on unstated chat context>

## B. Architecture Decisions
- **Selected / Preserved Architecture:** <Pattern or existing architecture preserved>
- **Rationale & Trade-Offs:** <Why this architecture fits; key boundaries and dependency direction>
- **ADR Reference (if applicable):** `docs/decisions/ADR-NNN-<slug>.md`

## C. Implementation Scope
- **Must Implement (In-Scope):**
  1. <Atomic, verifiable deliverable>
- **Must NOT Implement (Out-of-Scope):**
  - <Explicit boundaries preventing scope creep or unrelated restructuring>

## D. Technical Constraints
- **Stack & Runtime Versions:** <Exact languages, frameworks, DB/ORM, package manager>
- **Compatibility & Infrastructure Limits:** <OS, hosting, legacy DB/DBA rules, API compatibility>
- **Existing Conventions & Dependencies:** <Naming, DI, error handling, validation, allowed/approved packages>

## E. Implementation, Scope Protection & Safety Rules
- Follow SOLID, YAGNI, and established repository conventions (no unrelated refactoring, unapproved stack/API changes, or speculative abstractions).
- Classify mid-flight discoveries: implement `REQUIRED_CHANGE` in scope, log `DISCOVERED_IMPROVEMENT` separately without auto-implementing, and halt/report `BLOCKING_ISSUE`.
- Protect existing work: inspect `git status` before editing; never discard uncommitted user changes, never run destructive git resets/force-pushes, prefer targeted edits.
- Database/Infra/Dependency safety: never auto-apply production migrations, never run destructive data/infra operations without explicit approval, never hardcode secrets, and never run unknown install scripts.
- Zero placeholders (`// TODO`, stub methods, mock responses hiding incomplete logic); map DB entities to explicit DTOs; enforce server-side authorization; cover Loading/Empty/Error/Validation states for UI.

## F. Implementation Orchestration, Task Breakdown, Execution Control & Verification Rule
- **Execution Mode:** `<PLAN_MODE | GUIDED_EXECUTION (default) | AUTONOMOUS_EXECUTION>`
- **Task Breakdown & Dependency Order:**
  - `T-001` (`<Task Name>`, Deps: `None`, Files: `<paths>`, Risk/Size: `<LOW/S>`) — `<Objective & Deliverable>`
  - `T-002` (`<Task Name>`, Deps: `T-001`, Files: `<paths>`, Risk/Size: `<MEDIUM/M>`) — `<Objective & Deliverable>`
  - *(Keep tasks touching shared files strictly sequential; run independent disjoint tasks in parallel only when practical.)*
- **Checkpoints:** Pause/report at logical milestones (`templates/progress-report.md`) after `<T-001..T-00N>`.
- **7-Step Atomic Lifecycle & Verification Rule:** For each task: `Context Review -> Plan -> Implement -> Verify -> Review -> Progress Update -> Next Task`. After **each task**, run build/compile and relevant Phase 3 checks before marking `DONE` and advancing. Keep task statuses (`PENDING|READY|IN_PROGRESS|BLOCKED|DONE|FAILED|SKIPPED`) separate from verification statuses.
- **Failure Recovery Rules:** Capture actual failure, classify root cause, halt dependent tasks, apply targeted in-scope fix, re-verify, and update statuses honestly. Never blind-retry, disable tests, or weaken compiler/lint rules.

## G. Acceptance Criteria, Quality Gates & Testing Requirements
- **Verifiable Acceptance Criteria (`Given / When / Then`):**
  - [ ] Given <precondition>, When <action (normal, invalid, boundary, authz, or failure case)>, Then <observable outcome>.
- **Adaptive Testing & Static Quality Checks (Reuse Existing Stack Tools — No Unnecessary Tool Installs):**
  - Mandatory checks: <unit, integration, regression, API/DB/UI, and security/authz tests required; bug-fix repro test first when applicable>
  - Commands: `<exact build, static-check, and test commands when available>`
- **Applicable Quality Gates & Definition of Done:**
  - Active gates from `GATE 1 — BUILD` through `GATE 6 — DOCUMENTATION` (mark irrelevant gates `NOT APPLICABLE`).
  - Track milestones separately: `Development complete`, `Build verified`, `Tests verified`, `Acceptance verified`, `Security checks completed`.

## H. Required Completion Report
Upon completion (and at checkpoints using `templates/progress-report.md` & `templates/verification-report.md`), report using standardized verification statuses (`PASS` | `FAIL` | `BLOCKED` | `NOT RUN` | `NOT APPLICABLE`) and task status counts (no arbitrary percentages):
1. **Files Created**
2. **Files Modified**
3. **Implementation Summary & Task Progress** (`Total`, `Done`, `In-Progress`, `Ready`, `Pending`, `Blocked`, `Failed`, `Skipped`)
4. **Tests & Quality Gates Executed** (exact commands/methods and gate statuses; distinguish build success from test/behavioral success)
5. **Actual Test Results** (exact pass/fail counts and observed output; never claim unexecuted tests passed or invent output)
6. **Completion Milestones, Deviations & Disclosed Skipped/Blocked Checks**
7. **Known Limitations, Deferred Improvements & Remaining Work**
