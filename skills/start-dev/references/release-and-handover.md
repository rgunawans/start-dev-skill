# Final Acceptance, Release Readiness & Practical Handover Documentation

Use this reference during **Phase 5** to issue independent acceptance and release readiness verdicts and generate only the handover and onboarding documentation proportional to the project.

---

## 1. Independent Final Acceptance Assessment

Evaluate implementation results independently against original requirements, approved blueprint, Phase 4 task plan, acceptance criteria, Definition of Done, and Phase 3 verification evidence.

Assign exactly one **Final Acceptance Status**:
- **`ACCEPTED`:** Required acceptance criteria are satisfied with verified execution evidence.
- **`ACCEPTED WITH CONDITIONS`:** Core requirements are satisfied, but clearly documented non-critical issues or accepted conditions remain.
- **`REJECTED`:** One or more critical requirements, security rules, or acceptance criteria failed.
- **`INSUFFICIENT EVIDENCE`:** Implementation or verification evidence is missing or `NOT RUN`, preventing a defensible acceptance decision.

**Independence Rule:** Never declare `ACCEPTED` merely because all Phase 4 tasks are marked `DONE`. Always explain any discrepancy between implementation task status and independent acceptance status.

---

## 2. Release Readiness Assessment (Separate from Acceptance)

When preparing for deployment or release, evaluate five readiness pillars:
- **A. Build & Verification:** Build, tests, static checks, security verification, known failures.
- **B. Application Configuration:** Required config keys, environment-specific settings, secret management, production config readiness.
- **C. Database Readiness:** Migration scripts/artifacts, backup prerequisites, data compatibility, rollback limitations.
- **D. Deployment Readiness:** Runtime/SDK requirements, hosting dependencies, permissions, network requirements, external service dependencies.
- **E. Operational Readiness:** Structured logging, error diagnostics, health checks, backup/recovery procedures, monitoring needs, support/ownership placeholders.

Assign exactly one **Release Readiness Status**:
- **`READY`:** Available evidence supports release preparation with zero unresolved release-blocking findings.
- **`READY WITH CONDITIONS`:** Release may proceed only after clearly documented conditions are addressed or formally accepted.
- **`NOT READY`:** One or more unresolved release blockers remain (e.g., failing tests, critical/high security exposures, unsafe migrations, missing required env/deployment config).
- **`INSUFFICIENT EVIDENCE`:** Critical release readiness information or verification is unavailable.

**Non-Negotiable Release Rules:** Never claim a release is "production-certified." Never deploy automatically, execute production DB migrations, alter live infrastructure, or restart production services during an audit.

---

## 3. Proportional Handover Documentation Package

Generate or update **only documents relevant to the project and audit scope** so another developer or operations team can continue without relying on chat history. Reuse existing docs; **never create empty, redundant, or boilerplate files** (e.g., a localized bug-fix audit requires zero new multi-file handbooks).

| Document | Include When Applicable | Critical Guardrails |
| :--- | :--- | :--- |
| **`HANDOVER_REPORT.md`** | Full project / major feature handover (`templates/handover-report.md`) | Audit summary, acceptance & release verdicts, completed vs outstanding work, risks, evidence refs, next actions. |
| **`PROJECT_SUMMARY.md`** | New app / full onboarding | Purpose, capabilities, users, stack, architecture overview, modules, external integrations. |
| **`ARCHITECTURE.md`** | Full project / major structural evolution | Architecture pattern, module boundaries, dependency direction, ADRs/design decisions, constraints. |
| **`DEVELOPMENT_GUIDE.md`** | Full project / onboarding | Prerequisites, SDKs, dependency setup, local config, DB setup, run & test commands, conventions. |
| **`CONFIGURATION_GUIDE.md`** | Apps with env/config keys | Config keys, purpose, env differences, secret management rules, validation. **NEVER include actual secret values.** |
| **`DEPLOYMENT_GUIDE.md`** | Deployable apps / releases | Prerequisites, build, env setup, DB migration procedure, deployment sequence, health check, rollback. **NEVER invent commands/infra settings—mark unknowns explicitly.** |
| **`DATABASE_GUIDE.md`** | Apps with persistent data | DB tech, schema overview, relationships, migration strategy, backups, known integrity limits. |
| **`KNOWN_ISSUES.md`** | Open defects, debt, or limitations | Open bugs, accepted limits, technical debt, missing tests, operational risks, deferred improvements. |
| **`RELEASE_NOTES.md`** | Release preparation | Implemented capabilities, notable & breaking changes, config/DB changes, known limitations. |

---

## 4. Developer Onboarding & Continuation Guide

Ensure handover documentation allows a new developer to orient rapidly using **verified file paths** (never invented system behavior):
- Where the application starts (entry point / composition root).
- How the architecture and modules are organized.
- Where core business rules, database operations, and authn/authz live.
- How to add a new feature following repo conventions.
- How to execute builds and automated tests.
- Common troubleshooting points and areas requiring deeper domain context.
- For complex projects, a concise suggested next-development sequence; for small projects, keep onboarding tight and focused.
