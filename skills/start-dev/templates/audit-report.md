# Final Quality Audit Report

- **Project / Feature Audited:** `<Name>`
- **Audit Scope:** `<FULL_PROJECT_AUDIT | FEATURE_AUDIT | BUG_FIX_AUDIT | REFACTORING_AUDIT | RELEASE_READINESS_AUDIT>`
- **Audit Mode:** `READ_ONLY_AUDIT` *(Default — non-destructive)*
- **Baseline / Git Attribution:** `<Commit/Branch baseline or "No reliable Git baseline — findings UNATTRIBUTED">`
- **Audit Timestamp:** `<YYYY-MM-DD HH:MM UTC>`

## 1. Executive Summary
- **Overall Findings:** <Concise, truthful summary — zero arbitrary numerical quality scores>
- **Final Acceptance Assessment:** `<ACCEPTED | ACCEPTED WITH CONDITIONS | REJECTED | INSUFFICIENT EVIDENCE>`
- **Release Readiness Status:** `<READY | READY WITH CONDITIONS | NOT READY | INSUFFICIENT EVIDENCE | NOT APPLICABLE>`

## 2. Requirement Traceability Matrix

| Req ID | Description | Blueprint / Task Ref | Code Locations | Test Cases | Verification Status | Traceability Status | Remaining Gaps |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `REQ-001` | | | | | `<PASS\|FAIL\|BLOCKED\|NOT RUN>` | `<IMPLEMENTED\|PARTIALLY IMPLEMENTED\|NOT IMPLEMENTED\|NOT VERIFIED\|NOT APPLICABLE\|UNKNOWN>` | |

- **Orphan / Out-of-Scope Implementations (Observations):** `<None or file paths>`

## 3. Architecture Compliance & Drift
- **Conforming Areas:** <Verified adherence to architecture boundaries and conventions>
- **Deviations / Architecture Drift:** <Location, deviation, impact, intentional vs accidental, proportionate fix>

## 4. Engineering Quality & Code Audit
- **Build & Test Evidence:** <Executed commands, latest vs historical results, Phase 3 statuses>
- **Code Quality & Contextual TODO/Placeholder Review:** <Distinguish benign enhancement TODOs from incomplete critical logic; no auto-deletions>

## 5. Security Audit (Zero Secret Values Reproduced)
- <Findings across Authn, Authz, Input/Output, Sensitive Data, Dependencies, Infra Config>

## 6. Database, Data Integrity & Performance
- **Database & Migration Risks:** <Constraints, indexes, transactions, prod migration/rollback risks>
- **Performance & Reliability:** <Observed Problems vs Potential Bottlenecks vs Unverified Opportunities>

## 7. UI/UX & Accessibility
- <Usability, visual consistency, keyboard/focus/contrast/labels, loading/empty/error states — or `NOT APPLICABLE`>

## 8. Technical Debt Assessment
- **Pre-Existing vs. Newly Introduced vs. Accepted Debt:** <Severity `CRITICAL|HIGH|MEDIUM|LOW`, evidence, impact, recommended resolution stage; zero invented financial costs>

## 9. Detailed Findings (11-Field Records)

| ID | Severity | Attribution | Category | Affected Location | Summary & Evidence | Expected vs Actual | Impact | Recommended Resolution | Verification Method |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `AUD-001` | `<CRITICAL\|HIGH\|MEDIUM\|LOW\|INFO>` | `<INTRODUCED\|PRE-EXISTING\|REGRESSION\|UNATTRIBUTED>` | | | | | | | |

## 10. Release Readiness & Handover
- **Release Blockers / Required Conditions:** <Explicit list; never claim "production-certified">
- **Handover Documents Created / Updated:** <Only relevant docs; `None` for focused bug-fix audits>
- **Knowledge Gaps & Outstanding Work:** <Transparent disclosure>

## 11. Final Recommendation
- **Acceptance Decision:** **`<ACCEPTED | ACCEPTED WITH CONDITIONS | REJECTED | INSUFFICIENT EVIDENCE>`**
- **Release Readiness Decision:** **`<READY | READY WITH CONDITIONS | NOT READY | INSUFFICIENT EVIDENCE | NOT APPLICABLE>`**
- **Discrepancy Note (if Phase 4 tasks were `DONE` but acceptance failed/blocked):** <Explain explicitly>
