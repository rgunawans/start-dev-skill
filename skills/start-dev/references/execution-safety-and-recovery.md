# Change Control, Project Protection, Safety, Context & Failure Recovery

Use this reference during **Phase 4** to protect existing codebases, enforce database/infrastructure safety, manage execution context leanly, recover cleanly from failures, and report honest progress.

---

## 1. Change Control & Scope Protection

During execution: follow approved requirements/blueprint; avoid unrelated refactoring, unjustified public API changes, unnecessary dependencies, unapproved stack changes, or silent scope expansion; record all necessary deviations.

Classify mid-flight discoveries strictly into three categories:
- **`REQUIRED_CHANGE`:** Necessary to implement the approved functionality correctly -> implement within scope and document the adjustment.
- **`DISCOVERED_IMPROVEMENT`:** Useful optimization or cleanup outside approved scope -> **log separately in the improvement backlog; do NOT implement automatically.**
- **`BLOCKING_ISSUE`:** Problem preventing safe or correct implementation -> **halt affected tasks and report before proceeding.**

**Mid-Flight Requirement Change Protocol:**
1. Identify affected tasks.
2. Reassess dependency edges.
3. Update acceptance criteria.
4. Recalculate remaining task sequence.
5. **Preserve valid completed (`DONE`) work** wherever possible.

---

## 2. Existing Project & Uncommitted User Changes Protection

Before modifying files in an existing repository, inspect `git status` (when available), detect uncommitted user edits, review affected implementations/dependencies, and check existing conventions. Treat user-modified files as **protected working material**.

**10 Mandatory Protection Rules:**
1. Never discard uncommitted user changes.
2. Never reset or overwrite unrelated files.
3. Never use destructive Git commands (`git reset --hard`, `git checkout --`, `git clean -fd`) as shortcuts.
4. Never automatically force-push.
5. Prefer targeted, minimal edits over broad full-file replacement.
6. Preserve existing configuration values.
7. Never expose sensitive configuration data or secrets.
8. Identify and disclose backward-compatibility risks.
9. Preserve existing public APIs unless modification is explicitly required.
10. Avoid unnecessary database restructuring.

---

## 3. Database, Infrastructure & Dependency Safety

- **Database Safety:** Review schema relationships, production data compatibility, and migration artifacts; verify model-to-migration consistency. **Never automatically apply database migrations against production environments.** Never delete or overwrite existing production records. Require explicit user authorization before any destructive data operation.
- **Infrastructure Safety:** Never modify production configuration, firewall/network policies, DNS, deployment pipelines, or live production services without explicit approval. Never expose secrets.
- **Dependency Management:** Prefer existing dependencies; explicitly explain and verify compatibility for every newly required package; avoid unnecessary upgrades; **never run unknown installation scripts**.

---

## 4. Context Management & Selective State Files

Execute with tight context discipline:
1. Load only blueprint sections and source files relevant to the current task.
2. Never repeatedly re-read the entire repository or re-run completed Phase 1 discovery.
3. Preserve key implementation decisions, task statuses, and verification evidence.
4. Summarize completed work concisely for downstream tasks and reuse existing code.

**State Persistence Rule:** For longer multi-checkpoint implementations, persist concise state in `IMPLEMENTATION_PLAN.md` (via `templates/implementation-plan.md`, and optionally `IMPLEMENTATION_LOG.md` if auditability benefits) and keep it updated consistently rather than relying solely on chat memory. **Do NOT create tracking files automatically for small bug fixes or single-task edits.**

---

## 5. Controlled 7-Step Failure & Recovery Management

When implementation or verification fails:
1. **Capture Actual Failure:** Record exact error/test output (never fabricate).
2. **Classify Root Cause:**
   - `Implementation defect`
   - `Incorrect requirement`
   - `Architecture inconsistency`
   - `Environment limitation`
   - `Dependency failure`
   - `Test infrastructure issue`
   - `External service unavailability`
3. **Assess Blast Radius:** Identify affected task and downstream dependent tasks (keep dependents halted while critical prerequisites fail).
4. **Propose Targeted Correction:** Smallest safe fix addressing root cause.
5. **Apply Correction:** Only when safe and within approved scope.
6. **Re-Run Relevant Verification:** Confirm with fresh execution output.
7. **Update Statuses Honestly:** Record actual task status (`DONE` / `FAILED` / `BLOCKED`) and Phase 3 verification status (`PASS` / `FAIL` / `BLOCKED` / `NOT RUN`).

**Anti-Cheating Rules:**
- Never repeatedly blind-retry the same failing command without changing inputs or diagnosis.
- Never hide failures by disabling tests, weakening compiler/lint rules, or replacing meaningful tests with trivial assertions.
- Never claim task or feature completion when verification is incomplete or failing.
- When environment or external services prevent execution, mark checks/tasks `BLOCKED` (or `NOT RUN`) transparently.

---

## 6. Progress Reporting Discipline

At meaningful checkpoints and completion, use `templates/progress-report.md` covering: Implementation Summary, Task Progress counts across all 7 statuses, Files Changed, Actual Verification Results, Deviations, Remaining Work, and Risks.

- **Never invent arbitrary completion percentages** when meaningful task weights do not exist.
- **Never claim a feature is complete** while required tasks remain `PENDING`, `READY`, `IN_PROGRESS`, `BLOCKED`, or `FAILED`.
