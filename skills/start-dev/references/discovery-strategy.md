# Adaptive Discovery Strategy & Context Confirmation

Use this reference during **Phase 1 (Steps 3–4)** to ask only high-leverage, intent-adapted questions and confirm context cleanly before blueprint synthesis.

---

## 1. Core Interview Rules

1. **Hard Cap — 4 Questions Maximum:** Never ask more than 4 questions in a discovery pass.
2. **Ask Fewer Whenever Sufficient (0–3):** Never pad to 4 questions. If the user's prompt and verified repository evidence already answer all critical decisions, ask **0 questions** and move straight to Step 4 (Context Confirmation) and Phase 2 (Blueprint).
3. **Reuse Repository & Prompt Facts:** Cross-check every candidate question against the user's message and `VERIFIED` findings from `references/project-intelligence.md`. Never re-ask facts already answered (e.g., never ask for tech stack, framework version, or folder layout when manifests already confirm them).
4. **Assume Non-Critical Defaults Explicitly:** Do not block the user for minor details (internal helper names, standard HTTP status codes, existing formatting conventions). Make reasonable assumptions and list them transparently in Context Confirmation.
5. **Stop Only for Critical Unknowns:** Ask only when missing information would materially alter scope, user workflow, data integrity, permissions/security, public API/schema contracts, or migration strategy.
6. **Ambiguous Requests:** If the user's intent is unclear or conflates multiple intents (e.g., *"fix and improve the orders module"*), ask **1–2 minimal disambiguation questions** first (what is broken vs what new behavior or cleanup is wanted) before designing a blueprint.

---

## 2. Intent-Adaptive Question Guides

Use these as **selection guides, not rigid questionnaires**. Pick only what is still `UNKNOWN` and critical:

### A. `NEW_PROJECT`
- What core problem and primary user workflow should the application solve?
- Who will use it, and what UI/UX direction or density fits (if UI applies)?
- What platform, tech stack, database, or deployment constraints exist?
- What are the must-have v1 features and hard constraints (auth, offline, hardware, scale)?

### B. `EXISTING_PROJECT`
- What is your immediate goal (understand architecture, plan the next milestone, add a feature, or stabilize)?
- Which module, workflow, or pain point should we focus on first?
- Are there runtime dependencies, external integrations, or local setup constraints not visible in the repository?
- Are there delivery boundaries (frozen areas, test expectations, or target release constraints)?

### C. `NEW_FEATURE`
- What exact functionality, inputs/outputs, and user workflow should be added?
- Who uses this feature and what permission/authorization rules apply?
- Are there integration touchpoints, side effects, or data constraints?
- What acceptance criteria define a successful implementation?

### D. `BUG_FIX`
- What is the expected behavior versus what actually happens?
- How can the issue be reliably reproduced (steps, payload, or input)?
- Are there relevant error messages, stack traces, logs, or recent changes?
- Are there edge cases or backward-compatibility constraints the fix must preserve?

### E. `REFACTORING`
- Which specific area or module should be improved, and what concrete problem exists today?
- Must all existing external behavior, public APIs, and data contracts remain strictly unchanged?
- What measurable result defines success (testability, separation of concerns, readability, performance)?
- What is the acceptable change radius (single service/module vs cross-cutting)?

### F. `MODERNIZATION`
- What is the target framework, library, database, or platform version? *(Current version should already be `VERIFIED` from manifests when present.)*
- What compatibility constraints must hold (clients, OS, data formats, third-party packages)?
- Should this be an incremental migration or a single-step upgrade, and is data migration required?
- Are there downtime, rollback, or staged rollout requirements?

---

## 3. Step 4 — Context Confirmation & Handoff Protocol

Before generating the Phase 2 Blueprint & Master Prompt, present a concise confirmation block:

- **For Existing Projects:**
  1. State **Detected Intent** (`EXISTING_PROJECT`, `NEW_FEATURE`, `BUG_FIX`, `REFACTORING`, `MODERNIZATION`, or `AMBIGUOUS`).
  2. Output the concise **Project Intelligence Report** (`references/project-intelligence.md`).
  3. List **Confirmed Scope & Explicit Assumptions** (separating confirmed requirements from reasonable defaults).
- **For New Projects:**
  1. State **Detected Intent** (`NEW_PROJECT`).
  2. Output a crisp 3–5 bullet **Context Summary** (Core Objective, Stack & Target, UI/UX Direction, Hard Constraints, Explicit Assumptions).

**Handoff Decision:**
- If **1–4 critical questions** remain unanswered, present the confirmation/intelligence summary + questions and **stop** to wait for the user's reply.
- If **0 critical questions** remain (all critical inputs are already supplied or verified), proceed **immediately** to **Phase 2: Blueprint & Master Prompt Synthesis** in the same turn.
