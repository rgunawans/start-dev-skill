# Engineering Quality Framework, Acceptance Criteria, Static Checks, Observability, Performance & Accessibility

Use this reference during **Phase 3** to define proportional quality expectations and verifiable completion criteria.

**Core Principle:** A successful build does **not** automatically mean a successful implementation. Always distinguish **code generation**, **build success**, **test success**, **security validation**, and **requirement fulfillment**.

---

## 1. Adaptive Quality Dimensions (`A`–`H`)

Select **only** the dimensions relevant to the task and project—never force every category onto a small utility, minor UI tweak, or docs-only change:

- **A. Functional Correctness:** Requirements fulfillment, business rule accuracy, input validation, expected behavior, edge-case handling.
- **B. Maintainability:** Readable code, clear responsibilities, appropriate abstractions, consistent repo conventions, low unnecessary coupling.
- **C. Reliability:** Explicit error handling, transaction consistency, concurrency safety, recovery behavior, resilience where applicable.
- **D. Security:** Authentication, server-side authorization, input/output handling, sensitive data protection, dependency risks, secure configuration.
- **E. Performance:** Query efficiency, resource usage, avoidable bottlenecks, response times, verified scalability needs.
- **F. Usability:** Core user workflows, form validation, loading/empty/error feedback, accessibility, responsive behavior.
- **G. Compatibility:** Framework/runtime compatibility, existing API contracts, database compatibility, browser/platform requirements, backward compatibility.
- **H. Observability:** Meaningful logging, error diagnostics, operational visibility, health checks where appropriate.

---

## 2. Verifiable Acceptance Criteria & Definition of Done

### Acceptance Criteria (`Given / When / Then`)
Define objectively verifiable acceptance criteria for every significant feature (use `Given / When / Then` where helpful):
- Cover **normal operation**, **invalid input**, **boundary conditions**, **authorization restrictions**, **failure scenarios**, and **relevant integrations**.
- Example:
  > **Given** a user submits a valid registration payload, **When** `POST /api/registrations` executes, **Then** exactly one record is created and HTTP `201` with the DTO is returned.

### Lightweight Definition of Done (DoD)
Apply only conditions relevant to the task:
1. Required functionality implemented.
2. Business rules respected.
3. Input validation implemented.
4. Server-side authorization enforced.
5. Relevant automated tests pass.
6. Build and applicable static checks pass.
7. Error handling is appropriate.
8. Existing functionality not unintentionally broken.
9. Necessary documentation updated.
10. Known limitations disclosed honestly.

### Distinct Completion Milestones (Mandatory Separation)
Never report all milestones as complete without observed evidence:
- `Development complete`
- `Build verified`
- `Tests verified`
- `Acceptance verified`
- `Security checks completed`

---

## 3. Code Quality & Static Analysis

Select checks appropriate to the detected stack (examples, not mandatory dependencies):
- **.NET:** `dotnet build`, `dotnet test`, `dotnet format`, configured Roslyn analyzers
- **JavaScript / TypeScript:** `tsc --noEmit`, ESLint, Prettier, configured test runner (`vitest` / `jest`)
- **Python:** `ruff`, `mypy` (when configured), `pytest`
- **Java:** Maven/Gradle validation, Checkstyle/SpotBugs, JUnit
- **PHP:** PHPStan/Psalm, PHP_CodeSniffer, PHPUnit

**Tooling Rules:**
1. Check whether a tool is already available and configured before referencing it.
2. Prefer the repository's existing lint/format/compiler configuration.
3. **Never auto-install unnecessary tools or linters.**
4. Never silently weaken or modify existing lint/compiler rules.
5. Label each check as **Mandatory** or **Optional**.
6. **No arbitrary universal code coverage percentage** — set coverage expectations by business risk and critical logic.

---

## 4. Error Handling & Observability

1. Do **not** silently swallow exceptions.
2. Do **not** expose internal stack traces, SQL errors, or system details to end users.
3. **Never** log passwords, tokens, secrets, private keys, or raw sensitive PII.
4. Distinguish expected business/validation errors (`4xx` / domain result) from unexpected system failures (`5xx`).
5. Ensure failures are diagnosable (structured logs, appropriate log levels, correlation IDs and health checks where relevant).
6. Preserve existing logging conventions unless improvement is justified; do **not** introduce an elaborate observability stack for a small app.

---

## 5. Proportional Performance & Reliability Verification

Evaluate proportionally to actual workload:
- Database query efficiency, N+1 query avoidance, bounded queries & pagination, resource disposal, memory usage, concurrency/transactions, timeouts, and external failure handling.
- Define measurable targets **only** when grounded in user requirements or system context—**never invent arbitrary performance guarantees**.
- Do **not** recommend caching everything by default.
- Do **not** add retries for non-idempotent operations without explicit idempotency/deduplication protection.
- Keep performance checks lightweight (e.g., bounded queries, `AsNoTracking`/select projection) for simple or low-volume apps.

---

## 6. Accessibility & UI Quality Verification

Building on `references/anti-slop-ui.md` (without duplicating its visual rules), verify for graphical UIs:
- **Accessibility:** Semantic HTML, keyboard navigation, accessible labels, color contrast, visible focus states, screen-reader/error announcements, form accessibility, responsive layout.
- **Interaction Reliability:** Clear feedback, loading indicators, empty states, recoverable error states, confirmation for destructive actions, and prevention of accidental duplicate submissions.
- Never treat visual polish as proof of usability, and never mandate accessibility tooling incompatible with the project stack.
