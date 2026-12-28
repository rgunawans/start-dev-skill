# Security Verification Baseline, Adaptive Quality Gates & Verification Evidence

Use this reference during **Phase 3** to verify security risks systematically, configure proportional Quality Gates, classify finding severities, and report execution evidence honestly.

---

## 1. Security Verification Baseline (`A`–`F`, OWASP-Aligned)

Building on blueprint security rules (`references/domain-data-api-security.md`), define concrete verification for every applicable risk area:

- **A. Authentication:** Credential/password hashing, session lifecycle, token validation/expiry, safe auth failure responses (no account enumeration).
- **B. Authorization:** Server-side permission enforcement on every route/handler, RBAC policies, resource ownership checks, privilege escalation & IDOR negative tests (`401`/`403`).
- **C. Input & Output Security:** Schema/model validation, parameterized query injection defense, output encoding/XSS prevention, CSRF checks for cookie mutations, file upload size/type/storage restrictions.
- **D. Data Protection:** Sensitive/PII field handling, secret storage outside code/docs, TLS/encryption requirements, log/error redaction, retention constraints.
- **E. Dependency Security:** Known vulnerable packages (CVE audits where tools exist), unsupported/EOL runtimes or frameworks, outdated critical packages, package source trust.
- **F. Infrastructure & Configuration:** Secure defaults, environment-specific secrets, debug/developer exception pages disabled in prod, safe error disclosure, minimal network exposure.

### Per-Risk Verification Format
For every identified security risk, state:
1. **Impact** (what breaks or leaks if exploited)
2. **Affected Components** (specific endpoints, services, packages, or configs)
3. **Recommended Mitigation**
4. **Verification Method** (negative authz test, static check, dependency audit, config review)

**Non-Negotiable Security Verification Rules:**
- Never claim an application is "secure" solely because automated checks pass.
- Never execute destructive security tests or fuzzing against live infrastructure.
- Never expose discovered secrets, credentials, tokens, or private keys in reports.

---

## 2. Adaptive Quality Gates & Severity Classification

Adapt these six gates to the actual task—mark irrelevant gates `NOT APPLICABLE` (e.g., docs-only changes skip Build/Tests/DB/Perf and run Gate 6; minor UI copy edits skip DB/Perf; authz changes mandate Gate 2 + Gate 4):

| Gate | Focus | Typical Verification |
| :--- | :--- | :--- |
| **`GATE 1 — BUILD`** | Clean build / compile | Zero blocking compiler/type errors (`dotnet build`, `tsc`, etc.). |
| **`GATE 2 — AUTOMATED TESTS`** | Behavioral & regression verification | Relevant unit, integration, API/DB/UI, and regression tests pass. |
| **`GATE 3 — STATIC QUALITY`** | Code hygiene & static analysis | Applicable lint, format, type-check, and static analyzers reviewed (using existing tools only). |
| **`GATE 4 — SECURITY`** | Security baseline & dependency risks | Applicable authn/authz, validation, secret-redaction, and dependency checks verified. |
| **`GATE 5 — ACCEPTANCE`** | Requirement fulfillment | Verifiable Given/When/Then acceptance criteria and primary workflows verified. |
| **`GATE 6 — DOCUMENTATION`** | Accurate docs & disclosures | Necessary technical docs, ADRs, and known limitations updated. |

### Severity Classifications (Never Inflate Without Justification)
- **`CRITICAL`:** Potential severe security exposure, major data loss, or fundamental system failure.
- **`HIGH`:** Major functionality broken, serious data integrity risk, or significant authorization/dependency failure.
- **`MEDIUM`:** Important functionality degraded or significant user experience issue.
- **`LOW`:** Minor defect or non-critical code/UX improvement.
- **`INFO`:** Observation or recommendation without an immediate defect.

---

## 3. Standardized Verification Evidence & Reporting

Every verification check and quality gate MUST use exactly one of these five statuses:

- **`PASS`:** Executed and required condition satisfied.
- **`FAIL`:** Executed and required condition not satisfied.
- **`BLOCKED`:** Could not complete due to an explicit dependency or environmental limitation (e.g., offline DB, missing tool/runtime).
- **`NOT RUN`:** Not executed (must be disclosed explicitly).
- **`NOT APPLICABLE`:** Does not apply to this task.

Record for every executed check (using `templates/verification-report.md`):
- **Check Name** | **Command or Method** | **Status** | **Observed Output / Failure Summary** | **Evidence / Artifact Location** | **Timestamp** (where available).

### 7 Mandatory Verification Honesty Rules
1. Never claim a check `PASS`ed without actual execution evidence.
2. Never invent or fabricate command output.
3. Distinguish **test plan creation** from **test execution**.
4. Distinguish **build success** (`GATE 1 = PASS`) from **behavioral/test success** (`GATE 2 = FAIL` means overall verification is `FAIL`).
5. Distinguish **static analysis** from **manual code review**.
6. Clearly disclose all `BLOCKED` and `NOT RUN` checks.
7. Never hide failures behind a general success statement.
