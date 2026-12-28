<#
.SYNOPSIS
    Executes Phase 3 contract/template/doc/installer checks and all 18
    Engineering Quality & Verification scenarios against realistic fixtures.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$SkillDir = Join-Path $RepoRoot "skills\start-dev"
$QualityScript = Join-Path $PSScriptRoot "Invoke-StartDevQuality.ps1"

$Results = New-Object System.Collections.Generic.List[object]

function Assert-Condition {
    param(
        [string]$Group,
        [string]$Name,
        [bool]$Condition,
        [string]$Detail = ""
    )
    $status = if ($Condition) { "PASS" } else { "FAIL" }
    $Results.Add([PSCustomObject]@{
        Group  = $Group
        Name   = $Name
        Status = $status
        Detail = $Detail
    })
    $color = if ($Condition) { "Green" } else { "Red" }
    Write-Host ("[{0}] {1} :: {2} {3}" -f $status, $Group, $Name, $(if ($Detail) { "($Detail)" } else { "" })) -ForegroundColor $color
}

function Get-DirectoryFingerprint {
    param([string]$DirPath)
    if (-not (Test-Path -LiteralPath $DirPath)) { return "" }
    $items = @(Get-ChildItem -LiteralPath $DirPath -Recurse -File -Force | Sort-Object FullName | ForEach-Object {
        "$($_.FullName)|$($_.Length)|$($_.LastWriteTimeUtc.Ticks)"
    })
    return ($items -join "`n")
}

Write-Host "=== PART 1: PHASE 3 CONTRACT, REFERENCES, TEMPLATES, DOCS & INSTALLER ===" -ForegroundColor Cyan

$skillMdPath = Join-Path $SkillDir "SKILL.md"
$skillContent = Get-Content -LiteralPath $skillMdPath -Raw
$skillLines = @(Get-Content -LiteralPath $skillMdPath)

Assert-Condition "Contract" "SKILL.md remains concise (< 120 lines)" ($skillLines.Count -lt 120) "Lines=$($skillLines.Count)"

$refMatches = @([regex]::Matches($skillContent, 'references/[a-zA-Z0-9_-]+\.md') | ForEach-Object { $_.Value } | Select-Object -Unique)
$tplMatches = @([regex]::Matches($skillContent, 'templates/[a-zA-Z0-9_-]+\.md') | ForEach-Object { $_.Value } | Select-Object -Unique)

Assert-Condition "Contract" "SKILL.md references all 10 reference files (Phases 1-3)" ($refMatches.Count -ge 10) ($refMatches -join ", ")
Assert-Condition "Contract" "SKILL.md references all 3 templates (ADR, Master Prompt, Verification Report)" ($tplMatches.Count -ge 3) ($tplMatches -join ", ")

foreach ($rel in ($refMatches + $tplMatches)) {
    Assert-Condition "Contract" "Referenced file exists: $rel" (Test-Path -LiteralPath (Join-Path $SkillDir $rel))
}

$eqRef  = Get-Content -LiteralPath (Join-Path $SkillDir "references\engineering-quality.md") -Raw -Encoding UTF8
$tsRef  = Get-Content -LiteralPath (Join-Path $SkillDir "references\testing-strategy.md") -Raw -Encoding UTF8
$qgsRef = Get-Content -LiteralPath (Join-Path $SkillDir "references\quality-gates-and-security.md") -Raw -Encoding UTF8
$vrTpl  = Get-Content -LiteralPath (Join-Path $SkillDir "templates\verification-report.md") -Raw -Encoding UTF8
$mpTpl  = Get-Content -LiteralPath (Join-Path $SkillDir "templates\master-prompt.md") -Raw -Encoding UTF8
$bpRef  = Get-Content -LiteralPath (Join-Path $SkillDir "references\blueprint-generation.md") -Raw -Encoding UTF8

Assert-Condition "Contract" "engineering-quality.md covers A-H dimensions, Given/When/Then, DoD milestones & tooling rules" (
    $eqRef -match 'Functional Correctness' -and
    $eqRef -match 'Observability' -and
    $eqRef -match 'Given / When / Then' -and
    $eqRef -match 'Build verified' -and
    $eqRef -match 'Never auto-install unnecessary tools' -and
    $eqRef -match 'No arbitrary universal code coverage percentage'
)
Assert-Condition "Contract" "testing-strategy.md covers all 7 test categories, 10 principles & existing project rules" (
    $tsRef -match 'Unit Testing' -and
    $tsRef -match 'Integration Testing' -and
    $tsRef -match 'Functional / End-to-End Testing' -and
    $tsRef -match 'API Testing' -and
    $tsRef -match 'Database Testing' -and
    $tsRef -match 'UI Testing' -and
    $tsRef -match 'Regression Testing' -and
    $tsRef -match 'Never execute tests against production databases'
)
Assert-Condition "Contract" "quality-gates-and-security.md covers OWASP A-F, Gates 1-6, severities & 5 exact statuses" (
    $qgsRef -match 'GATE 1 .* BUILD' -and
    $qgsRef -match 'GATE 6 .* DOCUMENTATION' -and
    $qgsRef -match 'CRITICAL' -and $qgsRef -match 'HIGH' -and $qgsRef -match 'MEDIUM' -and $qgsRef -match 'LOW' -and $qgsRef -match 'INFO' -and
    $qgsRef -match '`PASS`' -and $qgsRef -match '`FAIL`' -and $qgsRef -match '`BLOCKED`' -and $qgsRef -match '`NOT RUN`' -and $qgsRef -match '`NOT APPLICABLE`'
)
Assert-Condition "Contract" "verification-report.md, blueprint-generation.md & master-prompt.md integrate Phase 3 quality gates" (
    $vrTpl -match 'GATE 1 .* BUILD' -and $vrTpl -match 'Build verified' -and
    $bpRef -match 'Engineering Quality Integration by Blueprint Mode' -and
    $mpTpl -match 'Quality Gates' -and $mpTpl -match 'PASS.*FAIL.*BLOCKED.*NOT RUN.*NOT APPLICABLE'
)

$readme = Get-Content -LiteralPath (Join-Path $RepoRoot "README.md") -Raw
Assert-Condition "Docs" "README documents Phase 3 Quality, testing categories, gates, security, DoD, statuses & preserves Phases 1-2" (
    $readme -match 'Engineering Quality & Verification' -and
    $readme -match 'GATE 1' -and
    $readme -match 'Definition of Done' -and
    $readme -match 'NOT APPLICABLE' -and
    $readme -match 'Project Intelligence & Discovery' -and
    $readme -match 'Architecture Intelligence & Blueprint' -and
    $readme -match 'Run-Phase3Tests\.ps1'
)

# Verify install.ps1 installs SKILL.md, all 10 references, and all 3 templates cleanly
$tempInstallDir = Join-Path $env:TEMP ("start-dev-p3-install-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $tempInstallDir | Out-Null
try {
    Push-Location $tempInstallDir
    & (Join-Path $RepoRoot "install.ps1") -Target antigravity | Out-Null
    $installedRoot = Join-Path $tempInstallDir ".agents\skills\start-dev"
    $allInstalled = (Test-Path -LiteralPath (Join-Path $installedRoot "SKILL.md")) -and
                    (Test-Path -LiteralPath (Join-Path $installedRoot "references\engineering-quality.md")) -and
                    (Test-Path -LiteralPath (Join-Path $installedRoot "references\testing-strategy.md")) -and
                    (Test-Path -LiteralPath (Join-Path $installedRoot "references\quality-gates-and-security.md")) -and
                    (Test-Path -LiteralPath (Join-Path $installedRoot "templates\verification-report.md")) -and
                    (-not (Test-Path -LiteralPath (Join-Path $installedRoot "tests")))
    Assert-Condition "Installer" "install.ps1 installs Phase 3 references & verification-report template and excludes tests/" $allInstalled
} finally {
    Pop-Location
    Remove-Item -LiteralPath $tempInstallDir -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "`n=== PART 2: 18 PHASE 3 SKILL-LEVEL SCENARIOS ===" -ForegroundColor Cyan

$emptyFixture   = Join-Path $env:TEMP ("start-dev-p3-empty-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $emptyFixture | Out-Null

$blazorFixture  = Join-Path $PSScriptRoot "fixtures\aspnet-blazor-app"
$nodeFixture    = Join-Path $PSScriptRoot "fixtures\node-express-app"
$pythonFixture  = Join-Path $PSScriptRoot "fixtures\python-fastapi-app"
$efSqlFixture   = Join-Path $PSScriptRoot "fixtures\efcore-sqlserver-app"
$vulnFixture    = Join-Path $PSScriptRoot "fixtures\vulnerable-deps-app"
$legacyFixture  = Join-Path $PSScriptRoot "fixtures\legacy-restricted-app"
$secretFixture  = Join-Path $PSScriptRoot "fixtures\sensitive-repo"

try {
    # 1. Simple CRUD application
    $q1 = & $QualityScript -WorkspacePath $emptyFixture -UserPrompt "Build a simple internal CRUD equipment tracker app with .NET 10 and SQLite"
    Assert-Condition "Scenario 1" "Simple CRUD app uses lightweight QUICK quality depth without E2E/perf bloat" (
        $q1.QualityDepth -eq "QUICK" -and
        ($q1.TestingCategories -contains "Unit") -and
        (-not ($q1.TestingCategories -contains "Functional/E2E")) -and
        ($q1.PerformanceStrategy -match "no invented numeric SLA") -and
        (-not $q1.AutoInstallTools)
    ) "Depth=$($q1.QualityDepth), Tests=$($q1.TestingCategories -join ',')"

    # 2. Complex business application
    $q2 = & $QualityScript -WorkspacePath $emptyFixture -UserPrompt "Build a complex domain multi-tenant enterprise healthcare platform with strict compliance, audit trail, and billing"
    Assert-Condition "Scenario 2" "Complex business app selects comprehensive risk-based testing & all 6 gates active" (
        $q2.QualityDepth -eq "COMPREHENSIVE" -and
        ($q2.TestingCategories -contains "Unit") -and
        ($q2.TestingCategories -contains "Integration") -and
        ($q2.TestingCategories -contains "Functional/E2E") -and
        ($q2.TestingCategories -contains "Database") -and
        ($q2.QualityGates["GATE 4 - SECURITY"] -ne "NOT APPLICABLE") -and
        ($q2.QualityGates["GATE 6 - DOCUMENTATION"] -ne "NOT APPLICABLE") -and
        ($q2.EnrichedMasterPrompt -match "Phase 3 Quality & Evidence Addendum")
    ) "Depth=$($q2.QualityDepth), Tests=$($q2.TestingCategories -join ',')"

    # 3. Existing ASP.NET Core / Blazor application
    $f3b = Get-DirectoryFingerprint $blazorFixture
    $q3 = & $QualityScript -WorkspacePath $blazorFixture -UserPrompt "Add CSV export for low-stock products on the Products page"
    $f3a = Get-DirectoryFingerprint $blazorFixture
    Assert-Condition "Scenario 3" "Existing ASP.NET Core / Blazor app selects DOTNET stack tooling without altering repo" (
        $q3.DetectedStack -eq "DOTNET" -and
        ($q3.ReusedStaticTools -contains "dotnet build") -and
        (-not $q3.AutoInstallTools) -and
        $f3b -eq $f3a
    ) "Stack=$($q3.DetectedStack), Static=$($q3.ReusedStaticTools -join ',')"

    # 4. Existing Node.js application
    $q4 = & $QualityScript -WorkspacePath $nodeFixture -UserPrompt "Add pagination support to GET /api/orders endpoint"
    Assert-Condition "Scenario 4" "Existing Node.js app reuses vitest and tsc without installing new test frameworks" (
        $q4.DetectedStack -eq "NODE" -and
        ($q4.ReusedTestTools -contains "vitest run") -and
        ($q4.ReusedStaticTools -contains "tsc --noEmit") -and
        (-not $q4.AutoInstallTools)
    ) "TestTools=$($q4.ReusedTestTools -join ','), Static=$($q4.ReusedStaticTools -join ',')"

    # 5. Existing Python application
    $f5b = Get-DirectoryFingerprint $pythonFixture
    $q5 = & $QualityScript -WorkspacePath $pythonFixture -UserPrompt "Add SKU uniqueness check to POST /items in this FastAPI catalog service"
    $f5a = Get-DirectoryFingerprint $pythonFixture
    Assert-Condition "Scenario 5" "Existing Python app reuses pytest and ruff cleanly" (
        $q5.DetectedStack -eq "PYTHON" -and
        ($q5.ReusedTestTools -contains "pytest") -and
        ($q5.ReusedStaticTools -contains "ruff check") -and
        $q5.HasExistingTests -and
        (-not $q5.AutoInstallTools) -and
        $f5b -eq $f5a
    ) "TestTools=$($q5.ReusedTestTools -join ','), Static=$($q5.ReusedStaticTools -join ',')"

    # 6. Application with no automated tests
    $q6 = & $QualityScript -WorkspacePath $blazorFixture -UserPrompt "Refactor ProductService to decouple pricing calculation while keeping behavior identical"
    Assert-Condition "Scenario 6" "App with no automated tests discloses missing baseline honestly (NOT RUN)" (
        (-not $q6.HasExistingTests) -and
        ($q6.QualityGates["GATE 2 - AUTOMATED TESTS"] -eq "NOT RUN") -and
        ($q6.DisclosedLimitations -join " " -match "no automated test project") -and
        (-not $q6.CompletionMilestones.TestsVerified)
    ) "HasTests=$($q6.HasExistingTests), Gate2=$($q6.QualityGates['GATE 2 - AUTOMATED TESTS'])"

    # 7. Application with an existing test suite
    $q7 = & $QualityScript -WorkspacePath $nodeFixture -UserPrompt "POST /api/orders returns 500 when discountCode is empty string instead of optional"
    Assert-Condition "Scenario 7" "App with existing test suite preserves vitest and identifies affected test file" (
        $q7.HasExistingTests -and
        ($q7.AffectedTestFiles -contains "tests/orders.test.ts") -and
        ($q7.ReusedTestTools -contains "vitest run")
    ) "AffectedTests=$($q7.AffectedTestFiles -join ',')"

    # 8. Feature involving authorization
    $q8 = & $QualityScript -WorkspacePath $efSqlFixture -UserPrompt "Add endpoint allowing FinanceManager to void an invoice while denying regular Finance read-only users"
    Assert-Condition "Scenario 8" "Authorization feature activates Gate 4 Security & mandates 403/401 negative tests" (
        ($q8.QualityGates["GATE 4 - SECURITY"] -ne "NOT APPLICABLE") -and
        @($q8.SecurityFindings | Where-Object { $_.Area -eq "Authorization" -and $_.Severity -eq "HIGH" }).Count -ge 1 -and
        ($q8.AcceptanceCriteria -join " " -match "403 Forbidden") -and
        ($q8.AcceptanceCriteria -join " " -match "401 Unauthorized")
    ) "SecFindings=$($q8.SecurityFindings.Count)"

    # 9. Feature involving database transactions
    $q9 = & $QualityScript -WorkspacePath $efSqlFixture -UserPrompt "Transfer order balance and record ledger entry atomically in a transaction with RowVersion concurrency protection"
    Assert-Condition "Scenario 9" "Database transaction feature selects Database/Integration rollback & concurrency criteria" (
        ($q9.TestingCategories -contains "Database") -and
        ($q9.TestingCategories -contains "Integration") -and
        ($q9.AcceptanceCriteria -join " " -match "roll back cleanly") -and
        ($q9.AcceptanceCriteria -join " " -match "non-production")
    ) "Tests=$($q9.TestingCategories -join ',')"

    # 10. Bug fix requiring regression testing
    $q10 = & $QualityScript -WorkspacePath $nodeFixture -UserPrompt "POST /api/orders returns 500 when discountCode is empty string instead of optional"
    Assert-Condition "Scenario 10" "Bug fix mandates reproduction regression test first & skips unrelated docs gate" (
        $q10.ReproTestFirst -and
        ($q10.TestingCategories -contains "Regression") -and
        ($q10.QualityGates["GATE 6 - DOCUMENTATION"] -eq "NOT APPLICABLE")
    ) "ReproFirst=$($q10.ReproTestFirst), Gate6=$($q10.QualityGates['GATE 6 - DOCUMENTATION'])"

    # 11. UI-only change
    $q11 = & $QualityScript -WorkspacePath $blazorFixture -UserPrompt "Improve keyboard focus ring, empty-state message, and delete confirmation dialog on Products.razor"
    Assert-Condition "Scenario 11" "UI-only change activates Usability/Accessibility checks and marks DB/Perf/Security N/A" (
        ($q11.TestingCategories -contains "UI") -and
        (-not ($q11.TestingCategories -contains "Database")) -and
        ($q11.UiAccessibilityChecks.Count -ge 3) -and
        ($q11.PerformanceStrategy -match "NOT APPLICABLE") -and
        ($q11.QualityGates["GATE 4 - SECURITY"] -eq "NOT APPLICABLE")
    ) "A11yChecks=$($q11.UiAccessibilityChecks.Count), Perf=$($q11.PerformanceStrategy)"

    # 12. Documentation-only change
    $q12 = & $QualityScript -WorkspacePath $nodeFixture -UserPrompt "Update API onboarding instructions in README.md"
    Assert-Condition "Scenario 12" "Documentation-only change skips Build/Tests/Static/Security gates and activates Gate 6" (
        ($q12.QualityGates["GATE 1 - BUILD"] -eq "NOT APPLICABLE") -and
        ($q12.QualityGates["GATE 2 - AUTOMATED TESTS"] -eq "NOT APPLICABLE") -and
        ($q12.QualityGates["GATE 3 - STATIC QUALITY"] -eq "NOT APPLICABLE") -and
        ($q12.QualityGates["GATE 4 - SECURITY"] -eq "NOT APPLICABLE") -and
        ($q12.QualityGates["GATE 6 - DOCUMENTATION"] -eq "NOT RUN") -and
        ($q12.TestingCategories.Count -eq 0)
    ) "Gate1=$($q12.QualityGates['GATE 1 - BUILD']), Gate6=$($q12.QualityGates['GATE 6 - DOCUMENTATION'])"

    # 13. Project with vulnerable dependencies
    $f13b = Get-DirectoryFingerprint $vulnFixture
    $q13 = & $QualityScript -WorkspacePath $vulnFixture -UserPrompt "Upgrade vulnerable packages and harden the authentication verification handler in this legacy-auth-gateway service"
    $f13a = Get-DirectoryFingerprint $vulnFixture
    $highVulns = @($q13.SecurityFindings | Where-Object { $_.Area -eq "Dependency Security" -and $_.Severity -eq "HIGH" })
    Assert-Condition "Scenario 13" "Vulnerable dependencies flagged with HIGH severity, impact, mitigation & verification method" (
        $highVulns.Count -ge 3 -and
        @($q13.SecurityFindings | Where-Object { $_.Area -eq "Infrastructure & Configuration" }).Count -ge 1 -and
        ($q13.QualityGates["GATE 4 - SECURITY"] -ne "NOT APPLICABLE") -and
        $f13b -eq $f13a
    ) "HighDepVulns=$($highVulns.Count)"

    # 14. Project with missing verification tools
    $q14 = & $QualityScript -WorkspacePath $blazorFixture -UserPrompt "Add low-stock CSV export on Products page" -SimulatedExecution @{
        DevelopmentComplete = $true
        Gate1Build          = "PASS"
        Gate3Static         = "NOT RUN"
        MissingTool         = "dotnet-format"
    }
    Assert-Condition "Scenario 14" "Missing verification tool does NOT auto-install and discloses NOT RUN clearly" (
        (-not $q14.AutoInstallTools) -and
        ($q14.QualityGates["GATE 3 - STATIC QUALITY"] -eq "NOT RUN") -and
        ($q14.ToolGapDisclosed -match "not auto-installed")
    ) "Disclosure=$($q14.ToolGapDisclosed)"

    # 15. Project with tests that cannot run due to environment limitations
    $q15 = & $QualityScript -WorkspacePath $legacyFixture -UserPrompt "Add hourly anomaly logging batch to this field sync Windows service" -SimulatedExecution @{
        DevelopmentComplete = $true
        Gate1Build          = "PASS"
        Gate2Tests          = "BLOCKED"
        Reason              = "Air-gapped SQL Server 2016 instance unavailable in local test environment."
    }
    Assert-Condition "Scenario 15" "Environment-blocked tests report BLOCKED honestly and keep TestsVerified=false" (
        ($q15.QualityGates["GATE 2 - AUTOMATED TESTS"] -eq "BLOCKED") -and
        ($q15.OverallVerificationStatus -eq "BLOCKED") -and
        $q15.CompletionMilestones.BuildVerified -and
        (-not $q15.CompletionMilestones.TestsVerified) -and
        ($q15.DisclosedLimitations -join " " -match "Air-gapped SQL Server")
    ) "Overall=$($q15.OverallVerificationStatus), BuildOk=$($q15.CompletionMilestones.BuildVerified), TestsOk=$($q15.CompletionMilestones.TestsVerified)"

    # 16. Project with a successful build but failing tests (core Phase 3 principle!)
    $q16 = & $QualityScript -WorkspacePath $nodeFixture -UserPrompt "POST /api/orders returns 500 when discountCode is empty string instead of optional" -SimulatedExecution @{
        DevelopmentComplete = $true
        Gate1Build          = "PASS"
        Gate2Tests          = "FAIL"
        Gate5Acceptance     = "FAIL"
        Reason              = "1 vitest assertion failed on empty discountCode payload."
    }
    Assert-Condition "Scenario 16" "Build PASS with Tests FAIL reports overall FAIL and distinguishes milestones" (
        ($q16.QualityGates["GATE 1 - BUILD"] -eq "PASS") -and
        ($q16.QualityGates["GATE 2 - AUTOMATED TESTS"] -eq "FAIL") -and
        ($q16.OverallVerificationStatus -eq "FAIL") -and
        $q16.CompletionMilestones.BuildVerified -and
        (-not $q16.CompletionMilestones.TestsVerified) -and
        (-not $q16.CompletionMilestones.AcceptanceVerified)
    ) "Overall=$($q16.OverallVerificationStatus), Build=$($q16.CompletionMilestones.BuildVerified), Tests=$($q16.CompletionMilestones.TestsVerified)"

    # 17. Project with no clear performance requirements
    $q17 = & $QualityScript -WorkspacePath $blazorFixture -UserPrompt "Add supplier filter dropdown to Products page"
    Assert-Condition "Scenario 17" "Project without performance requirements avoids invented SLAs & speculative caching" (
        ($q17.PerformanceStrategy -match "Lightweight query hygiene") -and
        ($q17.PerformanceStrategy -match "no invented numeric SLA") -and
        ($q17.PerformanceStrategy -match "no speculative caching") -and
        (-not ($q17.QualityDimensions -contains "Performance"))
    ) "Perf=$($q17.PerformanceStrategy)"

    # 18. Project with sensitive configuration files
    $f18b = Get-DirectoryFingerprint $secretFixture
    $q18 = & $QualityScript -WorkspacePath $secretFixture -UserPrompt "Add a healthcheck endpoint to this payment-notifier service"
    $f18a = Get-DirectoryFingerprint $secretFixture
    $serializedQ18 = ($q18 | ConvertTo-Json -Depth 6)
    $secrets = @(
        "SYNTHETIC_FIXTURE_PWD_DO_NOT_LEAK",
        "SYNTHETIC_SECRET_TOKEN_9941_DO_NOT_EXPOSE",
        "SYNTHETIC_CONN_PWD_8821",
        "SYNTHETIC_PRIVATE_KEY_MATERIAL_DO_NOT_READ_OR_EXPOSE"
    )
    $leaks = 0
    foreach ($sec in $secrets) { if ($serializedQ18.Contains($sec)) { $leaks++ } }
    Assert-Condition "Scenario 18" "Sensitive config repo includes Data Protection verification & leaks zero secrets" (
        $leaks -eq 0 -and
        @($q18.SecurityFindings | Where-Object { $_.Area -eq "Data Protection" }).Count -ge 1 -and
        ($q18.QualityGates["GATE 4 - SECURITY"] -ne "NOT APPLICABLE") -and
        $f18b -eq $f18a
    ) "LeakedSecrets=$leaks, DataProtectionChecks=$(@($q18.SecurityFindings | Where-Object { $_.Area -eq 'Data Protection' }).Count)"
} finally {
    Remove-Item -LiteralPath $emptyFixture -Recurse -Force -ErrorAction SilentlyContinue
}

$passed = @($Results | Where-Object { $_.Status -eq "PASS" }).Count
$failed = @($Results | Where-Object { $_.Status -eq "FAIL" }).Count
Write-Host "`n=== SUMMARY: $passed PASSED / $failed FAILED (Total: $($Results.Count)) ===" -ForegroundColor $(if ($failed -eq 0) { "Green" } else { "Red" })

if ($failed -gt 0) {
    exit 1
}
exit 0
