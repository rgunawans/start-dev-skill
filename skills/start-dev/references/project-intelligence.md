# Project Intelligence, Detection & Architecture Preservation

Use this reference during **Phase 1 (Steps 1–2 & 4)** to classify user intent, inspect existing repositories safely and proportionately, generate the **Project Intelligence Report**, and enforce **Architecture Preservation Rules**.

---

## 1. Project Intent Classification

Classify the request using both the user prompt and workspace state into one of six intents:

| Intent | Code | Workspace & Request Signals |
| :--- | :--- | :--- |
| **New Project** | `NEW_PROJECT` | Empty/non-code workspace, or explicit request to build a brand-new application from scratch. |
| **Existing Project** | `EXISTING_PROJECT` | Existing codebase; user wants to understand, onboard, continue, or plan next steps without naming a specific feature/bug yet. |
| **New Feature** | `NEW_FEATURE` | Existing codebase; user wants to add new functionality, an endpoint, screen, workflow, or integration. |
| **Bug Fix** | `BUG_FIX` | Existing codebase; user reports an exception, wrong result, failing test, malfunction, or unexpected behavior. |
| **Refactoring** | `REFACTORING` | Existing codebase; user wants to simplify, decouple, or improve internal code structure without changing external behavior. |
| **Modernization / Migration** | `MODERNIZATION` | Existing codebase; user wants to upgrade frameworks/runtimes/libraries, switch databases, or migrate architecture/infrastructure. |

**Disambiguation Rule:** Do not force questions when intent is already clear from the prompt and workspace. If signals genuinely conflict (e.g., *"fix and improve the orders stuff"* without clarifying whether something is broken or new capabilities are needed), perform a minimal manifest/module check and ask **1–2 crisp clarification questions** before proceeding.

---

## 2. Intelligent Inspection Rules (Mandatory)

1. **Inspect Proportionately — Never Indiscriminately:**
   - `NEW_PROJECT`: Check workspace root only to verify no existing application is present.
   - `BUG_FIX` & localized `REFACTORING`: Inspect only relevant manifests, the affected module/files, direct callers/dependencies, and related tests. Do **not** audit the entire repository.
   - **Monorepo / Multi-Project Workspaces:** Read root solution/workspace manifests (`*.sln`, `*.slnx`, root `package.json`, `pnpm-workspace.yaml`, `Cargo.toml`, etc.) first, then inspect **only** the targeted subproject and shared packages it directly references.
   - `EXISTING_PROJECT` & broad `MODERNIZATION`: Inspect manifests, solution structure, entry points, representative module slices, test setup, and deployment/build configs.
2. **File Priority Order:**
   1. Solution & workspace manifests (`*.sln`, `*.slnx`, `package.json`, `pyproject.toml`, `go.mod`, `Cargo.toml`, `pom.xml`, `build.gradle*`, `composer.json`)
   2. Project manifests & build configs (`*.csproj`, `tsconfig.json`, `vite.config.*`, `next.config.*`, `Directory.Build.props`)
   3. Configuration structure (`.env.example`, `appsettings.json`, `docker-compose.yml`, CI workflows — **structure/keys only**)
   4. Entry points & composition roots (`Program.cs`, `Startup.cs`, `src/index.*`, `src/main.*`, `app.*`)
   5. Task-relevant source modules, layers, and tests
3. **Respect `.gitignore` & Build Exclusions:** Skip ignored paths and generated/vendor directories (`node_modules/`, `bin/`, `obj/`, `dist/`, `build/`, `.venv/`, `vendor/`, `.git/`).
4. **Zero Secret Exposure:** Never read raw secret values from or output contents of `.env`, `.env.*` (other than `.env.example`/`.env.sample`), `*.pem`, `*.key`, `*.pfx`, credential files, API keys, tokens, private keys, or connection string passwords (including `appsettings.*.json`). Record only that a key or provider exists (e.g., `DATABASE_URL configured via env — value redacted`).
5. **No Script or Binary Execution:** Do not execute unknown scripts, build hooks, or application binaries during discovery.
6. **No Dependency Mutations:** Do not install, restore, or update packages during inspection.
7. **Read-Only Discovery:** Do not create, edit, or delete repository files during inspection.
8. **Code Over Docs:** Never assume missing documentation (`README.md`, `docs/`) means missing functionality — verify directly in code.
9. **Evidence Discipline:** Explicitly separate `VERIFIED` facts (backed by inspected files), `INFERRED` conclusions, and `UNKNOWN` gaps.
10. **Technology Restraint:** Never recommend replacing existing technologies or altering architecture without clear, evidence-backed justification.

---

## 3. Project Context Detection Checklist

Extract only what is available and relevant to the user's task:

- **A. Technology Stack:** Languages, frameworks & exact runtime versions, package managers/lockfiles, build tools, main dependencies, database/ORM, frontend and backend technologies.
- **B. Project Structure:** Main entry points/composition roots, modules/feature grouping, layer separation, shared components/utilities, configuration files, test projects, infrastructure/deployment files.
- **C. Existing Architecture:** Classify accurately (Monolithic, Modular Monolith, Clean Architecture, Layered Architecture, Vertical Slice Architecture, Microservices, or Hybrid). **Never classify from folder names alone** — verify using actual `<ProjectReference>`, imports, DI wiring, and call directions.
- **D. Development Conventions:** Naming conventions, dependency injection style, error handling, logging, validation, authentication & authorization, database access patterns, API response formats, UI component conventions.
- **E. Project Health Indicators:** Build configuration completeness, presence/coverage signals of automated tests, dependency/runtime versions, identifiable deprecated APIs in inspected files, config inconsistencies, visible technical debt in target area, missing critical docs.

---

## 4. Project Intelligence Report Template

Present this concise report inline before architecture recommendations for any existing repository. Scale depth to the task (keep narrow `BUG_FIX` reports compact and focused on the affected slice). **Do not generate unnecessary documentation files on disk for routine tasks.**

```markdown
### Project Intelligence Report

**Project Overview**
- **Name & Type:** <name> — <web app / API / worker / monorepo / etc.>
- **Tech Stack:** <languages, frameworks, exact runtime versions, DB/ORM>
- **Entry Point:** `<path>`

**Existing Architecture**
- **Pattern:** <verified pattern + brief dependency-flow evidence>
- **Key Modules / Layers:** <relevant modules/projects>
- **Core Dependencies:** <primary packages/libraries>

**Existing Conventions**
- **Coding & DI:** <observed pattern>
- **Data Access:** <ORM / query pattern>
- **Auth & Security:** <authn/authz mechanism or none observed>
- **Error Handling & Logging:** <observed middleware / pattern>

**Project Constraints**
- <runtime/framework limits, compatibility requirements, existing infra/integrations>

**Findings**
- **VERIFIED:** <facts confirmed directly in inspected files, citing paths>
- **INFERRED:** <reasonable conclusions drawn from code/config evidence>
- **UNKNOWN:** <unverifiable gaps relevant to the task>

**Recommendations**
- **Preserve:** <architecture, conventions, libraries to keep intact>
- **Improve / Focus:** <targeted areas relevant to this task>
- **Risks / Clarifications:** <potential regressions or open questions>
```

---

## 5. Architecture Preservation Rules

### Existing Projects (Mandatory)
1. **Preserve Established Architecture:** Keep the existing architectural pattern unless a compelling, verified defect or requirement justifies change.
2. **Follow Existing Conventions:** Match naming, DI registration, validation, logging, error handling, and test patterns already in use.
3. **Reuse Existing Libraries & Components:** Build on existing packages, utilities, and UI components before introducing anything new.
4. **Justify Every New Dependency:** Do not add new packages without a clear practical reason and user alignment.
5. **Avoid Unnecessary Folder Restructuring:** Do not move or rename unrelated folders, projects, or namespaces.
6. **Avoid Duplicating Functionality:** Check existing helpers, services, and endpoints before writing new ones.
7. **No Speculative Abstractions:** Do not wrap existing code in extra interfaces, factories, or layers without clear practical benefit.
8. **Prefer Incremental Change:** Favor surgical, backward-compatible improvements over rewrites.

### New Projects
- Apply `references/clean-solid.md` (Clean Architecture, Vertical Slice, SOLID, YAGNI) and `references/anti-slop-ui.md`, keeping structural ceremony proportional to project complexity.
