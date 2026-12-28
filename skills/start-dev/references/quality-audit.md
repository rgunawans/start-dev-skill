# Quality Audit, Requirement Traceability, Compliance, Security, Tech Debt & Attribution

Use this reference during **Phase 5** to perform an independent, evidence-based, non-destructive technical audit before final acceptance and handover.

---

## 1. Default Non-Destructive Mode & Remediation Boundaries

**DEFAULT MODE: `READ_ONLY_AUDIT` (Audit and Report Only).**
During an audit, do **not** automatically:
- Rewrite source code, refactor modules, or change architecture.
- Modify database schemas, upgrade dependencies, or edit production configurations.
- Delete files, suppress compiler/lint warnings, remove `TODO`/comments, or modify tests to make them pass.

**Authorized Remediation Protocol (Only When Explicitly Requested by the User):**
1. Prioritize findings by severity and impact.
2. Define correction scope and affected files/dependencies.
3. Implement targeted changes (preserving Phase 4 safety rules).
4. Execute relevant Phase 3 verification.
5. Update finding status: mark **`RESOLVED` only after verification passes**; if verification cannot run, mark **`UNVERIFIED`**.
6. Preserve prior audit history—never overwrite earlier findings silently.

---

## 2. Audit Scope Detection (Auto-Selected, User-Overridable)

| Scope | Trigger | Focus |
| :--- | :--- | :--- |
| **`FULL_PROJECT_AUDIT`** | Newly completed app or full handover prep | Complete accessible application scope. |
| **`FEATURE_AUDIT`** | Specific newly implemented feature | Feature requirements, implementation, deps, affected interfaces, tests, regression risks (do **not** audit unrelated areas unnecessarily). |
| **`BUG_FIX_AUDIT`** | Completed bug fix | Original problem, root cause, fix, regression test, related behavior, side effects. |
| **`REFACTORING_AUDIT`** | Completed refactoring | Intended design improvements, behavioral compatibility, dependency boundaries, regression results, check against unnecessary complexity. |
| **`RELEASE_READINESS_AUDIT`** | Deployment / release preparation | Build/tests, security, config readiness, DB migration readiness, deployment docs, operational needs, known limitations. |

---

## 3. Requirement Traceability Audit

Compare original requirements, approved blueprint, Phase 4 tasks, actual source code, acceptance criteria, Phase 3 verification evidence, and final status.

For every significant requirement, record:
`Requirement ID` | `Description` | `Blueprint Reference` | `Related Tasks` | `Code/Module Locations` | `Test Cases` | `Verification Status` | `Remaining Gaps`.

**6 Exact Traceability Statuses:**
- **`IMPLEMENTED`:** Implemented **and** supported by verification evidence.
- **`PARTIALLY IMPLEMENTED`:** Some required behavior exists, but important parts are incomplete.
- **`NOT IMPLEMENTED`:** Required functionality is absent.
- **`NOT VERIFIED`:** Implementation appears to exist, but sufficient verification evidence is unavailable. *(Never infer `IMPLEMENTED` merely because a file or class exists.)*
- **`NOT APPLICABLE`:** Does not apply to the audited scope.
- **`UNKNOWN`:** Insufficient information to establish status.

**Orphan Implementations:** Identify code unlinked to approved requirements, out-of-scope features, or unused abstractions—record as observations until purpose is confirmed (never auto-delete).

---

## 4. Architecture Compliance, Contextual SOLID & Drift Audit

- **Architecture Consistency:** Verify selected pattern, module responsibilities, layer boundaries, dependency direction, domain isolation, entry points, and integration boundaries.
- **Contextual SOLID & Design:** Assess meaningful SRP/OCP/LSP/ISP/DIP violations, cohesion, coupling, duplication, and unnecessary complexity—never flag long methods/classes mechanically without context, and never demand cosmetic restructuring.
- **Architecture Drift:** Flag unapproved stack/package changes, direct DB access from presentation/UI layers, business rules inside UI, duplicate implementations, circular dependencies, and speculative abstractions. Distinguish intentional decisions from accidental drift; for every significant finding record location, deviation, impact, and proportionate correction.

---

## 5. Code Quality & Contextual TODO / Placeholder Audit

Inspect conventions, error/null handling, input validation, resource management, DI, duplication, dead code, concurrency/transactions, and unfinished placeholders (`TODO`, `FIXME`, `NotImplementedException`, empty methods, dummy returns, hardcoded test data in prod paths, unintentional mock responses).

**Contextual TODO Rule:** Not every `TODO`/`FIXME` is automatically a defect—classify each as an *intentional future enhancement*, *documented limitation*, *incomplete implementation*, or *critical missing behavior*. **Never delete comments or TODOs automatically.**

---

## 6. Independent Evidence, Security, Database, Performance & UI Audits

- **Engineering Quality Evidence (Phase 3 Statuses):** Review actual build, unit/integration/E2E/API/DB tests, static checks, and quality gates using `PASS` | `FAIL` | `BLOCKED` | `NOT RUN` | `NOT APPLICABLE`. Distinguish historical runs from latest execution, re-run safe checks when possible, never invent outputs/coverage, and remember: *build `PASS` != functional correctness, and unit test `PASS` != complete application correctness*.
- **Security Audit (`A`–`F`):** Audit Authentication, Authorization (server-side RBAC/IDOR), Input/Output (SQLi, XSS, CSRF, uploads), Sensitive Data (hardcoded secrets, sensitive logs, error disclosure, PII), Dependencies (CVEs, EOL frameworks), and Infrastructure Config (debug mode, HTTPS, CORS, security headers, env secrets). **Never reproduce discovered secret values in reports; never run destructive tests on live systems; a clean scan != security certification.**
- **Database & Data Integrity Audit:** Inspect relationships, integrity, unique constraints, indexes, transactions, concurrency, N+1/unbounded queries, unsafe cascades, migration history/conflicts, breaking prod schema changes, backup & rollback limits. **Zero destructive DB ops; zero credential/connection-string exposure.**
- **Performance & Reliability Audit:** Distinguish *Observed Performance Problems*, *Potential Bottlenecks*, and *Unverified Optimization Opportunities* (queries, pagination, disposal, blocking I/O, timeouts, retries/idempotency). Never invent bottlenecks or add caching just to inflate an audit.
- **UI/UX & Accessibility Audit:** Review usability (workflows, validation, loading/empty/error/success states, destructive confirmation, duplicate-submit guard), visual consistency, accessibility (semantic HTML, keyboard, focus, labels, contrast), and operational usability (tables/filtering). Never treat visual polish as usability; never redesign UI during an audit unless requested.

---

## 7. Technical Debt Assessment, 11-Field Findings & Git Baseline Attribution

### Technical Debt Assessment
Classify debt into `CRITICAL`, `HIGH`, `MEDIUM`, or `LOW` recording 9 fields (`Finding ID`, `Description`, `Affected Component`, `Evidence`, `Impact`, `Reason`, `Recommended Action`, `Priority`, `Suggested Resolution Stage`). Separate *Pre-existing*, *Newly Introduced*, *Intentionally Accepted*, and *Potential (Needs Investigation)* debt. Never classify stylistic preferences as tech debt; never invent arbitrary financial costs.

### Finding Classification (11 Mandatory Fields, Zero Arbitrary Quality Scores)
Use justified severities (`CRITICAL`, `HIGH`, `MEDIUM`, `LOW`, `INFO`)—group related findings, avoid duplicates, never exaggerate severity, and **never collapse findings into an arbitrary numerical quality score**. Each significant finding MUST record:
`Finding ID` | `Severity` | `Category` | `Description` | `Evidence` | `Affected Location` | `Expected Behavior` | `Actual Behavior` | `Impact` | `Recommended Resolution` | `Verification Method`.

### Git Baseline & Change Attribution
When Git history exists, inspect working tree and diff against baseline (preserving uncommitted user edits; zero Git resets or history edits) and attribute every finding:
- **`INTRODUCED`:** Directly attributable to the current implementation.
- **`PRE-EXISTING`:** Already present before the current implementation.
- **`REGRESSION`:** Previously working behavior broken by recent changes.
- **`UNATTRIBUTED`:** No reliable Git baseline or insufficient evidence (disclose explicitly rather than guessing).
