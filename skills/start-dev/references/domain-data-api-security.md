# Domain, Database, API & Security by Design

Use this reference during **Phase 2 (Step 2)** whenever a blueprint involves persistent data, APIs/integrations, or authentication, authorization, and security boundaries.

---

## 1. Database & Domain Modeling Rules

Scale modeling complexity to the domain:
- **Simple CRUD systems:** Use straightforward entity models with explicit relational constraints—avoid unnecessary domain ceremony.
- **Complex business domains:** Identify bounded contexts, aggregates, aggregate roots, value objects, and explicit domain invariants.

### 10 Mandatory Data Modeling Rules
1. **No Unnecessary Entities:** Model only concepts required by confirmed workflows.
2. **No Unjustified Duplication:** Normalize by default; denormalize only for immutable historical snapshots (e.g., invoice line prices) or verified read bottlenecks.
3. **Explicit Relationship Cardinality:** State `1:1`, `1:N`, or `M:N` (with explicit join entity) and cascade/restrict delete rules.
4. **Keys, Uniqueness & Query-Driven Indexes:** Define primary keys, foreign keys, unique constraints, and indexes tied to real filter/sort paths.
5. **Concurrency & Transaction Boundaries:** Specify atomic transaction scopes and optimistic concurrency tokens (e.g., `RowVersion` / `ETag`) where concurrent updates occur.
6. **Audit & Retention / Soft-Delete:** Add audit fields (`CreatedAt`, `UpdatedAt`, actor ID) and soft-delete flags only where business, compliance, or recovery rules require them.
7. **Flag Sensitive Data:** Explicitly mark PII, credentials, financial fields, or regulated attributes requiring hashing, encryption, masking, or restricted retention.
8. **Never Expose Database Entities as Public API Contracts:** Map persistence entities to dedicated request/response DTOs at API and UI boundaries.
9. **Production Migration Compatibility:** For existing production databases, prefer additive, backward-compatible (expand/contract) changes and respect DBA/infrastructure ownership. Never assume existing tables or columns can be dropped or altered freely.
10. **Zero Speculative Fields:** Do not add unused placeholder columns (`ExtraData`, `MetadataJson`, `Reserved1`).

### Blueprint Database Design Checklist (When Persistence Applies)
Specify: **Entities**, **Attributes**, **Primary & Foreign Keys**, **Relationships & Cardinality**, **Unique/Check Constraints**, **Indexing Strategy**, **Audit/Soft-Delete Strategy** (if applicable), and **Migration Considerations**.

For existing repositories, explicitly tag every schema element:
- **`CONFIRMED EXISTING`** — Directly verified in DbContext, migrations, Prisma schema, or SQL scripts.
- **`PROPOSED NEW`** — New tables, columns, indexes, or constraints proposed for this task.
- **`UNKNOWN`** — Unverified legacy tables, triggers, external consumers, or DBA constraints.

---

## 2. API & Integration Design

Include this section **only when the application exposes or consumes APIs, RPC endpoints, webhooks, or external integrations**. Do not fabricate REST APIs for standalone CLIs, purely local tools, or server-rendered pages that need no HTTP API.

For each applicable endpoint or operation, define:
- **Operation & Method:** Route/action + HTTP method (or message/queue contract).
- **Request Model & Validation Rules:** Explicit DTO shape, required/optional fields, bounds, formats, and idempotency keys where retries occur.
- **Response Model:** Explicit DTO shape and success status codes (never raw ORM entities).
- **Authentication & Authorization:** Required identity scheme AND explicit role/permission/ownership check.
- **Error Responses:** Consistent error envelope (e.g., RFC 7807 `ProblemDetails` or existing repo error format) with zero internal stack traces or SQL errors exposed to clients.
- **Integration Dependencies:** External services, timeouts, retry/backoff expectations, and failure-isolation boundaries.

---

## 3. Authentication, Authorization & Security by Design

### Authentication vs. Authorization (Mandatory Separation)
**Never assume that authentication automatically provides authorization.** Define:
- **Authentication Mechanism:** How identity is verified (Cookie auth, OIDC/OAuth2, JWT Bearer, Windows/AD auth, API keys).
- **Session / Token Handling:** Lifetime, secure flags (`HttpOnly`, `Secure`, `SameSite`), refresh/revocation rules.
- **Authorization Strategy:** Roles, granular permissions/policies, and **resource-level access control** (tenant/owner verification).
- **Enforcement Boundary:** **Server-side authorization is the mandatory enforcement boundary**; UI visibility checks are convenience only. Apply **least privilege** across users, service accounts, and database roles.

### Proportional Threat & Risk Checklist
Address every risk applicable to the application's attack surface and deployment context:
- **Broken Access Control / IDOR:** Enforce server-side policy + resource ownership on every query and mutation.
- **Injection (SQL / Command / Template):** Enforce parameterized queries / ORM bindings; forbid string-concatenated SQL or shell commands.
- **Cross-Site Scripting (XSS):** Rely on framework output encoding; sanitize rich HTML only with proven libraries.
- **Cross-Site Request Forgery (CSRF):** Enforce antiforgery tokens / `SameSite` cookies for cookie-authenticated mutations.
- **Authentication & Session Weaknesses:** Strong password hashing (Argon2/PBKDF2/bcrypt), brute-force throttling/lockout where public-facing, safe token storage.
- **Sensitive Information Exposure:** Redact secrets/PII from logs and errors; project minimal DTO fields.
- **Insecure File Uploads (when applicable):** Enforce size limits, allow-listed extensions + content validation, and storage outside executable paths.
- **Secret Management:** Store secrets in environment variables or a secret manager. **Never place secrets, passwords, private keys, or connection string credentials in blueprints, ADRs, prompts, or source code.**
- **Insecure API Integrations:** Verify inbound webhook signatures, guard against SSRF on user-supplied URLs, and enforce outbound TLS + timeouts.

**Honesty Rule:** Keep controls proportional to actual application risk (e.g., air-gapped single-operator intranet tool vs internet-facing multi-tenant SaaS), and **never claim that a blueprint guarantees complete application security**.
