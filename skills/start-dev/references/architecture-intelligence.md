# Architecture Intelligence Engine, Decision Matrix & ADRs

Use this reference during **Phase 2 (Step 1)** to choose an appropriate architecture based on evidence, explain trade-offs transparently, reject over-engineering, and emit lightweight ADRs only when decisions are architecturally significant.

---

## 1. 12-Factor Architecture Evaluation

Before selecting or evolving an architecture, evaluate these 12 factors using Phase 1 `VERIFIED` / `INFERRED` findings and confirmed user requirements (mark missing critical inputs as `UNKNOWN`—never invent certainty):

1. **Project complexity** (single-purpose utility vs multi-workflow business system vs enterprise platform)
2. **Business domain complexity** (straightforward CRUD vs rich invariants, workflows, and state transitions)
3. **Number of application modules** (1 core module vs multiple distinct functional domains)
4. **Data ownership & relationships** (shared relational model vs isolated module/service data ownership)
5. **Integration requirements** (standalone vs webhooks, external APIs, queues, hardware, legacy systems)
6. **Scalability expectations** (verified workload/concurrency needs—never assume hyperscale by default)
7. **Security & compliance requirements** (public vs internal, multi-tenancy, PII, audit trails, regulatory rules)
8. **Team size & capabilities** (solo/small team vs multiple autonomous squads)
9. **Existing technology stack** (runtime, ORM, UI framework, ecosystem idioms)
10. **Existing architectural conventions** (preserve established patterns on existing repositories)
11. **Deployment environment** (single VM / air-gapped on-prem / IIS / serverless / containers / cloud)
12. **Maintenance expectations** (short-lived tool vs multi-year actively evolved product)

---

## 2. Supported Architecture Patterns & Selection Rules

Never select an architecture by trend or popularity. Choose the **simplest architecture that satisfies verified constraints** (or a pragmatic hybrid when justified):

| Pattern | Code | Best Fit | Avoid When |
| :--- | :--- | :--- | :--- |
| **Simple Layered** | `SIMPLE_LAYERED` | Small apps, CRUD systems, internal utilities, straightforward workflows (`UI/API` -> `Services` -> `Data`). | Many coupled modules or complex domain invariants require strict isolation. |
| **Modular Monolith** | `MODULAR_MONOLITH` | Multi-module business apps needing clear module boundaries and independent evolution within a single deployment unit. | Tiny single-entity CRUD apps (unnecessary module ceremony). |
| **Clean Architecture** | `CLEAN_ARCHITECTURE` | Systems needing strict inward dependency boundaries (`Domain` -> `Application` -> `Infrastructure` -> `Presentation`), framework isolation, and long-term testability. Apply `references/clean-solid.md`. | Simple CRUD apps where extra layers add boilerplate without protecting real business rules. |
| **Vertical Slice** | `VERTICAL_SLICE` | Feature-oriented apps where organizing handlers/DTOs/UI by use case (`Features/<Slice>/`) keeps changes localized and AI-friendly. | Trivial scripts or legacy codebases with an established horizontal layout. |
| **Domain-Driven Design** | `DDD` | Complex business domains with rich invariants, bounded contexts, aggregates, value objects, and domain events. | Straightforward data-entry / CRUD workflows. |
| **Microservices** | `MICROSERVICES` | **Only** when independent deployment lifecycles, multiple autonomous teams, strict fault/compliance isolation, or distinct scaling profiles genuinely require distributed services. | Small/medium teams, tightly coupled data models, or restrictive single-host/on-prem environments. |

**Pragmatic Hybrids:** Combine patterns when practical (e.g., `Clean Architecture + Vertical Slices`, or `Modular Monolith + Vertical Slices` using DDD inside complex modules and Simple Layered inside simple modules).

**Existing Repository Rule & Anti-Overengineering Pushback:**
- On existing repositories, default to **Architecture Preservation** (`references/project-intelligence.md`) unless verified structural defects or modernization goals justify evolutionary change.
- **Unjustified Microservices / Complexity Pushback:** If the user explicitly requests microservices (or heavy DDD/Clean layers) for a project whose team size, domain complexity, or deployment constraints do not justify distributed overhead, push back constructively: include their requested pattern in the Decision Matrix, explain the operational/networking/data-consistency costs in plain language, recommend the simpler fitting alternative (`Simple Layered` or `Modular Monolith`), and state the concrete future triggers that would justify splitting later.

---

## 3. Mandatory 7-Point Architecture Recommendation

Every architecture recommendation (new projects, modernizations, or structural changes) MUST include all 7 items:

1. **Recommended Architecture:** Selected pattern (or hybrid) / preserved architecture.
2. **Why It Fits:** Direct link to the evaluated project factors and constraints.
3. **Benefits:** Concrete engineering and operational advantages for this context.
4. **Trade-Offs:** Honest limitations, costs, or discipline required.
5. **Alternatives Considered:** At least two realistic alternatives evaluated.
6. **Why Alternatives Were Not Selected:** Clear, context-specific reasons each alternative was rejected.
7. **Future Evolution Triggers:** Concrete conditions/metrics that would justify changing or evolving the architecture later.

---

## 4. Plain-Language Technical Decision Matrix

For significant architectural, database, or integration decisions, compare options in plain language across these 7 dimensions—**do not invent arbitrary numeric scores** unless backed by measured criteria:

| Dimension | Option A (Recommended) | Option B (Alternative) | Option C (Alternative) |
| :--- | :--- | :--- | :--- |
| **Simplicity** | Plain-language assessment | ... | ... |
| **Maintainability** | ... | ... | ... |
| **Implementation Complexity** | ... | ... | ... |
| **Compatibility** | ... | ... | ... |
| **Operational Cost** | ... | ... | ... |
| **Scalability** | ... | ... | ... |
| **Security Implications** | ... | ... | ... |

---

## 5. Lightweight Architecture Decision Records (ADR)

Emit an ADR using `templates/architecture-decision-record.md` **only for significant architectural decisions** (initial architecture selection for multi-module/enterprise apps, database engine migration, service boundary split, auth architecture change, or breaking integration change). **Never generate ADRs for trivial choices or routine bug fixes.**

- **Default Path (when persisted):** `docs/decisions/ADR-NNN-<kebab-title>.md` (e.g., `docs/decisions/ADR-001-architecture-selection.md`).
- **Existing Project Decision Classification (Mandatory):**
  - `Discovered Existing` — Directly verified in repository code, manifests, or existing ADRs. **Never present inferred historical rationale as confirmed fact.**
  - `Proposed (AI)` — New architectural recommendation supported by explicit trade-offs.
  - `Requires User Approval` — High-impact, breaking, or infrastructure-constrained decision awaiting explicit user sign-off.
