# Blueprint Generation, Output Modes, Validation & Master Prompt

Use this reference during **Phase 2 (Steps 2–3)** to scale blueprint depth proportionately, tailor sections to the detected intent, validate coherence before output, and generate a self-contained Master Prompt.

---

## 1. Blueprint Output Modes (Auto-Selected, User-Overridable)

Select the lightest mode that covers the task's actual complexity—**never force comprehensive documentation on a simple CRUD app or small bug fix**:

| Mode | Default Trigger | Required Content |
| :--- | :--- | :--- |
| **`QUICK BLUEPRINT`** | Small CRUD apps, single-module utilities, narrow `NEW_FEATURE`, `BUG_FIX`, localized `REFACTORING`. | Concise architecture/preservation note, relevant folder/file impact structure, core implementation plan (scoped DB/API/security essentials only if touched), and acceptance criteria. |
| **`STANDARD BLUEPRINT`** | Typical business apps, multi-module greenfield apps, cross-layer features, standard `MODERNIZATION`. | Project Overview, 7-point Architecture Recommendation + Decision Matrix, Folder/Project Structure, Domain & Database Design, API/Integration Design (if applicable), Authn/Authz & Security, UI/UX Blueprint (if applicable), Grounded NFRs, Implementation Plan, and Testing Strategy. |
| **`COMPREHENSIVE BLUEPRINT`** | Complex enterprise systems, multi-bounded-context platforms, high-risk distributed or legacy migrations. | All Standard sections + detailed Module Boundaries & Data Ownership, Integration Resilience Design, Aggregate/Invariant Domain Modeling, DB Concurrency/Retention/Migration Strategy, Security Architecture, Operational/Observability Considerations, ADR(s), Risks & Trade-Offs, Rollback Strategy, and Detailed Phased Implementation Plan. |

State the selected mode and a 1-sentence reason at the top of Phase 2, and note that the user can request a lighter or deeper mode.

---

## 2. Intent-Specific Blueprint Tailoring

Adapt structure strictly to the Phase 1 intent:

- **`NEW_PROJECT`:** Recommended architecture (7 points + Decision Matrix when non-trivial), initial folder/project tree (every folder has a clear responsibility; zero empty speculative abstractions), domain & initial DB design, API contracts (when applicable), authn/authz & security, UI/UX structure (when applicable), justified dependencies, and phased implementation plan.
- **`EXISTING_PROJECT` / `NEW_FEATURE`:** Concise summary of verified architecture & conventions, **delta-only** proposed additions/modifications (never regenerate the entire repository architecture or propose full restructuring without justification), affected files/modules, compatibility & integration impact, and DB migration implications (`CONFIRMED EXISTING` / `PROPOSED NEW` / `UNKNOWN`).
- **`BUG_FIX` (`QUICK` by default):** Focused technical plan **only**—probable problem area, relevant components & dependencies, root-cause investigation/verification strategy, expected vs actual behavior contract, minimal fix boundary, and regression test requirements. **Do not generate a full architecture blueprint.**
- **`REFACTORING`:** Current design limitations (backed by verified code), target design, explicit invariants (external behavior, APIs, schemas that must remain unchanged), refactoring blast-radius boundaries, characterization/regression test strategy, and safe incremental sequence.
- **`MODERNIZATION`:** Current stack (`VERIFIED`) vs target stack, compatibility & infrastructure constraints, breaking changes, staged migration sequence, verification checkpoints, ADR(s) marked `Requires User Approval` when high-impact, and rollback considerations.

---

## 3. Technical Blueprint Categories (`A`–`H`)

Include only sections relevant to the chosen Output Mode and Intent:

- **A. Project Overview:** Objective, target users, core capabilities, explicit **In-Scope** and **Out-of-Scope**.
- **B. Architecture Overview:** Selected/preserved architecture, component responsibilities, dependency direction, module boundaries, entry points, external integrations.
- **C. Folder & Project Structure:** Concrete tree (new project) or delta-only additions/modifications (existing project). Every folder must justify its existence.
- **D. Database Design:** Follow `references/domain-data-api-security.md` (`CONFIRMED EXISTING` / `PROPOSED NEW` / `UNKNOWN`, 10 modeling rules).
- **E. API & Integration Design:** Follow `references/domain-data-api-security.md` (omit if no APIs/integrations exist).
- **F. Authentication & Authorization + Security:** Follow `references/domain-data-api-security.md` (server-side enforcement, least privilege, proportional threat checklist).
- **G. UI/UX Blueprint (when UI applies):** Page & navigation map, primary workflows, design system direction, reusable components, responsive behavior, accessibility (keyboard, focus, contrast, labels), plus Loading, Empty, Error, and Validation states (`references/anti-slop-ui.md`). Prioritize usability and task efficiency over decorative complexity.
- **H. Non-Functional Requirements:** Include relevant categories only (performance, scalability, availability, reliability, maintainability, accessibility, security, compatibility, observability). **Never invent arbitrary numeric SLA/latency targets** without user requirements or a stated technical basis.

---

## 4. Engineering Quality Integration by Blueprint Mode (Phase 3)

Every blueprint includes a proportional **Engineering Quality & Verification** section (`references/engineering-quality.md`, `references/testing-strategy.md`, `references/quality-gates-and-security.md`) without duplicating full reference docs:
- **`QUICK BLUEPRINT`:** Essential testing scope, verifiable acceptance criteria, and applicable minimal quality gates only.
- **`STANDARD BLUEPRINT`:** Selected testing categories, `Given / When / Then` acceptance criteria, adaptive Definition of Done milestones, applicable security verification methods, and adaptive Quality Gates (`GATE 1`–`GATE 6`).
- **`COMPREHENSIVE BLUEPRINT`:** Full risk-based test strategy, security verification matrix (impact, affected components, mitigation, verification method), performance & reliability verification strategy, adaptive Quality Gates, and standardized evidence requirements (`templates/verification-report.md`).

---

## 5. 10-Point Pre-Output Blueprint Validation Gate

Before presenting the blueprint, verify all 10 criteria and surface any contradictions or unresolved `UNKNOWN` items honestly (never hide uncertainty behind confident prose):

1. Every major requirement has an architectural or implementation response.
2. Every proposed module/folder has a clear, non-overlapping responsibility.
3. Dependency directions are consistent and acyclic.
4. Database relationships, constraints, and migration assumptions are coherent.
5. API contracts align with the domain model without exposing raw DB entities.
6. Authentication AND server-side authorization requirements are explicitly identified.
7. Applicable security risks and zero-secret rules are addressed proportionally.
8. Existing project architecture and conventions are respected.
9. Every proposed dependency is justified (YAGNI).
10. Implementation scope is realistic, with remaining unknowns and assumptions stated explicitly.

---

## 6. Self-Contained Master Prompt Rules

Generate the **Ready-to-Execute Master Prompt** inside a single self-contained `markdown` block following `templates/master-prompt.md`. It MUST include all 8 sections (`A. Project Context`, `B. Architecture Decisions`, `C. Implementation Scope`, `D. Technical Constraints`, `E. Implementation Rules`, `F. Acceptance Criteria`, `G. Testing Requirements` with step-by-step build/test verification, and `H. Completion Report`) so another coding agent can execute it cold with zero reliance on prior chat history.
