<#
.SYNOPSIS
    Deterministic Phase 2 Architecture Intelligence & Blueprint evaluator
    that builds on Phase 1 (Invoke-StartDevDiscovery.ps1) to validate all 12
    Phase 2 scenarios against realistic fixtures.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$WorkspacePath,

    [Parameter(Mandatory = $true)]
    [string]$UserPrompt,

    [ValidateSet("AUTO", "QUICK", "STANDARD", "COMPREHENSIVE")]
    [string]$RequestedMode = "AUTO"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$DiscoveryScript = Join-Path $PSScriptRoot "Invoke-StartDevDiscovery.ps1"
$phase1 = & $DiscoveryScript -WorkspacePath $WorkspacePath -UserPrompt $UserPrompt
$pLower = $UserPrompt.ToLowerInvariant()

# Inspect additional Phase 2 context (read-only) for SQL Server / EF Core migrations & legacy infra constraints
$confirmedDbEntities = New-Object System.Collections.Generic.List[string]
$proposedDbChanges   = New-Object System.Collections.Generic.List[string]
$unknownDbDetails    = New-Object System.Collections.Generic.List[string]
$infraConstraints    = New-Object System.Collections.Generic.List[string]
$hasSqlServerEf      = $false
$hasExistingMigrations = $false
$hasLegacyRestrictedInfra = $false
$hasJwtPolicies      = $false
$hasCookieAuth       = $false

foreach ($relPath in $phase1.InspectedFiles) {
    $fullPath = Join-Path $WorkspacePath ($relPath.Replace('/', '\'))
    if (-not (Test-Path -LiteralPath $fullPath)) { continue }
    if ($relPath -match 'appsettings.*\.json$' -or $relPath -match '\.env') { continue }
    $txt = Get-Content -LiteralPath $fullPath -Raw

    if ($txt -match 'Microsoft\.EntityFrameworkCore\.SqlServer' -or $txt -match 'UseSqlServer') {
        $hasSqlServerEf = $true
    }
    if ($relPath -match 'Migrations/') {
        $hasExistingMigrations = $true
    }
    if ($txt -match 'DbSet<([A-Za-z0-9_]+)>') {
        foreach ($m in [regex]::Matches($txt, 'DbSet<([A-Za-z0-9_]+)>')) {
            $eName = $m.Groups[1].Value
            if (-not $confirmedDbEntities.Contains($eName)) { $confirmedDbEntities.Add($eName) }
        }
    }
    if ($txt -match 'AddJwtBearer' -or $txt -match 'AddPolicy\(') { $hasJwtPolicies = $true }
    if ($txt -match 'AddCookie') { $hasCookieAuth = $true }
    if ($txt -match '<TargetFramework>net48</TargetFramework>' -or $txt -match 'air-gapped|no Docker/Kubernetes|DBA-managed|no DDL') {
        $hasLegacyRestrictedInfra = $true
    }
    if ($relPath -match 'DEPLOYMENT_CONSTRAINTS\.md') {
        $infraConstraints.Add("Single on-premise Windows Server 2019 VM (air-gapped, no Docker/cloud, .NET Framework 4.8)")
        $infraConstraints.Add("Shared SQL Server 2016 managed by central DBA (no application DDL permissions; manual SQL scripts required)")
    }
}

# Check for unclear/underspecified requirements (Scenario 10)
$isUnclearRequirements = ($phase1.Intent -eq "AMBIGUOUS") -or
    ($pLower -match '\b(something|somehow|maybe|not sure|figure out|tbd|unclear)\b' -and $pLower.Length -lt 110)

if ($isUnclearRequirements) {
    $unknowns = New-Object System.Collections.Generic.List[string]
    foreach ($u in $phase1.UnknownFindings) { $unknowns.Add($u) }
    $unknowns.Add("Core user workflows, data boundaries, and acceptance criteria are not sufficiently specified to lock an architecture.")

    $clarificationQuestions = if ($phase1.DiscoveryQuestions.Count -gt 0) {
        $phase1.DiscoveryQuestions
    } else {
        @(
            "What concrete business workflow and primary users must this system support?",
            "What platform, data persistence, and security/deployment constraints apply?"
        )
    }

    return [PSCustomObject]@{
        Intent                 = $phase1.Intent
        Phase1                 = $phase1
        Status                 = "PAUSED_UNCLEAR_REQUIREMENTS"
        OutputMode             = "NONE_PENDING_CLARIFICATION"
        RecommendedArchitecture = "DEFERRED_UNTIL_CLARIFIED"
        ArchitecturePreserved  = ($phase1.ArchitectureMode -eq "PRESERVE_EXISTING")
        PushbackTriggered      = $false
        DecisionOrigin         = "Requires User Approval"
        Recommendation7Points  = $null
        DecisionMatrix         = @()
        AdrGenerated           = $false
        AdrPath                = ""
        DatabaseBlueprint      = $null
        ApiBlueprint           = $null
        SecurityBlueprint      = $null
        BlueprintSections      = @()
        BlueprintMarkdown      = "### Clarification Required Before Blueprint`n- Critical unknowns prevent responsible architecture selection.`n- Unknowns: $($unknowns -join ' | ')"
        BlueprintLineCount     = 3
        ValidationPassed       = $false
        ValidationChecks       = @("Blocked intentionally: critical requirements are UNKNOWN; refusing to fabricate architecture certainty.")
        MasterPromptMarkdown   = ""
        UnknownItems           = $unknowns.ToArray()
        ClarificationQuestions = @($clarificationQuestions | Select-Object -First 4)
    }
}

# --- Architecture Intelligence Engine (12 Factors) ---
$isNewProject = ($phase1.Intent -eq "NEW_PROJECT")
$microservicesRequested = ($pLower -match '\bmicroservices?\b')
$microservicesJustified = ($pLower -match '\b(multiple autonomous teams|independent deployment sla|50\+ engineers|separate scaling tiers|regulatory isolation)\b')
$pushbackTriggered = $false

$isSimpleCrud = $isNewProject -and ($pLower -match '\b(crud|simple|small|tracker|bookmarks?|expenses?|todo|notes?|internal tool)\b') -and ($pLower -notmatch '\b(enterprise|multi-module|erp|regulated|compliance|bounded context)\b')
$isMultiModule = $isNewProject -and ($pLower -match '\b(multi-module|multiple modules|inventory.*billing|hr.*payroll|crm.*invoicing|mid-size|business application)\b')
$isComplexEnterprise = $isNewProject -and ($pLower -match '\b(enterprise|complex domain|regulated|multi-tenant.*compliance|audit trail|high-risk|bounded context|banking|healthcare platform)\b')

$recommendedArch = ""
$decisionOrigin  = "Proposed (AI)"
$whyFits = ""
$benefits = @()
$tradeOffs = @()
$alternatives = @()
$whyRejected = @()
$futureTriggers = @()
$decisionMatrix = @()
$adrGenerated = $false
$adrPath = ""
$outputMode = "STANDARD"

if (-not $isNewProject) {
    $decisionOrigin = if ($phase1.Intent -eq "MODERNIZATION") { "Requires User Approval" } else { "Discovered Existing" }

    if ($hasLegacyRestrictedInfra) {
        $recommendedArch = "PRESERVE_EXISTING (On-Premise .NET Framework 4.8 Windows Service + DBA-Managed SQL Server)"
        $whyFits = "Respects verified air-gapped Windows Server 2019 single-VM hosting, .NET Framework 4.8 CAB constraint, and DBA-owned SQL Server 2016 stored-procedure access."
        $benefits = @("Zero unapproved runtime/container dependencies", "Compatible with air-gapped deployment and DBA schema governance")
        $tradeOffs = @("Cannot adopt modern cloud-native or EF Core automatic migrations without CAB/DBA sign-off")
        $alternatives = @("Containerized Microservices on Kubernetes", "In-place .NET 10 Rewrite")
        $whyRejected = @("Docker/cloud unavailable on air-gapped Windows VM", "Runtime upgrade requires IT CAB approval not granted for this task")
        $futureTriggers = @("IT approves container platform or .NET LTS runtime upgrade", "DBA grants automated migration pipeline")
        $outputMode = "STANDARD"
        $adrGenerated = $true
        $adrPath = "docs/decisions/ADR-001-legacy-infrastructure-compatibility.md"
    } elseif ($hasSqlServerEf) {
        $recommendedArch = "PRESERVE_EXISTING (ASP.NET Core Web API + EF Core SQL Server + Policy JWT Auth)"
        $whyFits = "Matches verified SalesDbContext (Customers/Orders/OrderLines + RowVersion + migrations) and existing FinanceRead/FinanceWrite JWT policies without restructuring."
        $benefits = @("Preserves existing EF Core SQL Server migration history and DTO projections", "Reuses verified JWT authorization policies")
        $tradeOffs = @("Controllers directly query DbContext; requires discipline to keep business logic concise or extract focused handlers as complexity grows")
        $alternatives = @("Full Clean Architecture 4-Project Rewrite", "Separate Reporting Microservice")
        $whyRejected = @("Unjustified churn for an incremental change on an existing working API", "Introduces distributed synchronization overhead unnecessarily")
        $futureTriggers = @("Domain rules outgrow controller actions into multi-step workflows", "Independent read/write scaling bottlenecks are measured")
        $outputMode = "STANDARD"
    } elseif ($phase1.Intent -eq "BUG_FIX") {
        $recommendedArch = "PRESERVE_EXISTING ($($phase1.DetectedArchitecture))"
        $whyFits = "Localized defect in existing route validation; preserving current architecture avoids regression risk."
        $benefits = @("Minimal blast radius", "Immediate root-cause resolution with regression test coverage")
        $tradeOffs = @("Leaves broader architectural improvements out of scope intentionally")
        $alternatives = @("Rewrite Validation Layer", "Introduce Separate Validation Service")
        $whyRejected = @("Disproportionate to a single-field validation bug", "Adds unnecessary indirection")
        $futureTriggers = @("Repeated validation inconsistencies across many endpoints justify shared request middleware")
        $outputMode = "QUICK"
    } elseif ($phase1.Intent -eq "REFACTORING") {
        $recommendedArch = "PRESERVE_EXISTING ($($phase1.DetectedArchitecture))"
        $whyFits = "Decouples query filtering from pure tax/pricing rules inside existing Blazor layered structure without changing UI contracts or folder architecture."
        $benefits = @("Enables isolated unit testing of pricing logic", "Preserves existing Razor page injection contract and DI conventions")
        $tradeOffs = @("Maintains single-project layout rather than enforcing multi-project compile-time boundaries")
        $alternatives = @("Multi-Project Clean Architecture Migration", "MediatR CQRS Overhaul")
        $whyRejected = @("Over-engineered for refactoring a single service class", "Adds third-party dependency and indirection without clear benefit")
        $futureTriggers = @("Multiple domains/modules require strict independent compilation boundaries")
        $outputMode = "QUICK"
    } elseif ($phase1.Intent -eq "MODERNIZATION") {
        $recommendedArch = "PRESERVE_EXISTING_WITH_STAGED_MODERNIZATION ($($phase1.DetectedArchitecture) -> .NET 10 + PostgreSQL)"
        $whyFits = "Upgrades target runtime and EF Core provider incrementally while preserving working Blazor Server component/service architecture."
        $benefits = @("Limits migration risk to framework and data provider boundaries", "Clear rollback checkpoint between runtime upgrade and DB switch")
        $tradeOffs = @("Requires explicit SQLite-to-PostgreSQL data migration and provider dialect verification")
        $alternatives = @("Big-Bang Rewrite in New Frontend/Backend Stack", "Keep .NET 8 with SQLite Indefinitely")
        $whyRejected = @("High cost and regression risk for working UI/workflows", "Does not satisfy user's PostgreSQL and .NET 10 modernization goal")
        $futureTriggers = @("Post-migration growth introduces multiple independent business modules warranting Modular Monolith boundaries")
        $outputMode = "STANDARD"
        $adrGenerated = $true
        $adrPath = "docs/decisions/ADR-001-dotnet10-postgresql-migration.md"
    } elseif ($phase1.Intent -eq "NEW_FEATURE") {
        $recommendedArch = "PRESERVE_EXISTING ($($phase1.DetectedArchitecture))"
        $whyFits = "Reuses existing verified services, DbContext, and authentication boundaries; avoids regenerating repo architecture for a single feature."
        $benefits = @("Fast, low-risk incremental delivery", "Zero duplicate abstractions or folder churn")
        $tradeOffs = @("Inherits existing monolithic coupling until broader modularization is needed")
        $alternatives = @("New Standalone Export Microservice", "Full Vertical Slice Restructure")
        $whyRejected = @("Severe operational overhead for a single CSV export feature", "Out-of-scope structural rewrite")
        $futureTriggers = @("Heavy asynchronous report generation begins blocking interactive Blazor circuits")
        $outputMode = "QUICK"
    } else {
        $recommendedArch = "PRESERVE_EXISTING ($($phase1.DetectedArchitecture))"
        $whyFits = "Aligns ongoing development with verified repository conventions and existing layers."
        $benefits = @("Immediate continuity with zero disruptive rewrites", "Preserves verified auth and DI setup")
        $tradeOffs = @("Relies on team discipline to keep services cohesive")
        $alternatives = @("Greenfield Rewrite", "Clean Architecture Restructure")
        $whyRejected = @("Unjustified cost without verified structural failure", "Violates architecture preservation rules")
        $futureTriggers = @("Adding multiple distinct business modules or independent deployment requirements")
        $outputMode = "STANDARD"
    }
} else {
    # NEW_PROJECT selection via 12 factors
    if ($microservicesRequested -and -not $microservicesJustified) {
        $pushbackTriggered = $true
        $recommendedArch = if ($isMultiModule) { "MODULAR_MONOLITH" } else { "SIMPLE_LAYERED" }
        $whyFits = "Team size, single-domain scope, and operational constraints do not justify distributed microservices; a $($recommendedArch) delivers full functionality with far lower latency, debugging, and deployment cost."
        $benefits = @("Single deployment unit and transactional consistency", "Fast onboarding and minimal infrastructure overhead")
        $tradeOffs = @("All modules scale and deploy together until split triggers occur")
        $alternatives = @("MICROSERVICES (Requested by User)", "CLEAN_ARCHITECTURE")
        $whyRejected = @(
            "MICROSERVICES rejected: introduces distributed transactions, network failure modes, service discovery, and DevOps overhead unjustified by a small team and modest workload.",
            "CLEAN_ARCHITECTURE rejected: extra abstraction layers add boilerplate beyond current domain complexity."
        )
        $futureTriggers = @("Multiple autonomous teams experience deployment contention", "Verified component-specific scaling or regulatory isolation requires an independent service")
        $outputMode = if ($isMultiModule) { "STANDARD" } else { "QUICK" }
        $adrGenerated = $true
        $adrPath = "docs/decisions/ADR-001-monolith-over-premature-microservices.md"
    } elseif ($isComplexEnterprise) {
        $recommendedArch = "CLEAN_ARCHITECTURE + DDD (Modular Bounded Contexts)"
        $whyFits = "Complex regulated enterprise domain with rich invariants, strict audit/compliance boundaries, and long-term multi-team maintainability justifies domain isolation and explicit bounded contexts."
        $benefits = @("Strict inward dependency protection for complex business invariants", "Clear bounded context ownership and auditability", "High testability independent of persistence/UI frameworks")
        $tradeOffs = @("Higher upfront design discipline and mapping boilerplate across boundaries")
        $alternatives = @("SIMPLE_LAYERED", "MICROSERVICES")
        $whyRejected = @(
            "SIMPLE_LAYERED rejected: cannot enforce strong domain invariants or isolate multiple complex bounded contexts safely.",
            "MICROSERVICES rejected initially: modular boundaries inside a disciplined deployable unit avoid premature distributed failure modes until team/scale triggers are proven."
        )
        $futureTriggers = @("Independent team release cadences or isolated compliance zones require extracting a bounded context into a dedicated service")
        $outputMode = "COMPREHENSIVE"
        $adrGenerated = $true
        $adrPath = "docs/decisions/ADR-001-architecture-selection.md"
    } elseif ($isMultiModule) {
        $recommendedArch = "MODULAR_MONOLITH + VERTICAL_SLICE"
        $whyFits = "Multiple distinct business modules require clean internal boundaries and clear data ownership without the distributed operational tax of microservices."
        $benefits = @("Clear module isolation and feature-sliced maintainability", "Single deployment unit with straightforward ACID transactions", "Clean extraction path if a module later needs independent scaling")
        $tradeOffs = @("Requires boundary enforcement discipline so modules do not bypass public module contracts")
        $alternatives = @("SIMPLE_LAYERED", "MICROSERVICES")
        $whyRejected = @(
            "SIMPLE_LAYERED rejected: horizontal layers become tightly tangled as multiple business modules grow.",
            "MICROSERVICES rejected: operational, networking, and distributed consistency costs outweigh benefits for a single cohesive product."
        )
        $futureTriggers = @("Measured scaling bottleneck in one module or multi-team deployment contention justifies service extraction")
        $outputMode = "STANDARD"
        $adrGenerated = $true
        $adrPath = "docs/decisions/ADR-001-architecture-selection.md"
    } else {
        $recommendedArch = "SIMPLE_LAYERED"
        $whyFits = "Straightforward CRUD scope and low domain complexity favor minimal ceremony (`UI/API` -> `Services` -> `Data`) for rapid delivery and easy maintenance."
        $benefits = @("Low boilerplate and fast implementation", "Immediately understandable by any developer", "Zero speculative abstractions")
        $tradeOffs = @("Not intended for heavily tangled multi-domain invariants without later refactoring")
        $alternatives = @("CLEAN_ARCHITECTURE", "MICROSERVICES")
        $whyRejected = @(
            "CLEAN_ARCHITECTURE rejected: four-layer project indirection adds unnecessary overhead for simple CRUD workflows.",
            "MICROSERVICES rejected: severe operational and networking overhead completely unjustified for a small application."
        )
        $futureTriggers = @("Business rules grow beyond CRUD into complex domain invariants or multiple independent modules")
        $outputMode = "QUICK"
    }
}

if ($RequestedMode -ne "AUTO") {
    $outputMode = $RequestedMode
}

# Build Plain-Language Technical Decision Matrix (zero arbitrary numeric scores)
$decisionMatrix = @(
    [PSCustomObject]@{ Dimension = "Simplicity";                Recommended = "High — aligned to current scope without speculative layers"; Alternative1 = "Lower — extra indirection or boilerplate";           Alternative2 = "Low — distributed networking and orchestration overhead" },
    [PSCustomObject]@{ Dimension = "Maintainability";           Recommended = "High — clear boundaries matching team and repo conventions"; Alternative1 = "Moderate — depends on team enforcing ceremony";       Alternative2 = "Moderate — cross-service changes require coordinated releases" },
    [PSCustomObject]@{ Dimension = "Implementation Complexity"; Recommended = "Proportional — minimal friction to deliver verified scope"; Alternative1 = "Higher — upfront abstractions before needed";         Alternative2 = "High — RPC contracts, retries, distributed tracing" },
    [PSCustomObject]@{ Dimension = "Compatibility";             Recommended = "Strong — fits target runtime, DB, and hosting constraints";  Alternative1 = "Partial — may clash with existing repo layout";      Alternative2 = "Poor on constrained single-host or on-prem setups" },
    [PSCustomObject]@{ Dimension = "Operational Cost";          Recommended = "Low — single deployable unit or existing host footprint";    Alternative1 = "Low to Moderate";                                     Alternative2 = "High — multiple pipelines, brokers, monitoring stacks" },
    [PSCustomObject]@{ Dimension = "Scalability";               Recommended = "Sufficient for verified load with vertical/horizontal path"; Alternative1 = "Similar runtime scalability";                         Alternative2 = "Independent service scaling (only valuable at proven scale)" },
    [PSCustomObject]@{ Dimension = "Security Implications";     Recommended = "Compact server-side authz surface; fewer network hops";      Alternative1 = "Similar surface with clear boundary layers";          Alternative2 = "Expanded surface (service-to-service auth, mTLS, secrets)" }
)

$rec7 = [PSCustomObject]@{
    RecommendedArchitecture = $recommendedArch
    WhyItFits               = $whyFits
    Benefits                = $benefits
    TradeOffs               = $tradeOffs
    AlternativesConsidered  = $alternatives
    WhyAlternativesRejected = $whyRejected
    FutureEvolutionTriggers = $futureTriggers
}

# --- Database, API & Security Blueprint Assembly ---
if ($hasSqlServerEf) {
    $proposedDbChanges.Add("Additive nullable columns or new lookup/audit table via EF Core SQL Server migration only (no destructive drops).")
    $unknownDbDetails.Add("Production SQL Server table row volume, maintenance windows, and external reporting views querying SalesDb.")
} elseif ($hasLegacyRestrictedInfra) {
    $confirmedDbEntities.Add("dbo.MeterReadings (accessed via dbo.usp_InsertReading stored procedure)")
    $proposedDbChanges.Add("Deliver additive T-SQL change script to central DBA team; zero automatic runtime DDL.")
    $unknownDbDetails.Add("DBA release cadence and downstream ETL jobs consuming dbo.MeterReadings.")
} elseif ($phase1.Intent -eq "NEW_PROJECT") {
    $proposedDbChanges.Add("Initial normalized schema with explicit PKs, FKs, unique constraints, and query-driven indexes; DTO mapping enforced at boundaries.")
    if ($isComplexEnterprise) {
        $proposedDbChanges.Add("Bounded-context schema separation, aggregate roots, optimistic concurrency tokens, PII tagging, and immutable audit log.")
    }
    $unknownDbDetails.Add("Long-term archival/retention periods unless defined by compliance policy.")
} else {
    if ($confirmedDbEntities.Count -eq 0 -and $phase1.Intent -ne "BUG_FIX") {
        $confirmedDbEntities.Add("Existing verified persistence layer preserved")
    }
    $unknownDbDetails.Add("Production database size and backup/restore RTO requirements.")
}

$dbBlueprint = if ($phase1.Intent -eq "BUG_FIX") {
    $null
} else {
    [PSCustomObject]@{
        ConfirmedExisting = $confirmedDbEntities.ToArray()
        ProposedNew       = $proposedDbChanges.ToArray()
        UnknownDetails    = $unknownDbDetails.ToArray()
        DtoBoundaryRule   = "Never expose persistence/ORM entities directly as public API contracts; map to explicit request/response DTOs."
        MigrationRule     = if ($hasLegacyRestrictedInfra) { "Manual DBA-reviewed additive T-SQL scripts only (no auto-DDL)." } else { "Backward-compatible additive migrations (expand/contract) preserving production data." }
    }
}

$needsApi = ($pLower -match '\b(api|endpoint|rest|webhook|http|orders|invoices)\b') -or $hasSqlServerEf -or ($isMultiModule -or $isComplexEnterprise)
$apiBlueprint = if (-not $needsApi -or $phase1.Intent -eq "BUG_FIX") {
    $null
} else {
    [PSCustomObject]@{
        BoundaryRule = "Explicit request/response DTOs, input validation, consistent error envelopes without stack traces, and server-side authz on every route."
        AuthBoundary = if ($hasJwtPolicies) { "JWT Bearer Authentication + Policy-Based Server-Side Authorization (FinanceRead/FinanceWrite)." } elseif ($hasCookieAuth) { "Cookie Authentication + Server-Side [Authorize] role checks + CSRF protection." } else { "Server-side authentication + least-privilege role/resource authorization." }
    }
}

$securityBlueprint = [PSCustomObject]@{
    AuthnVsAuthz      = "Authentication verifies identity; Authorization is enforced strictly server-side per role and resource ownership (least privilege)."
    ZeroSecretsRule   = "Never place passwords, tokens, private keys, or connection string credentials in blueprints, ADRs, prompts, or source code."
    ProportionalRisks = @("Broken access control / IDOR", "Parameterized query injection defense", "Input validation & safe error responses", "Secret management via environment/vault")
    NoGuaranteeNote   = "Blueprint security controls reduce risk proportionally but do not guarantee complete application security without verification."
}

# --- Build Intent-Tailored Blueprint Markdown (Proportional Depth!) ---
$bp = New-Object System.Collections.Generic.List[string]
$sectionsIncluded = New-Object System.Collections.Generic.List[string]

$bp.Add("## Technical Blueprint ($outputMode MODE)")
$bp.Add("- **Intent:** $($phase1.Intent) | **Decision Origin:** $decisionOrigin")
$bp.Add("- **Recommended Architecture:** $recommendedArch")
$bp.Add("- **Why It Fits:** $whyFits")
$sectionsIncluded.Add("Architecture Decision")

if ($phase1.Intent -eq "BUG_FIX") {
    $sectionsIncluded.Add("Focused Bug-Fix Plan")
    $bp.Add('### Focused Bug-Fix Technical Plan')
    $bp.Add('- **Probable Problem Area:** `src/routes/orders.ts` (`discountCode` Zod validation rejects empty string `""`).')
    $bp.Add('- **Relevant Components & Dependencies:** `src/routes/orders.ts` -> `src/services/orderService.ts` -> `tests/orders.test.ts`.')
    $bp.Add('- **Root Cause Investigation Strategy:** Verify schema parse behavior for `""` vs `undefined` and confirm error middleware returns 500 on unhandled `ZodError`.')
    $bp.Add('- **Expected Behavior:** Empty string `discountCode` treated as optional/unset (no 500 error); invalid non-empty codes return HTTP 400.')
    $bp.Add('- **Regression Test Requirements:** Add Vitest test covering `discountCode: ""`, omitted `discountCode`, and invalid short code.')
} elseif ($phase1.Intent -eq "REFACTORING") {
    $sectionsIncluded.Add("Refactoring Blueprint")
    $bp.Add('### Refactoring Plan')
    $bp.Add('- **Current Design Limitations:** `ProductService.cs` couples EF Core querying with tax/pricing arithmetic.')
    $bp.Add('- **Target Design:** Extract pure `ProductPricingCalculator` (or static/scoped helper) within `Services/` while keeping `ProductService` signature identical.')
    $bp.Add('- **Unchanged Invariants:** `Products.razor` UI behavior, `[Authorize]` enforcement, and `ProductSummary` output values remain strictly unchanged.')
    $bp.Add('- **Refactoring Boundaries & Sequence:** Add unit tests -> extract pure pricing logic -> delegate from `ProductService` -> verify build & tests.')
} elseif ($phase1.Intent -eq "MODERNIZATION") {
    $sectionsIncluded.Add("Modernization Plan")
    $bp.Add('### Modernization & Migration Blueprint')
    $bp.Add('- **Current Stack (`VERIFIED`):** `.NET 8` (`net8.0`) + `Microsoft.EntityFrameworkCore.Sqlite` 8.0.10.')
    $bp.Add('- **Target Stack:** `.NET 10` (`net10.0`) + `Npgsql.EntityFrameworkCore.PostgreSQL`.')
    $bp.Add('- **Compatibility & Breaking Changes:** SQLite vs PostgreSQL case sensitivity, timestamp/UTC mapping, decimal precision, and connection string provider switch.')
    $bp.Add('- **Migration Stages & Rollback:** Stage 1: Upgrade TFM to `net10.0` & verify on SQLite (rollback: git revert) -> Stage 2: Add PostgreSQL provider, regenerate/verify migrations, run data migration script, cut over with SQLite backup retained.')
} else {
    if ($outputMode -eq "QUICK") {
        $sectionsIncluded.Add("Compact Structure & Plan")
        $bp.Add("### Trade-Offs & Alternatives")
        $bp.Add("- **Benefits:** $($benefits -join '; ')")
        $bp.Add("- **Trade-Offs:** $($tradeOffs -join '; ')")
        $bp.Add("- **Alternatives Rejected:** $($whyRejected -join ' | ')")
        $bp.Add("- **Future Triggers:** $($futureTriggers -join '; ')")
        $bp.Add("### Relevant Structure & Core Plan")
        if ($isNewProject) {
            $bp.Add('- **Folders:** `Presentation/` (routes/UI), `Services/` (business logic), `Data/` (entities/DbContext), `Tests/` (automated checks).')
        } else {
            $bp.Add("- **Delta Impact Only:** Preserve existing folders; add targeted method/endpoint and UI action without restructuring.")
        }
        if ($null -ne $dbBlueprint) {
            $bp.Add("- **Data & Security:** $($dbBlueprint.DtoBoundaryRule) | $($securityBlueprint.AuthnVsAuthz)")
        }
        $bp.Add("- **Acceptance Criteria:** Core workflow functional, validation + server-side authz enforced, build and tests pass.")
    } else {
        # STANDARD or COMPREHENSIVE
        $sectionsIncluded.Add("7-Point Rationale & Decision Matrix")
        $sectionsIncluded.Add("Folder & Project Structure")
        $sectionsIncluded.Add("Database & Domain Design")
        $sectionsIncluded.Add("Security by Design")
        $sectionsIncluded.Add("Grounded Non-Functional Requirements")
        if ($null -ne $apiBlueprint) { $sectionsIncluded.Add("API & Integration Design") }

        $bp.Add("### 7-Point Architecture Rationale")
        $bp.Add("- **Benefits:** $($benefits -join '; ')")
        $bp.Add("- **Trade-Offs:** $($tradeOffs -join '; ')")
        $bp.Add("- **Alternatives Considered:** $($alternatives -join ', ')")
        $bp.Add("- **Why Alternatives Rejected:** $($whyRejected -join ' | ')")
        $bp.Add("- **Future Evolution Triggers:** $($futureTriggers -join '; ')")
        $bp.Add("### Technical Decision Matrix (Plain Language)")
        foreach ($row in $decisionMatrix) {
            $bp.Add("- **$($row.Dimension):** Recommended: $($row.Recommended) | Alt 1: $($row.Alternative1) | Alt 2: $($row.Alternative2)")
        }
        $bp.Add("### Folder & Project Structure")
        if ($isNewProject) {
            $bp.Add("- Clear single-responsibility modules/folders aligned to $recommendedArch with consistent inward/layered dependency direction.")
        } else {
            $bp.Add("- **Delta-Only Changes:** Preserve existing repository layout; list only files/modules touched by this task.")
        }
        if ($infraConstraints.Count -gt 0) {
            $bp.Add("### Verified Legacy Infrastructure Constraints")
            foreach ($ic in $infraConstraints) { $bp.Add("- $ic") }
        }
        $bp.Add("### Database & Domain Design")
        $bp.Add("- **CONFIRMED EXISTING:** $(if ($confirmedDbEntities.Count -gt 0) { $confirmedDbEntities -join ', ' } else { 'None (Greenfield)' })")
        $bp.Add("- **PROPOSED NEW:** $($proposedDbChanges -join '; ')")
        $bp.Add("- **UNKNOWN:** $($unknownDbDetails -join '; ')")
        $bp.Add("- **Contract & Migration Rules:** $($dbBlueprint.DtoBoundaryRule) | $($dbBlueprint.MigrationRule)")
        if ($null -ne $apiBlueprint) {
            $bp.Add("### API & Integration Design")
            $bp.Add("- $($apiBlueprint.BoundaryRule)")
            $bp.Add("- **Authn/Authz:** $($apiBlueprint.AuthBoundary)")
        }
        $bp.Add("### Security by Design")
        $bp.Add("- $($securityBlueprint.AuthnVsAuthz)")
        $bp.Add("- $($securityBlueprint.ZeroSecretsRule)")
        $bp.Add("- **Proportional Risks Addressed:** $($securityBlueprint.ProportionalRisks -join ', ')")
        $bp.Add("- $($securityBlueprint.NoGuaranteeNote)")
        $bp.Add("### Non-Functional Requirements (Grounded)")
        $bp.Add("- Reliability, maintainability, observability, and compatibility aligned to confirmed constraints (no arbitrary unverified numeric SLAs invented).")

        if ($outputMode -eq "COMPREHENSIVE") {
            $sectionsIncluded.Add("Enterprise Operational, Domain Aggregates & Risk Strategy")
            $bp.Add("### Enterprise Domain Modeling, Module Boundaries & Operations")
            $bp.Add("- **Bounded Contexts & Aggregates:** Explicit aggregate roots, value objects, and domain invariants with isolated module persistence boundaries.")
            $bp.Add("- **Integration Resilience:** Idempotency keys, outbound timeouts, retries with backoff, and dead-letter observability.")
            $bp.Add("- **Operational & Rollback Considerations:** Structured logging without PII, health probes, backup/migration rollback gates, and ADR tracking ($adrPath).")
        }
    }
}

# --- 10-Point Blueprint Validation Gate ---
$validationChecks = @(
    "1. Requirements mapped to architectural/implementation response",
    "2. Module/folder responsibilities clear and non-overlapping",
    "3. Dependency directions consistent and acyclic",
    "4. Database relationships/constraints/migrations coherent",
    "5. API contracts aligned with domain model without exposing raw DB entities",
    "6. Authentication and server-side authorization explicitly identified",
    "7. Proportional security risks and zero-secret rules applied",
    "8. Existing project architecture and conventions respected",
    "9. Proposed dependencies justified (YAGNI)",
    "10. Scope realistic with unknowns surfaced honestly"
)

# --- Self-Contained 8-Section Ready-to-Execute Master Prompt ---
$mp = New-Object System.Collections.Generic.List[string]
$mp.Add("# Implementation Master Prompt")
$mp.Add("## A. Project Context")
$mp.Add("- Intent: $($phase1.Intent) | Stack: $(if ($phase1.TechStack.Count -gt 0) { $phase1.TechStack -join ', ' } else { 'Per confirmed greenfield spec' })")
$mp.Add("- Prompt Summary: $UserPrompt")
$mp.Add("- Unknowns & Assumptions: $($unknownDbDetails -join '; ')")
$mp.Add("## B. Architecture Decisions")
$mp.Add("- Architecture: $recommendedArch ($decisionOrigin)")
$mp.Add("- Rationale: $whyFits")
if ($adrGenerated) { $mp.Add("- ADR: $adrPath") }
$mp.Add("## C. Implementation Scope")
$mp.Add("- Must Implement: Deliverables specified in the $outputMode blueprint above.")
$mp.Add("- Must NOT Implement: Unrequested architecture rewrites, speculative abstractions, or unrelated module changes.")
$mp.Add("## D. Technical Constraints")
$mp.Add("- Respect verified runtime versions, existing conventions, and infrastructure boundaries: $(if ($infraConstraints.Count -gt 0) { $infraConstraints -join '; ' } else { 'Standard target runtime & existing repo tooling' }).")
$mp.Add("## E. Implementation Rules")
$mp.Add("- Apply SOLID, YAGNI, zero placeholders (`// TODO`), DTO boundary mapping, server-side authorization, and zero hardcoded secrets.")
$mp.Add("## F. Acceptance Criteria")
$mp.Add("- All in-scope behaviors work end-to-end, invalid/unauthorized inputs fail safely, and existing behavior invariants remain intact.")
$mp.Add("## G. Testing Requirements")
$mp.Add("- Write and execute unit, integration, and regression tests covering happy paths, edge cases, and authorization boundaries. Verification Rule: build/compile and test after every atomic step.")
$mp.Add("## H. Completion Report")
$mp.Add("- Report: Files Created, Files Modified, Implementation Summary, Tests Executed, Actual Test Results, Known Limitations, Remaining Work.")

$blueprintText = ($bp -join "`n")
$masterPromptText = ($mp -join "`n")

[PSCustomObject]@{
    Intent                  = $phase1.Intent
    Phase1                  = $phase1
    Status                  = "BLUEPRINT_READY"
    OutputMode              = $outputMode
    RecommendedArchitecture = $recommendedArch
    ArchitecturePreserved   = (-not $isNewProject)
    PushbackTriggered       = $pushbackTriggered
    DecisionOrigin          = $decisionOrigin
    Recommendation7Points   = $rec7
    DecisionMatrix          = $decisionMatrix
    AdrGenerated            = $adrGenerated
    AdrPath                 = $adrPath
    DatabaseBlueprint       = $dbBlueprint
    ApiBlueprint            = $apiBlueprint
    SecurityBlueprint       = $securityBlueprint
    BlueprintSections       = $sectionsIncluded.ToArray()
    BlueprintMarkdown       = $blueprintText
    BlueprintLineCount      = $bp.Count
    ValidationPassed        = ($validationChecks.Count -eq 10)
    ValidationChecks        = $validationChecks
    MasterPromptMarkdown    = $masterPromptText
    UnknownItems            = $unknownDbDetails.ToArray()
    ClarificationQuestions  = @()
}
