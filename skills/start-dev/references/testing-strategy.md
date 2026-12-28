# Adaptive Risk-Based Testing Strategy

Use this reference during **Phase 3** to select proportional test levels, design deterministic behavior-oriented tests, and integrate cleanly with existing test suites.

---

## 1. Risk Factors for Selecting Test Depth

Determine appropriate testing depth from verified project context:
1. Application complexity
2. Business criticality
3. Number of modules
4. Security sensitivity (authn/authz, PII, payments)
5. Integration complexity (DB, external APIs, queues)
6. Data integrity & concurrency requirements
7. Existing test infrastructure
8. Project technology & runtime constraints

---

## 2. Testing Categories (`A`–`G`)

Select only categories warranted by the task and risk profile:

- **A. Unit Testing:** Validate pure functions, domain rules, calculations, validators, boundaries, invalid inputs, business rule violations, and exceptions. Focus on observable behavior—avoid brittle tests that mirror internal implementation details.
- **B. Integration Testing:** Validate interactions across real boundaries (service + database/EF Core/Prisma/SQLAlchemy, API + auth middleware, transaction boundaries, external service adapters, message queues). Avoid mocking away the actual boundary being verified.
- **C. Functional / End-to-End Testing:** Validate complete user-visible workflows (login, registration, CRUD, approvals, payments, reporting, role-restricted actions).
- **D. API Testing (when APIs exist):** Verify HTTP methods, status codes, request validation, response DTO structure, server-side authorization (`401`/`403`), consistent error envelopes, pagination/filtering, duplicate/idempotent requests, and malformed inputs.
- **E. Database Testing (when persistence exists):** Verify relationships, FK/unique constraints, indexes, atomic transactions, rollback on failure, optimistic concurrency (`RowVersion`/ETag), migration compatibility, and data integrity. **Never execute tests against production databases or production data.**
- **F. UI Testing (when UI exists):** Verify core workflows, form validation, loading/empty/error states, responsive layouts, keyboard navigation & accessibility, destructive-action confirmation, and duplicate-submission prevention.
- **G. Regression Testing:** Scope tests to existing behaviors actually impacted by the change. Never mandate full E2E regression runs for localized or trivial changes when focused tests suffice.

---

## 3. 10 Testing Design Principles

1. Prefer behavior-oriented tests over implementation-specific tests.
2. Keep tests deterministic (control clocks, randomness, external I/O).
3. Avoid dependence on test execution order.
4. Isolate test data cleanly per test or transaction.
5. Never use production data or target production databases.
6. Make assertion failure messages clear and actionable.
7. Eliminate flaky timing/network dependencies.
8. Use realistic domain inputs and edge cases.
9. Test meaningful boundary conditions (empty, null, max, zero, unauthorized).
10. Avoid redundant test duplication; treat the testing pyramid (Unit > Integration > E2E) as a practical guideline rather than dogma.

Select frameworks matching the stack and existing repository (`xUnit`/`NUnit`, `vitest`/`jest`, `pytest`, `JUnit`, `PHPUnit`)—never introduce new test dependencies without clear justification.

---

## 4. Testing Strategy for Existing Projects

1. **Preserve Existing Test Infrastructure:** Reuse established test runners, fixtures, helpers, and CI conventions.
2. **No Unjustified Framework Swaps or Mass Rewrites:** Keep working tests intact.
3. **Impact-Driven Selection:** Identify existing tests affected by proposed changes and flag untested critical business logic for incremental coverage.
4. **Bug Fixes (`BUG_FIX`):** Whenever practical, write a failing regression test that reproduces the defect **before** applying the fix, then verify it passes afterward.
5. **Refactoring (`REFACTORING`):** Write or run characterization/regression tests proving external behavior, public APIs, and contracts remain unchanged.
6. **Missing Test Infrastructure:** If a repository has no automated tests yet, disclose the gap honestly (`NOT RUN` baseline) and recommend minimal, incremental tests focused on touched business rules rather than halting delivery for a full test suite rewrite.
