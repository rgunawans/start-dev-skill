# Implementation Orchestration, Task Decomposition, Dependencies, Modes & Checkpoints

Use this reference during **Phase 4** to convert an approved Phase 2/3 technical blueprint into an ordered, verifiable sequence of implementation tasks and execute them incrementally without architectural drift.

---

## 1. Implementation Orchestration Engine & Anti-Drift Rule

Use the approved technical blueprint as the primary specification across requirements, architecture boundaries, module responsibilities, DB dependencies, API contracts, UI dependencies, authn/authz, testing requirements, acceptance criteria, coding conventions, and project constraints.

**Anti-Drift Rule:** Do **not** independently redesign the architecture during implementation. If a significant architectural issue is discovered mid-flight:
1. Stop the affected work immediately.
2. Explain the issue clearly with code/blueprint evidence.
3. Describe its technical and downstream task impact.
4. Propose a concrete resolution.
5. Update the blueprint or ADR only after user approval.

---

## 2. Task Decomposition (11 Mandatory Fields)

Break implementation into **meaningful, independently verifiable units**—never micro-tasks (bad: *"add one using statement"*, *"create one property"*, *"modify a single line"*). Group closely related changes so each task can be inspected and verified without excessive context.

Every task in `templates/implementation-plan.md` MUST define:
1. **Task ID** (e.g., `T-001`)
2. **Task Name** (concise imperative deliverable)
3. **Objective** (why this task exists)
4. **Description** (concrete scope of changes)
5. **Expected Deliverables** (verifiable outputs)
6. **Relevant Files / Modules** (exact paths or module boundaries)
7. **Dependencies** (prerequisite Task IDs, or `None`)
8. **Acceptance Criteria** (objectively verifiable conditions)
9. **Required Verification** (applicable Phase 3 build/test/static/security checks)
10. **Risk Level** (`LOW` | `MEDIUM` | `HIGH` | `CRITICAL`)
11. **Estimated Complexity** (`S` | `M` | `L`)

---

## 3. Architecture-Aligned Task Dependency Management

Map prerequisite, dependent, independent, critical-path, and parallel-safe tasks according to the **actual selected architecture** (e.g., `Foundation -> Domain -> Persistence -> Application -> API/UI -> Integration` for Clean/Layered; feature slice-by-slice for Vertical Slice; foundation -> independent modules -> integration for Modular Monolith; failing repro test -> fix -> regression verify for `BUG_FIX`).

**7 Mandatory Dependency & Parallelism Rules:**
1. Never execute a task before all required prerequisites are `DONE`.
2. Detect and resolve circular dependencies before execution starts.
3. Avoid artificial dependencies between truly independent modules.
4. Execute independent tasks in parallel only when practical and supported by the environment; otherwise run sequentially.
5. **Shared-File Serialization:** Never run tasks concurrently if they modify the same file(s)—keep shared-file tasks strictly sequential.
6. Never introduce multi-agent orchestration merely to parallelize simple work.
7. Parallel execution must still satisfy every dependency and Phase 3 verification gate.

---

## 4. Three Implementation Modes

Allow the user to select the execution mode. **Default to `GUIDED_EXECUTION` when unspecified.**

| Mode | Purpose | Behavior & Guardrails |
| :--- | :--- | :--- |
| **`PLAN_MODE`** | Plan & review only | Decompose blueprint into tasks, dependency graph, risks, criteria, and tests. **Zero application source code modifications.** |
| **`GUIDED_EXECUTION`** *(Default)* | Incremental execution with visibility | Present next task & scope, implement, run Phase 3 verification, report results, update task status, and pause at meaningful checkpoints or user decisions. Do not nag for permission on ordinary, reversible edits within approved scope. |
| **`AUTONOMOUS_EXECUTION`** | Continuous dependency-ordered execution | Execute approved tasks in dependency order, apply repo conventions, run quality gates, resolve routine defects, and update progress—stopping **immediately** for major architectural decisions, blocking ambiguities, or destructive/irreversible operations. |

---

## 5. Repeatable 7-Step Atomic Task Lifecycle

Execute every task through these 7 steps:
1. **STEP 1 — Context Review:** Read only relevant blueprint sections, existing implementation, related files, dependencies, and affected modules.
2. **STEP 2 — Implementation Plan:** Confirm files to create/modify, technical risks, and acceptance criteria.
3. **STEP 3 — Implementation:** Implement cleanly following repo conventions and architecture boundaries; reuse existing code; zero unrelated refactoring; zero `// TODO` placeholders or hidden mock responses.
4. **STEP 4 — Verification:** Run proportional Phase 3 checks (build, unit/integration/regression tests, static/type checks, API/security/UI checks matched to the change).
5. **STEP 5 — Result Review:** Verify whether task acceptance criteria are genuinely satisfied by observed outputs.
6. **STEP 6 — Progress Update:** Update task status and record Phase 3 verification evidence.
7. **STEP 7 — Next Task:** Advance to the next eligible (`READY`) task only after required prerequisites and quality gates pass.

---

## 6. Standardized Task Statuses (Distinct from Verification Statuses)

Keep **Task Status** strictly separate from **Phase 3 Verification Status** (`PASS` | `FAIL` | `BLOCKED` | `NOT RUN` | `NOT APPLICABLE`):

- **`PENDING`:** Not started; waiting on prerequisites or turn.
- **`READY`:** All required prerequisite tasks are `DONE`; eligible to start.
- **`IN_PROGRESS`:** Implementation actively underway.
- **`BLOCKED`:** Cannot proceed due to an identified dependency, blocker, or environmental limitation.
- **`DONE`:** Implementation **and** all required task-level acceptance criteria & verification checks have passed. *(Writing code alone is never `DONE`.)*
- **`FAILED`:** Executed, but failed acceptance or verification requirements.
- **`SKIPPED`:** Intentionally excluded with an explicit documented reason.

---

## 7. Meaningful Checkpoints

Place checkpoints after logical task groups (e.g., Foundation, Core Domain, Persistence, Core Features, Presentation, Integration)—never pause after every trivial file edit, and never push past a checkpoint showing an architectural or data-integrity defect.

At every checkpoint (`templates/progress-report.md`):
1. Summarize completed work.
2. List pending work.
3. Report blocked/failed tasks.
4. Present actual build and test results.
5. Report any architectural deviations.
6. Confirm downstream tasks remain valid.
7. Update the implementation plan if required.

In `GUIDED_EXECUTION`, present the checkpoint report and proceed per user direction; in `AUTONOMOUS_EXECUTION`, continue only while downstream tasks stay inside approved scope with no intervention required.
