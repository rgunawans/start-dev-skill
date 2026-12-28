# Implementation Plan & Execution State: <Project / Feature Name>

- **Intent:** `<NEW_PROJECT | EXISTING_PROJECT | NEW_FEATURE | BUG_FIX | REFACTORING | MODERNIZATION>`
- **Execution Mode:** `<PLAN_MODE | GUIDED_EXECUTION | AUTONOMOUS_EXECUTION>` *(Default: `GUIDED_EXECUTION`)*
- **Blueprint Reference:** <Inline blueprint / `ARCHITECTURE.md` / `docs/decisions/ADR-*.md`>
- **Protected Working Tree Notes:** <Uncommitted user files detected via `git status`, or `Clean working tree`>

## 1. Architecture-Aligned Dependency Graph & Execution Grouping
```text
<e.g., T-001 (Foundation) -> [T-002 (Module A) || T-003 (Module B)] -> Checkpoint 1 -> T-004 (Integration)>
```
- **Critical Path:** `<T-001 -> T-002 -> T-004>`
- **Parallel-Eligible Groups (Disjoint Files Only):** `<[T-002, T-003] or None (sequential)>`
- **Serialized Shared-File Constraints:** `<Tasks sharing files kept strictly sequential>`

## 2. Checkpoints
- **Checkpoint 1 (<Milestone Name>):** After `<T-001..T-002>` — verify `<build/tests/contracts>`.
- **Checkpoint 2 (<Milestone Name>):** After `<T-003..T-004>` — verify `<integration/acceptance/gates>`.

## 3. Task Breakdown (11-Field Specification)

| Task ID | Task Name | Dependencies | Risk | Complexity | Task Status | Verification Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `T-001` | `<Meaningful deliverable>` | `None` | `LOW` | `S` | `READY` | `NOT RUN` |

### Task Detail: `T-001` — `<Task Name>`
- **Objective:** `<Why this task exists>`
- **Description:** `<Concrete scoped changes>`
- **Expected Deliverables:** `<Observable code/schema/test deliverables>`
- **Relevant Files / Modules:** `<Exact paths>`
- **Dependencies:** `<None | Task IDs>`
- **Acceptance Criteria:** `<Verifiable conditions>`
- **Required Verification:** `<Applicable Phase 3 checks>`
- **Risk / Complexity:** `<LOW | MEDIUM | HIGH | CRITICAL>` / `<S | M | L>`
- **Task Status:** `<PENDING | READY | IN_PROGRESS | BLOCKED | DONE | FAILED | SKIPPED>`

## 4. Discovered Out-of-Scope Improvements (Logged Only — Not Auto-Implemented)
- *(None yet)*
