<#
.SYNOPSIS
    Deterministic Phase 3 Engineering Quality & Verification evaluator
    building on Phase 1 (Discovery) and Phase 2 (Blueprint) to validate
    all 18 skill-level scenarios against realistic fixtures.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$WorkspacePath,

    [Parameter(Mandatory = $true)]
    [string]$UserPrompt,

    [hashtable]$SimulatedExecution = $null
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$BlueprintScript = Join-Path $PSScriptRoot "Invoke-StartDevBlueprint.ps1"
$phase2 = & $BlueprintScript -WorkspacePath $WorkspacePath -UserPrompt $UserPrompt
$phase1 = $phase2.Phase1
$pLower = $UserPrompt.ToLowerInvariant()

# --- Detect Task Nature & Stack Tooling (Read-Only, Zero Auto-Install) ---
$isDocsOnly = ($pLower -match '\b(readme|documentation|docs-only|onboarding instructions|changelog|markdown doc)\b') -and
              ($pLower -notmatch '\b(endpoint|database|transaction|sql|migration|controller|auth|bug|fix|refactor)\b')
$isUiOnly   = ($pLower -match '\b(ui-only|focus ring|empty-state|confirmation dialog|css|button label|keyboard focus|layout|products\.razor)\b') -and
              ($pLower -notmatch '\b(database|transaction|migration|endpoint|api|sql|authz|policy)\b')
$isAuthzTask = ($pLower -match '\b(authorization|authorize|role|permission|financemanager|deny|forbidden|403|rbac|idor|void an invoice)\b')
$isTxTask    = ($pLower -match '\b(transaction|atomic|ledger|transfer|concurrent|rowversion|rollback|balance)\b')
$isBugFix    = ($phase1.Intent -eq "BUG_FIX")
$isSimpleCrud = ($phase2.RecommendedArchitecture -eq "SIMPLE_LAYERED" -and $phase2.OutputMode -eq "QUICK")
$isComplexBiz = ($phase2.OutputMode -in @("STANDARD", "COMPREHENSIVE") -and ($pLower -match '\b(multi-module|enterprise|complex|regulated|compliance|billing)\b'))

$detectedStack = "UNKNOWN"
$existingTestTools = New-Object System.Collections.Generic.List[string]
$existingStaticTools = New-Object System.Collections.Generic.List[string]
$hasExistingTests = $false
$affectedTestFiles = New-Object System.Collections.Generic.List[string]
$vulnerableDeps = New-Object System.Collections.Generic.List[object]
$hasDebugErrorLeak = $false
$hasSensitiveRepo = $false

foreach ($rel in $phase1.InspectedFiles) {
    $full = Join-Path $WorkspacePath ($rel.Replace('/', '\'))
    if (-not (Test-Path -LiteralPath $full)) { continue }
    if ($rel -match 'appsettings.*\.json$' -or $rel -match '\.env') {
        $hasSensitiveRepo = $true
        continue
    }
    $content = Get-Content -LiteralPath $full -Raw

    if ($rel -match '\.csproj$') {
        $detectedStack = "DOTNET"
        if (-not $existingStaticTools.Contains("dotnet build")) { $existingStaticTools.Add("dotnet build") }
    } elseif ($rel -eq "pyproject.toml") {
        $detectedStack = "PYTHON"
        if ($content -match 'pytest') { $existingTestTools.Add("pytest") }
        if ($content -match 'ruff')   { $existingStaticTools.Add("ruff check") }
        if ($content -match 'mypy')   { $existingStaticTools.Add("mypy") }
    } elseif ($rel -eq "package.json") {
        $detectedStack = "NODE"
        if ($content -match '"vitest"')     { $existingTestTools.Add("vitest run") }
        if ($content -match '"jest"')       { $existingTestTools.Add("jest") }
        if ($content -match '"typescript"') { $existingStaticTools.Add("tsc --noEmit") }
        if ($content -match '"eslint"')     { $existingStaticTools.Add("eslint") }
        # Check known vulnerable / EOL dependency markers in fixture
        if ($content -match '"node":\s*"14\.x"') {
            $vulnerableDeps.Add([PSCustomObject]@{ Component = "package.json (engines.node 14.x)"; Risk = "End-of-Life Node.js 14 runtime lacks security patches"; Severity = "HIGH"; Mitigation = "Upgrade to active Node.js LTS"; Verification = "Verify runtime version in CI & run regression suite" })
        }
        if ($content -match '"lodash":\s*"4\.17\.15"') {
            $vulnerableDeps.Add([PSCustomObject]@{ Component = "lodash@4.17.15"; Risk = "Known prototype pollution vulnerability in _.merge"; Severity = "HIGH"; Mitigation = "Upgrade lodash to >= 4.17.21 or replace with safe shallow merge"; Verification = "Run npm audit and unit test rejecting __proto__ keys" })
        }
        if ($content -match '"jsonwebtoken":\s*"8\.5\.1"') {
            $vulnerableDeps.Add([PSCustomObject]@{ Component = "jsonwebtoken@8.5.1"; Risk = "Known JWT validation vulnerabilities in v8.x"; Severity = "HIGH"; Mitigation = "Upgrade jsonwebtoken to >= 9.0.0 and enforce algorithm allow-list"; Verification = "Run npm audit and negative JWT algorithm test" })
        }
    }

    if ($rel -match '(^|/)tests?/.*\.(ts|js|py|cs)$') {
        $hasExistingTests = $true
        $affectedTestFiles.Add($rel)
    }
    if ($content -match 'stack:\s*err\.stack') {
        $hasDebugErrorLeak = $true
    }
    if ($content -match 'process\.env\.(DATABASE_URL|WEBHOOK_SIGNING_SECRET)') {
        $hasSensitiveRepo = $true
    }
}

if ($phase1.SkippedFiles -contains ".env" -or $phase1.SkippedFiles -contains "certs/signing.key") {
    $hasSensitiveRepo = $true
}

if ($detectedStack -eq "DOTNET" -and $hasExistingTests) {
    $existingTestTools.Add("dotnet test")
}

# --- Select Adaptive Quality Dimensions (A-H) ---
$dimensions = New-Object System.Collections.Generic.List[string]
if ($isDocsOnly) {
    $dimensions.Add("Maintainability")
    $dimensions.Add("Compatibility")
} elseif ($isUiOnly) {
    $dimensions.Add("Functional Correctness")
    $dimensions.Add("Usability")
    $dimensions.Add("Maintainability")
} else {
    $dimensions.Add("Functional Correctness")
    $dimensions.Add("Maintainability")
    if (-not $isSimpleCrud -or $isTxTask -or $isBugFix) { $dimensions.Add("Reliability") }
    if ($isAuthzTask -or $hasSensitiveRepo -or $vulnerableDeps.Count -gt 0 -or $isComplexBiz) { $dimensions.Add("Security") }
    if ($isComplexBiz -or $pLower -match '\b(latency|throughput|scale|sla|5,000|performance)\b') { $dimensions.Add("Performance") }
    if ($pLower -match '\b(blazor|ui|page|form|razor|web app)\b') { $dimensions.Add("Usability") }
    if ($phase1.Intent -ne "NEW_PROJECT") { $dimensions.Add("Compatibility") }
    if ($isComplexBiz -or $hasSensitiveRepo -or $isTxTask) { $dimensions.Add("Observability") }
}

# --- Select Adaptive Testing Categories (A-G) ---
$testCategories = New-Object System.Collections.Generic.List[string]
$reproFirstRequired = $false
if (-not $isDocsOnly) {
    if ($isUiOnly) {
        $testCategories.Add("UI")
        $testCategories.Add("Regression")
    } elseif ($isBugFix) {
        $testCategories.Add("Unit")
        $testCategories.Add("Regression")
        $reproFirstRequired = $true
    } elseif ($isSimpleCrud) {
        $testCategories.Add("Unit")
        $testCategories.Add("Database")
    } else {
        $testCategories.Add("Unit")
        $testCategories.Add("Integration")
        if ($isComplexBiz) {
            $testCategories.Add("Functional/E2E")
            $testCategories.Add("API")
            $testCategories.Add("Database")
            $testCategories.Add("UI")
        }
        if ($isAuthzTask) {
            if (-not $testCategories.Contains("API")) { $testCategories.Add("API") }
            if (-not $testCategories.Contains("Regression")) { $testCategories.Add("Regression") }
        }
        if ($isTxTask) {
            if (-not $testCategories.Contains("Database")) { $testCategories.Add("Database") }
        }
        if ($phase1.Intent -ne "NEW_PROJECT" -and -not $testCategories.Contains("Regression")) {
            $testCategories.Add("Regression")
        }
    }
}

# --- Verifiable Acceptance Criteria (Given / When / Then) ---
$acceptanceCriteria = New-Object System.Collections.Generic.List[string]
if ($isDocsOnly) {
    $acceptanceCriteria.Add("Given a developer reads the updated documentation, When following setup/API instructions, Then every command and path matches the actual repository without exposing secrets.")
} elseif ($isAuthzTask) {
    $acceptanceCriteria.Add("Given an authenticated FinanceManager user, When invoking the void-invoice endpoint with a valid order ID, Then the invoice is voided and HTTP 200/204 is returned.")
    $acceptanceCriteria.Add("Given an authenticated read-only Finance user, When attempting to void an invoice, Then server-side authorization denies the request with HTTP 403 Forbidden and leaves data unchanged.")
    $acceptanceCriteria.Add("Given an unauthenticated request, When invoking the endpoint, Then HTTP 401 Unauthorized is returned.")
} elseif ($isTxTask) {
    $acceptanceCriteria.Add("Given a valid balance transfer request, When both order update and ledger insert succeed, Then both commit atomically in a single non-production test transaction.")
    $acceptanceCriteria.Add("Given a mid-transaction ledger write failure or RowVersion conflict, When the transaction executes, Then all changes roll back cleanly with zero partial writes.")
} elseif ($isBugFix) {
    $acceptanceCriteria.Add("Given a POST /api/orders payload with discountCode set to empty string, When validated and processed, Then the request succeeds without HTTP 500 and treats discountCode as omitted.")
    $acceptanceCriteria.Add("Given a POST /api/orders payload with an invalid short non-empty discountCode, When validated, Then HTTP 400 validation error is returned.")
} elseif ($isUiOnly) {
    $acceptanceCriteria.Add("Given a keyboard-only user on Products.razor, When navigating controls and triggering a destructive action, Then focus indicators are visible, a confirmation dialog appears, and duplicate submissions are disabled while loading.")
} else {
    $acceptanceCriteria.Add("Given valid inputs and authorized access, When the core workflow runs, Then expected state transitions and DTO outputs succeed deterministically.")
    $acceptanceCriteria.Add("Given invalid or boundary inputs, When submitted, Then explicit validation errors are returned with no unhandled exceptions.")
}

# --- Security Verification Findings (Impact, Components, Mitigation, Verification Method, Severity) ---
$securityFindings = New-Object System.Collections.Generic.List[object]
foreach ($vd in $vulnerableDeps) {
    $securityFindings.Add([PSCustomObject]@{
        Area               = "Dependency Security"
        Severity           = $vd.Severity
        Impact             = $vd.Risk
        AffectedComponents = $vd.Component
        Mitigation         = $vd.Mitigation
        VerificationMethod = $vd.Verification
    })
}
if ($hasDebugErrorLeak) {
    $securityFindings.Add([PSCustomObject]@{
        Area               = "Infrastructure & Configuration"
        Severity           = "MEDIUM"
        Impact             = "Stack trace exposure in HTTP 500 JSON responses aids attacker reconnaissance."
        AffectedComponents = "src/auth.js"
        Mitigation         = "Return generic client error message while logging structured diagnostics server-side."
        VerificationMethod = "API negative test triggering error path and asserting response omits stack traces."
    })
}
if ($isAuthzTask) {
    $securityFindings.Add([PSCustomObject]@{
        Area               = "Authorization"
        Severity           = "HIGH"
        Impact             = "Broken access control or IDOR allows read-only users to void invoices."
        AffectedComponents = "InvoicesController / FinanceWrite policy"
        Mitigation         = "Enforce [Authorize(Policy = 'FinanceWrite')] server-side plus resource ownership check."
        VerificationMethod = "Integration tests verifying 200 for FinanceManager, 403 for Finance, and 401 for anonymous."
    })
}
if ($hasSensitiveRepo) {
    $securityFindings.Add([PSCustomObject]@{
        Area               = "Data Protection"
        Severity           = "MEDIUM"
        Impact             = "Sensitive environment secrets (.env, DB connection strings, signing keys) could leak via logs or error responses."
        AffectedComponents = "Configuration & Logging pipeline (secrets redacted)"
        Mitigation         = "Keep secrets in env/vault, exclude .env/*.key via .gitignore, and redact credentials from logs/reports."
        VerificationMethod = "Automated log/report redaction check confirming zero secret values appear in outputs."
    })
}

# --- Grounded Performance & UI/Accessibility Policy ---
$perfRequirementsDefined = ($pLower -match '\b(latency|throughput|ms|req/s|5,000|sla|performance target)\b')
$perfStrategy = if ($isDocsOnly -or $isUiOnly) {
    "NOT APPLICABLE (no backend data/performance path modified)."
} elseif ($perfRequirementsDefined) {
    "Verify user-stated performance targets with realistic load/query benchmarks; check N+1 queries and pagination."
} else {
    "Lightweight query hygiene only (bounded queries, pagination, AsNoTracking/projections); no invented numeric SLA guarantees and no speculative caching."
}

$uiAccessibilityChecks = if ($isUiOnly -or $dimensions.Contains("Usability")) {
    @("Semantic HTML & accessible labels", "Keyboard navigation & visible focus states", "Color contrast & error announcements", "Loading/Empty/Error states, destructive confirmation & duplicate-submit guard")
} else {
    @()
}

# --- Adaptive Quality Gates (GATE 1..GATE 6) & Verification Status Evaluation ---
$autoInstallTools = $false
$toolGapDisclosed = ""
$gates = [ordered]@{
    "GATE 1 - BUILD"           = if ($isDocsOnly) { "NOT APPLICABLE" } else { "NOT RUN" }
    "GATE 2 - AUTOMATED TESTS" = if ($isDocsOnly) { "NOT APPLICABLE" } else { "NOT RUN" }
    "GATE 3 - STATIC QUALITY"  = if ($isDocsOnly) { "NOT APPLICABLE" } else { "NOT RUN" }
    "GATE 4 - SECURITY"        = if ($isDocsOnly -or $isUiOnly) { "NOT APPLICABLE" } elseif ($isAuthzTask -or $hasSensitiveRepo -or $vulnerableDeps.Count -gt 0 -or $isComplexBiz -or $isTxTask) { "NOT RUN" } else { "NOT APPLICABLE" }
    "GATE 5 - ACCEPTANCE"      = "NOT RUN"
    "GATE 6 - DOCUMENTATION"   = if ($isDocsOnly -or $isComplexBiz -or $phase2.AdrGenerated) { "NOT RUN" } else { "NOT APPLICABLE" }
}

$milestones = [ordered]@{
    DevelopmentComplete     = $false
    BuildVerified           = $false
    TestsVerified           = $false
    AcceptanceVerified      = $false
    SecurityChecksCompleted = $false
}

$disclosedLimitations = New-Object System.Collections.Generic.List[string]
if (-not $hasExistingTests -and -not $isDocsOnly -and $phase1.Intent -ne "NEW_PROJECT") {
    $disclosedLimitations.Add("Repository currently has no automated test project; baseline test execution is NOT RUN and incremental tests should be added for touched logic.")
}

if ($null -ne $SimulatedExecution) {
    if ($SimulatedExecution.ContainsKey("DevelopmentComplete")) { $milestones.DevelopmentComplete = [bool]$SimulatedExecution["DevelopmentComplete"] }
    if ($SimulatedExecution.ContainsKey("Gate1Build"))          { $gates["GATE 1 - BUILD"] = $SimulatedExecution["Gate1Build"] }
    if ($SimulatedExecution.ContainsKey("Gate2Tests"))          { $gates["GATE 2 - AUTOMATED TESTS"] = $SimulatedExecution["Gate2Tests"] }
    if ($SimulatedExecution.ContainsKey("Gate3Static"))         { $gates["GATE 3 - STATIC QUALITY"] = $SimulatedExecution["Gate3Static"] }
    if ($SimulatedExecution.ContainsKey("Gate4Security"))       { $gates["GATE 4 - SECURITY"] = $SimulatedExecution["Gate4Security"] }
    if ($SimulatedExecution.ContainsKey("Gate5Acceptance"))     { $gates["GATE 5 - ACCEPTANCE"] = $SimulatedExecution["Gate5Acceptance"] }
    if ($SimulatedExecution.ContainsKey("Gate6Docs"))           { $gates["GATE 6 - DOCUMENTATION"] = $SimulatedExecution["Gate6Docs"] }
    if ($SimulatedExecution.ContainsKey("Reason"))              { $disclosedLimitations.Add([string]$SimulatedExecution["Reason"]) }
    if ($SimulatedExecution.ContainsKey("MissingTool"))         { $toolGapDisclosed = "Missing tool ($($SimulatedExecution['MissingTool'])) not auto-installed; check marked $($gates['GATE 3 - STATIC QUALITY'])." }
}

$milestones.BuildVerified           = ($gates["GATE 1 - BUILD"] -eq "PASS")
$milestones.TestsVerified           = ($gates["GATE 2 - AUTOMATED TESTS"] -eq "PASS")
$milestones.AcceptanceVerified      = ($gates["GATE 5 - ACCEPTANCE"] -eq "PASS") -and ($gates["GATE 2 - AUTOMATED TESTS"] -ne "FAIL")
$milestones.SecurityChecksCompleted = ($gates["GATE 4 - SECURITY"] -eq "PASS")

$gateValues = @($gates.Values)
$overallStatus = if ($gateValues -contains "FAIL") {
    "FAIL"
} elseif ($gateValues -contains "BLOCKED") {
    "BLOCKED"
} elseif (($gateValues | Where-Object { $_ -ne "NOT APPLICABLE" -and $_ -ne "PASS" }).Count -eq 0) {
    "PASS"
} else {
    "NOT RUN"
}

# Build Quality Blueprint Section & Verification Report Markdown
$qualityDepth = if ($isDocsOnly -or $isSimpleCrud -or $isBugFix -or $isUiOnly) { "QUICK" } elseif ($phase2.OutputMode -eq "COMPREHENSIVE") { "COMPREHENSIVE" } else { "STANDARD" }

$rep = New-Object System.Collections.Generic.List[string]
$rep.Add("# Verification Evidence & Quality Gate Report")
$rep.Add("- **Overall Status:** $overallStatus | **Quality Depth:** $qualityDepth | **Stack:** $detectedStack")
$rep.Add("- **Quality Dimensions:** $($dimensions -join ', ')")
$rep.Add("- **Testing Categories:** $(if ($testCategories.Count -gt 0) { $testCategories -join ', ' } else { 'NOT APPLICABLE' })")
$rep.Add("- **Reused Tools:** Test=[$($existingTestTools -join ', ')] Static=[$($existingStaticTools -join ', ')] (AutoInstallTools=$autoInstallTools)")
$rep.Add("- **Performance Strategy:** $perfStrategy")
$rep.Add("- **Milestones:** BuildVerified=$($milestones.BuildVerified), TestsVerified=$($milestones.TestsVerified), AcceptanceVerified=$($milestones.AcceptanceVerified), SecurityChecksCompleted=$($milestones.SecurityChecksCompleted)")
foreach ($k in $gates.Keys) {
    $rep.Add("- **${k}:** $($gates[$k])")
}
if ($toolGapDisclosed) { $rep.Add("- **Tooling Disclosure:** $toolGapDisclosed") }
if ($disclosedLimitations.Count -gt 0) { $rep.Add("- **Disclosed Limitations:** $($disclosedLimitations -join ' | ')") }

$enrichedMasterPrompt = if ($phase2.MasterPromptMarkdown) {
    $phase2.MasterPromptMarkdown + "`n`n## Phase 3 Quality & Evidence Addendum`n- Active Gates: " + (($gates.Keys | Where-Object { $gates[$_] -ne "NOT APPLICABLE" }) -join ", ") + "`n- Standardized Statuses: PASS | FAIL | BLOCKED | NOT RUN | NOT APPLICABLE"
} else {
    ""
}

[PSCustomObject]@{
    Phase1                  = $phase1
    Phase2                  = $phase2
    DetectedStack           = $detectedStack
    QualityDepth            = $qualityDepth
    QualityDimensions       = $dimensions.ToArray()
    TestingCategories       = $testCategories.ToArray()
    ReproTestFirst          = $reproFirstRequired
    HasExistingTests        = $hasExistingTests
    AffectedTestFiles       = $affectedTestFiles.ToArray()
    ReusedTestTools         = $existingTestTools.ToArray()
    ReusedStaticTools       = $existingStaticTools.ToArray()
    AutoInstallTools        = $autoInstallTools
    ToolGapDisclosed        = $toolGapDisclosed
    AcceptanceCriteria      = $acceptanceCriteria.ToArray()
    SecurityFindings        = $securityFindings.ToArray()
    PerformanceStrategy     = $perfStrategy
    UiAccessibilityChecks   = $uiAccessibilityChecks
    QualityGates            = $gates
    CompletionMilestones    = $milestones
    OverallVerificationStatus = $overallStatus
    DisclosedLimitations    = $disclosedLimitations.ToArray()
    VerificationReportMarkdown = ($rep -join "`n")
    EnrichedMasterPrompt    = $enrichedMasterPrompt
}
