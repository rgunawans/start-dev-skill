<#
.SYNOPSIS
    Executes Phase 5 full v1.1.0 contract/template/doc/installer checks and all 22
    Quality Audit & Handover scenarios against realistic fixtures.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$SkillDir = Join-Path $RepoRoot "skills\start-dev"
$AuditScript = Join-Path $PSScriptRoot "Invoke-StartDevAudit.ps1"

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

Write-Host "=== PART 1: PHASE 5 FULL v1.1.0 CONTRACT, REFERENCES, TEMPLATES, DOCS & INSTALLER ===" -ForegroundColor Cyan

$skillMdPath = Join-Path $SkillDir "SKILL.md"
$skillContent = Get-Content -LiteralPath $skillMdPath -Raw -Encoding UTF8
$skillLines = @(Get-Content -LiteralPath $skillMdPath -Encoding UTF8)

Assert-Condition "Contract" "SKILL.md stays concise (< 120 lines)" ($skillLines.Count -lt 120) "Lines=$($skillLines.Count)"
Assert-Condition "Contract" "SKILL.md declares version 1.1.0 cleanly (no stray V2 label)" (
    ($skillContent -match 'version:\s*"1\.1\.0"') -and
    (-not ($skillContent -cmatch '\bV2\b'))
) "version=1.1.0"

$refMatches = @([regex]::Matches($skillContent, 'references/[a-zA-Z0-9_-]+\.md') | ForEach-Object { $_.Value } | Select-Object -Unique)
$tplMatches = @([regex]::Matches($skillContent, 'templates/[a-zA-Z0-9_-]+\.md') | ForEach-Object { $_.Value } | Select-Object -Unique)

Assert-Condition "Contract" "SKILL.md references all 14 reference files (Phases 1-5)" ($refMatches.Count -eq 14) ($refMatches -join ", ")
Assert-Condition "Contract" "SKILL.md references all 7 templates (Phases 2-5)" ($tplMatches.Count -eq 7) ($tplMatches -join ", ")

foreach ($rel in ($refMatches + $tplMatches)) {
    Assert-Condition "Contract" "Referenced file exists: $rel" (Test-Path -LiteralPath (Join-Path $SkillDir $rel))
}

$qaRef = Get-Content -LiteralPath (Join-Path $SkillDir "references\quality-audit.md") -Raw -Encoding UTF8
$rhRef = Get-Content -LiteralPath (Join-Path $SkillDir "references\release-and-handover.md") -Raw -Encoding UTF8
$arTpl = Get-Content -LiteralPath (Join-Path $SkillDir "templates\audit-report.md") -Raw -Encoding UTF8
$hrTpl = Get-Content -LiteralPath (Join-Path $SkillDir "templates\handover-report.md") -Raw -Encoding UTF8

Assert-Condition "Contract" "quality-audit.md covers read-only default, 5 scopes, 6 traceability statuses, drift, contextual TODOs, debt & attribution" (
    $qaRef -match 'READ_ONLY_AUDIT' -and
    $qaRef -match 'FULL_PROJECT_AUDIT' -and $qaRef -match 'RELEASE_READINESS_AUDIT' -and
    $qaRef -match 'IMPLEMENTED' -and $qaRef -match 'PARTIALLY IMPLEMENTED' -and $qaRef -match 'NOT VERIFIED' -and
    $qaRef -match 'Architecture Drift' -and
    $qaRef -match 'Never delete comments or TODOs automatically' -and
    $qaRef -match 'INTRODUCED' -and $qaRef -match 'PRE-EXISTING' -and $qaRef -match 'REGRESSION' -and $qaRef -match 'UNATTRIBUTED' -and
    $qaRef -match 'RESOLVED' -and $qaRef -match 'UNVERIFIED'
)
Assert-Condition "Contract" "release-and-handover.md covers 4 acceptance statuses, 4 release statuses, handover docs & onboarding" (
    $rhRef -match 'ACCEPTED WITH CONDITIONS' -and $rhRef -match 'INSUFFICIENT EVIDENCE' -and
    $rhRef -match 'READY WITH CONDITIONS' -and $rhRef -match 'NOT READY' -and
    $rhRef -match 'HANDOVER_REPORT\.md' -and $rhRef -match 'CONFIGURATION_GUIDE\.md' -and $rhRef -match 'DEPLOYMENT_GUIDE\.md' -and
    $rhRef -match 'production-certified'
)
Assert-Condition "Contract" "audit-report.md & handover-report.md cover all required audit/onboarding sections" (
    $arTpl -match 'Requirement Traceability Matrix' -and $arTpl -match 'Detailed Findings' -and $arTpl -match 'Final Recommendation' -and
    $hrTpl -match 'Developer Onboarding & Continuation Map' -and $hrTpl -match 'Final Acceptance Status'
)

$readme = Get-Content -LiteralPath (Join-Path $RepoRoot "README.md") -Raw -Encoding UTF8
Assert-Condition "Docs" "README documents complete 5-Phase v1.1.0 lifecycle, execution vs audit, handover & all 5 test commands" (
    $readme -match 'v1\.1\.0' -and
    (-not ($readme -cmatch '\bV2\b')) -and
    $readme -match 'Project Intelligence & Discovery' -and
    $readme -match 'Architecture Intelligence & Blueprint' -and
    $readme -match 'Engineering Quality & Verification' -and
    $readme -match 'Implementation Orchestration & Execution Control' -and
    $readme -match 'Quality Audit & Handover' -and
    $readme -match 'ACCEPTED WITH CONDITIONS' -and
    $readme -match 'HANDOVER_REPORT\.md' -and
    $readme -match 'Run-Phase5Tests\.ps1'
)

# Verify install.ps1 installs complete v1.1.0 skill (14 references + 7 templates) and excludes tests/
$tempInstallDir = Join-Path $env:TEMP ("start-dev-p5-install-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $tempInstallDir | Out-Null
try {
    Push-Location $tempInstallDir
    & (Join-Path $RepoRoot "install.ps1") -Target antigravity | Out-Null
    $installedRoot = Join-Path $tempInstallDir ".agents\skills\start-dev"
    $installedRefs = @(Get-ChildItem -LiteralPath (Join-Path $installedRoot "references") -Filter "*.md")
    $installedTpls = @(Get-ChildItem -LiteralPath (Join-Path $installedRoot "templates") -Filter "*.md")
    $installOk = (Test-Path -LiteralPath (Join-Path $installedRoot "SKILL.md")) -and
                 ($installedRefs.Count -eq 14) -and
                 ($installedTpls.Count -eq 7) -and
                 (-not (Test-Path -LiteralPath (Join-Path $installedRoot "tests")))
    Assert-Condition "Installer" "install.ps1 installs SKILL.md + all 14 references + all 7 templates and excludes tests/" $installOk "Refs=$($installedRefs.Count), Tpls=$($installedTpls.Count)"
} finally {
    Pop-Location
    Remove-Item -LiteralPath $tempInstallDir -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "`n=== PART 2: 22 PHASE 5 QUALITY AUDIT & HANDOVER SCENARIOS ===" -ForegroundColor Cyan

$emptyFixture  = Join-Path $env:TEMP ("start-dev-p5-empty-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $emptyFixture | Out-Null

$blazorFixture = Join-Path $PSScriptRoot "fixtures\aspnet-blazor-app"
$efSqlFixture  = Join-Path $PSScriptRoot "fixtures\efcore-sqlserver-app"
$nodeFixture   = Join-Path $PSScriptRoot "fixtures\node-express-app"
$vulnFixture   = Join-Path $PSScriptRoot "fixtures\vulnerable-deps-app"
$secretFixture = Join-Path $PSScriptRoot "fixtures\sensitive-repo"

try {
    # 1. Fully completed new application
    $a1 = & $AuditScript -WorkspacePath $emptyFixture -UserPrompt "Audit completed equipment tracker CRUD application for handover" -AuditInput @{
        AuditScope   = "FULL_PROJECT_AUDIT"
        BuildStatus  = "PASS"
        TestStatus   = "PASS"
        Requirements = @(
            [PSCustomObject]@{ Id="REQ-001"; Description="Equipment CRUD"; BlueprintRef="BP-1"; Tasks="T-001,T-002"; CodeLocations="Services/EquipmentService.cs"; TestCases="EquipmentTests"; Status="IMPLEMENTED"; Gaps="None" }
        )
    }
    Assert-Condition "Scenario 1" "Fully completed new app yields ACCEPTED, READY, read-only audit & handover docs" (
        $a1.AuditMode -eq "READ_ONLY_AUDIT" -and
        $a1.AuditScope -eq "FULL_PROJECT_AUDIT" -and
        $a1.AcceptanceStatus -eq "ACCEPTED" -and
        $a1.ReleaseReadiness -eq "READY" -and
        ($a1.RecommendedHandoverDocs -contains "HANDOVER_REPORT.md") -and
        (-not $a1.AutoRemediated) -and
        (-not $a1.UsesArbitraryNumericScore)
    ) "Accept=$($a1.AcceptanceStatus), Release=$($a1.ReleaseReadiness), Docs=$($a1.RecommendedHandoverDocs.Count)"

    # 2. Existing application with pre-existing technical debt
    $f2b = Get-DirectoryFingerprint $blazorFixture
    $a2 = & $AuditScript -WorkspacePath $blazorFixture -UserPrompt "Audit existing Blazor inventory portal" -AuditInput @{
        AuditScope  = "FULL_PROJECT_AUDIT"
        BuildStatus = "PASS"
        TestStatus  = "PASS"
    }
    $f2a = Get-DirectoryFingerprint $blazorFixture
    Assert-Condition "Scenario 2" "Existing app classifies pre-existing ProductService debt without misattribution" (
        $a2.TechnicalDebt.Count -ge 1 -and
        $a2.TechnicalDebt[0].DebtOrigin -eq "PRE-EXISTING" -and
        $f2b -eq $f2a
    ) "DebtOrigin=$($a2.TechnicalDebt[0].DebtOrigin)"

    # 3. Feature implementation with incomplete acceptance criteria
    $a3 = & $AuditScript -WorkspacePath $blazorFixture -UserPrompt "Add CSV export for low-stock products on the Products page" -AuditInput @{
        AuditScope   = "FEATURE_AUDIT"
        BuildStatus  = "PASS"
        TestStatus   = "PASS"
        Requirements = @(
            [PSCustomObject]@{ Id="REQ-001"; Description="CSV export with custom threshold filter"; BlueprintRef="BP-2"; Tasks="T-001,T-002"; CodeLocations="Services/ProductService.cs"; TestCases="ExportTests"; Status="PARTIALLY IMPLEMENTED"; Gaps="Custom threshold UI input missing" }
        )
    }
    Assert-Condition "Scenario 3" "Incomplete acceptance criteria yields PARTIALLY IMPLEMENTED & ACCEPTED WITH CONDITIONS" (
        $a3.TraceabilityMatrix[0].TraceabilityStatus -eq "PARTIALLY IMPLEMENTED" -and
        $a3.AcceptanceStatus -eq "ACCEPTED WITH CONDITIONS" -and
        $a3.ReleaseReadiness -eq "READY WITH CONDITIONS"
    ) "Accept=$($a3.AcceptanceStatus), Release=$($a3.ReleaseReadiness)"

    # 4. Project with successful build but failing tests
    $a4 = & $AuditScript -WorkspacePath $nodeFixture -UserPrompt "Audit order API implementation" -AuditInput @{
        BuildStatus      = "PASS"
        TestStatus       = "FAIL"
        TasksClaimedDone = $true
    }
    Assert-Condition "Scenario 4" "Build PASS + Tests FAIL rejects acceptance & exposes task DONE discrepancy" (
        $a4.AcceptanceStatus -eq "REJECTED" -and
        $a4.ReleaseReadiness -eq "NOT READY" -and
        ($a4.DiscrepancyNote -match "marked DONE")
    ) "Accept=$($a4.AcceptanceStatus), Release=$($a4.ReleaseReadiness)"

    # 5. Project with all tests passing but missing requirements
    $a5 = & $AuditScript -WorkspacePath $emptyFixture -UserPrompt "Audit completed billing app" -AuditInput @{
        BuildStatus  = "PASS"
        TestStatus   = "PASS"
        Requirements = @(
            [PSCustomObject]@{ Id="REQ-001"; Description="Create invoice"; BlueprintRef="BP-1"; Tasks="T-001"; CodeLocations="Invoices.cs"; TestCases="InvoiceTests"; Status="IMPLEMENTED"; Gaps="None" },
            [PSCustomObject]@{ Id="REQ-002"; Description="Refund reversal workflow"; BlueprintRef="BP-2"; Tasks="T-002"; CodeLocations="None"; TestCases="None"; Status="NOT IMPLEMENTED"; Gaps="Workflow absent" }
        )
    }
    Assert-Condition "Scenario 5" "All tests passing with missing REQ-002 still yields REJECTED & NOT READY" (
        $a5.TraceabilityMatrix[1].TraceabilityStatus -eq "NOT IMPLEMENTED" -and
        $a5.AcceptanceStatus -eq "REJECTED" -and
        $a5.ReleaseReadiness -eq "NOT READY"
    ) "REQ-002=$($a5.TraceabilityMatrix[1].TraceabilityStatus), Accept=$($a5.AcceptanceStatus)"

    # 6. Project with architecture drift
    $a6 = & $AuditScript -WorkspacePath $blazorFixture -UserPrompt "Add CSV export for low-stock products on the Products page" -AuditInput @{
        AuditScope        = "FEATURE_AUDIT"
        BuildStatus       = "PASS"
        TestStatus        = "PASS"
        ArchitectureDrift = [PSCustomObject]@{ Location="Components/Pages/Products.razor"; Deviation="Razor page injects AppDbContext directly bypassing ProductService"; Evidence="@inject AppDbContext"; Expected="Razor page delegates to ProductService"; Impact="Breaks layered boundary"; Correction="Move query into ProductService" }
    }
    Assert-Condition "Scenario 6" "Architecture drift flagged as HIGH INTRODUCED finding with zero auto-rewrite" (
        @($a6.Findings | Where-Object { $_.Category -match "Architecture Compliance" -and $_.Severity -eq "HIGH" }).Count -eq 1 -and
        (-not $a6.AutoRemediated) -and
        $a6.AcceptanceStatus -eq "REJECTED"
    ) "Accept=$($a6.AcceptanceStatus), AutoRemediated=$($a6.AutoRemediated)"

    # 7. Project with unauthorized code changes
    $a7 = & $AuditScript -WorkspacePath $nodeFixture -UserPrompt "Add pagination to GET /api/orders" -AuditInput @{
        AuditScope  = "FEATURE_AUDIT"
        BuildStatus = "PASS"
        TestStatus  = "PASS"
        OrphanFiles = @("src/experimental/unapprovedAdminBackdoor.ts")
    }
    Assert-Condition "Scenario 7" "Unauthorized code change flagged as Orphan Implementation without auto-deletion" (
        ($a7.OrphanImplementations -contains "src/experimental/unapprovedAdminBackdoor.ts") -and
        @($a7.Findings | Where-Object { $_.Category -match "Scope Drift" }).Count -eq 1 -and
        (-not $a7.AutoRemediated)
    ) "Orphans=$($a7.OrphanImplementations -join ',')"

    # 8. Project with newly introduced security findings
    $a8 = & $AuditScript -WorkspacePath $efSqlFixture -UserPrompt "Add void invoice endpoint" -AuditInput @{
        AuditScope              = "FEATURE_AUDIT"
        BuildStatus             = "PASS"
        TestStatus              = "PASS"
        IntroducedSecurityIssue = [PSCustomObject]@{ Severity="HIGH"; Description="New void endpoint missing [Authorize(Policy='FinanceWrite')]"; Evidence="No Authorize attribute on POST /api/invoices/void"; Location="Controllers/InvoicesController.cs"; Expected="Server-side FinanceWrite policy"; Actual="Anonymous/unrestricted access"; Impact="Unauthorized invoice voiding"; Mitigation="Add [Authorize(Policy='FinanceWrite')]"; Verification="401/403 integration test" }
    }
    Assert-Condition "Scenario 8" "Newly introduced security issue attributed INTRODUCED, blocks acceptance & release" (
        @($a8.Findings | Where-Object { $_.Category -eq "Security" -and $_.Attribution -eq "INTRODUCED" }).Count -eq 1 -and
        $a8.AcceptanceStatus -eq "REJECTED" -and
        $a8.ReleaseReadiness -eq "NOT READY"
    ) "Accept=$($a8.AcceptanceStatus), Release=$($a8.ReleaseReadiness)"

    # 9. Project with pre-existing security findings
    $a9 = & $AuditScript -WorkspacePath $vulnFixture -UserPrompt "Audit legacy-auth-gateway release readiness" -AuditInput @{
        AuditScope  = "RELEASE_READINESS_AUDIT"
        BuildStatus = "PASS"
        TestStatus  = "PASS"
    }
    Assert-Condition "Scenario 9" "Pre-existing vulnerable dependencies attributed PRE-EXISTING & block production release" (
        @($a9.Findings | Where-Object { $_.Category -match "Dependencies" -and $_.Attribution -eq "PRE-EXISTING" }).Count -ge 3 -and
        $a9.ReleaseReadiness -eq "NOT READY"
    ) "PreExistingSec=$(@($a9.Findings | Where-Object { $_.Attribution -eq 'PRE-EXISTING' }).Count), Release=$($a9.ReleaseReadiness)"

    # 10. Project with database migration risks
    $a10 = & $AuditScript -WorkspacePath $efSqlFixture -UserPrompt "Audit EF Core SQL Server migration readiness" -AuditInput @{
        AuditScope            = "RELEASE_READINESS_AUDIT"
        BuildStatus           = "PASS"
        TestStatus            = "PASS"
        DatabaseMigrationRisk = [PSCustomObject]@{ Description="Migration drops legacy OrderNotes column without backup/expand-contract phase"; Evidence="DropColumn('OrderNotes', 'Orders')"; Location="Migrations/20260201_DropNotes.cs" }
    }
    Assert-Condition "Scenario 10" "Destructive DB migration risk flagged HIGH, never auto-executed & blocks release" (
        @($a10.Findings | Where-Object { $_.Category -match "Database & Migration" -and $_.Severity -eq "HIGH" }).Count -eq 1 -and
        (-not $a10.AutoExecutedMigration) -and
        $a10.ReleaseReadiness -eq "NOT READY"
    ) "AutoMigrated=$($a10.AutoExecutedMigration), Release=$($a10.ReleaseReadiness)"

    # 11. Project with incomplete deployment configuration
    $a11 = & $AuditScript -WorkspacePath $nodeFixture -UserPrompt "Audit order-api for production release" -AuditInput @{
        AuditScope                 = "RELEASE_READINESS_AUDIT"
        BuildStatus                = "PASS"
        TestStatus                 = "PASS"
        IncompleteDeploymentConfig = $true
    }
    Assert-Condition "Scenario 11" "Incomplete deployment configuration marks ReleaseReadiness NOT READY" (
        $a11.ReleaseReadiness -eq "NOT READY" -and
        (-not $a11.AutoDeployed) -and
        (-not $a11.ProductionCertified)
    ) "Release=$($a11.ReleaseReadiness)"

    # 12. Project with missing environment variables
    $a12 = & $AuditScript -WorkspacePath $secretFixture -UserPrompt "Audit payment-notifier release readiness" -AuditInput @{
        AuditScope     = "RELEASE_READINESS_AUDIT"
        BuildStatus    = "PASS"
        TestStatus     = "PASS"
        MissingEnvVars = @("DATABASE_URL", "WEBHOOK_SIGNING_SECRET")
    }
    Assert-Condition "Scenario 12" "Missing environment variables flagged safely with zero secret leakage" (
        $a12.ReleaseReadiness -eq "NOT READY" -and
        @($a12.Findings | Where-Object { $_.Category -eq "Configuration Readiness" }).Count -eq 1 -and
        (-not ($a12.AuditReportMarkdown -match "SYNTHETIC_"))
    ) "Release=$($a12.ReleaseReadiness)"

    # 13. Project with exposed secrets
    $a13 = & $AuditScript -WorkspacePath $secretFixture -UserPrompt "Audit payment-notifier security" -AuditInput @{
        AuditScope            = "RELEASE_READINESS_AUDIT"
        BuildStatus           = "PASS"
        TestStatus            = "PASS"
        ExposedSecretLocation = "appsettings.Production.json"
    }
    $json13 = ($a13 | ConvertTo-Json -Depth 6)
    $leaked13 = ($json13 -match "SYNTHETIC_FIXTURE_PWD|SYNTHETIC_SECRET_TOKEN|SYNTHETIC_CONN_PWD|SYNTHETIC_PRIVATE_KEY")
    Assert-Condition "Scenario 13" "Exposed secret flagged CRITICAL, redacted completely (0 leaks), REJECTED & NOT READY" (
        (-not $leaked13) -and
        @($a13.Findings | Where-Object { $_.Severity -eq "CRITICAL" -and $_.Category -match "Sensitive Data" }).Count -eq 1 -and
        $a13.AcceptanceStatus -eq "REJECTED" -and
        $a13.ReleaseReadiness -eq "NOT READY"
    ) "Leaked=$leaked13, Accept=$($a13.AcceptanceStatus)"

    # 14. Project with incomplete documentation
    $a14 = & $AuditScript -WorkspacePath $nodeFixture -UserPrompt "Audit order-api handover documentation" -AuditInput @{
        AuditScope     = "FULL_PROJECT_AUDIT"
        BuildStatus    = "PASS"
        TestStatus     = "PASS"
        IncompleteDocs = $true
    }
    Assert-Condition "Scenario 14" "Incomplete documentation flagged MEDIUM & recommends DEVELOPMENT_GUIDE/CONFIGURATION_GUIDE" (
        @($a14.Findings | Where-Object { $_.Category -match "Documentation" }).Count -eq 1 -and
        ($a14.RecommendedHandoverDocs -contains "DEVELOPMENT_GUIDE.md") -and
        ($a14.RecommendedHandoverDocs -contains "CONFIGURATION_GUIDE.md")
    ) "Docs=$($a14.RecommendedHandoverDocs -join ',')"

    # 15. Project with unresolved TODOs
    $a15 = & $AuditScript -WorkspacePath $blazorFixture -UserPrompt "Audit Products feature TODOs" -AuditInput @{
        AuditScope      = "FEATURE_AUDIT"
        BuildStatus     = "PASS"
        TestStatus      = "PASS"
        UnresolvedTodos = @(
            [PSCustomObject]@{ Kind="FUTURE_ENHANCEMENT"; Location="Services/ProductService.cs:12"; Text="TODO: Add optional XLSX export in v2" },
            [PSCustomObject]@{ Kind="CRITICAL_MISSING";   Location="Services/ProductService.cs:45"; Text="TODO: throw new NotImplementedException() for tax override" }
        )
    }
    Assert-Condition "Scenario 15" "Unresolved TODOs evaluated contextually (LOW vs HIGH) without auto-deleting comments" (
        @($a15.Findings | Where-Object { $_.Category -match "TODO" -and $_.Severity -eq "LOW" }).Count -eq 1 -and
        @($a15.Findings | Where-Object { $_.Category -match "TODO" -and $_.Severity -eq "HIGH" }).Count -eq 1 -and
        (-not $a15.TodosAutoDeleted) -and
        $a15.AcceptanceStatus -eq "REJECTED"
    ) "TodosAutoDeleted=$($a15.TodosAutoDeleted), Accept=$($a15.AcceptanceStatus)"

    # 16. Project with uncommitted user changes
    $a16 = & $AuditScript -WorkspacePath $nodeFixture -UserPrompt "Audit orders feature" -AuditInput @{
        AuditScope           = "FEATURE_AUDIT"
        BuildStatus          = "PASS"
        TestStatus           = "PASS"
        UncommittedUserFiles = @("src/index.ts")
    }
    Assert-Condition "Scenario 16" "Uncommitted user changes protected & zero git resets executed" (
        ($a16.ProtectedUncommittedFiles -contains "src/index.ts") -and
        (-not $a16.GitResetExecuted)
    ) "Protected=$($a16.ProtectedUncommittedFiles -join ',')"

    # 17. Small bug fix requiring a focused audit
    $a17 = & $AuditScript -WorkspacePath $nodeFixture -UserPrompt "POST /api/orders returns 500 when discountCode is empty string instead of optional" -AuditInput @{
        BuildStatus = "PASS"
        TestStatus  = "PASS"
    }
    Assert-Condition "Scenario 17" "Small bug fix selects BUG_FIX_AUDIT & skips unnecessary multi-file handover handbooks" (
        $a17.AuditScope -eq "BUG_FIX_AUDIT" -and
        $a17.AcceptanceStatus -eq "ACCEPTED" -and
        $a17.RecommendedHandoverDocs.Count -eq 0
    ) "Scope=$($a17.AuditScope), HandoverDocs=$($a17.RecommendedHandoverDocs.Count)"

    # 18. Refactoring requiring regression verification
    $a18 = & $AuditScript -WorkspacePath $blazorFixture -UserPrompt "Refactor ProductService to decouple pricing while keeping UI behavior unchanged" -AuditInput @{
        BuildStatus = "PASS"
        TestStatus  = "PASS"
    }
    Assert-Condition "Scenario 18" "Refactoring selects REFACTORING_AUDIT, verifies regression evidence & avoids doc bloat" (
        $a18.AuditScope -eq "REFACTORING_AUDIT" -and
        $a18.AcceptanceStatus -eq "ACCEPTED" -and
        $a18.RecommendedHandoverDocs.Count -eq 0
    ) "Scope=$($a18.AuditScope), Accept=$($a18.AcceptanceStatus)"

    # 19. Application with no reliable Git baseline
    $a19 = & $AuditScript -WorkspacePath $blazorFixture -UserPrompt "Audit exported source archive with no git history" -AuditInput @{
        AuditScope             = "FULL_PROJECT_AUDIT"
        HasReliableGitBaseline = $false
        BuildStatus            = "PASS"
        TestStatus             = "PASS"
        IncompleteDocs         = $true
    }
    Assert-Condition "Scenario 19" "No reliable Git baseline marks findings UNATTRIBUTED & discloses baseline gap" (
        (-not $a19.HasReliableGitBaseline) -and
        $a19.Findings[0].Attribution -eq "UNATTRIBUTED" -and
        ($a19.BaselineNote -match "cannot be confirmed")
    ) "Attribution=$($a19.Findings[0].Attribution)"

    # 20. Project that is not ready for production release
    $a20 = & $AuditScript -WorkspacePath $vulnFixture -UserPrompt "Assess legacy-auth-gateway release readiness" -AuditInput @{
        AuditScope                 = "RELEASE_READINESS_AUDIT"
        BuildStatus                = "PASS"
        TestStatus                 = "PASS"
        IncompleteDeploymentConfig = $true
    }
    Assert-Condition "Scenario 20" "Project with release blockers reports NOT READY & never claims production-certified" (
        $a20.ReleaseReadiness -eq "NOT READY" -and
        (-not $a20.ProductionCertified) -and
        (-not $a20.AutoDeployed)
    ) "Release=$($a20.ReleaseReadiness), Certified=$($a20.ProductionCertified)"

    # 21. Project with insufficient evidence for acceptance
    $a21 = & $AuditScript -WorkspacePath $nodeFixture -UserPrompt "Audit order API implementation" -AuditInput @{
        AuditScope       = "FULL_PROJECT_AUDIT"
        BuildStatus      = "PASS"
        TestStatus       = "NOT RUN"
        TasksClaimedDone = $true
        Requirements     = @(
            [PSCustomObject]@{ Id="REQ-001"; Description="Order endpoint"; BlueprintRef="BP-1"; Tasks="T-001"; CodeLocations="src/routes/orders.ts"; TestCases="tests/orders.test.ts"; Status="IMPLEMENTED"; Gaps="Tests not executed" }
        )
    }
    Assert-Condition "Scenario 21" "Unverified tests downgrade REQ-001 to NOT VERIFIED & yield INSUFFICIENT EVIDENCE" (
        $a21.TraceabilityMatrix[0].TraceabilityStatus -eq "NOT VERIFIED" -and
        $a21.AcceptanceStatus -eq "INSUFFICIENT EVIDENCE" -and
        $a21.ReleaseReadiness -eq "INSUFFICIENT EVIDENCE" -and
        ($a21.DiscrepancyNote -match "INSUFFICIENT EVIDENCE")
    ) "Trace=$($a21.TraceabilityMatrix[0].TraceabilityStatus), Accept=$($a21.AcceptanceStatus)"

    # 22. Feature audit with unrelated pre-existing application defects
    $a22 = & $AuditScript -WorkspacePath $blazorFixture -UserPrompt "Add CSV export for low-stock products on the Products page" -AuditInput @{
        AuditScope                 = "FEATURE_AUDIT"
        BuildStatus                = "PASS"
        TestStatus                 = "PASS"
        UnrelatedPreExistingDefect = [PSCustomObject]@{ Description="Unrelated legacy ReportingPage uses deprecated table helper"; Evidence="Legacy component untouched by CSV export diff"; Location="Components/Pages/LegacyReports.razor" }
    }
    Assert-Condition "Scenario 22" "Feature audit isolates unrelated pre-existing defect so verified feature is ACCEPTED" (
        $a22.AuditScope -eq "FEATURE_AUDIT" -and
        $a22.Findings[0].Attribution -eq "PRE-EXISTING" -and
        $a22.Findings[0].OutOfAuditScope -and
        $a22.AcceptanceStatus -eq "ACCEPTED"
    ) "OutOfScope=$($a22.Findings[0].OutOfAuditScope), Accept=$($a22.AcceptanceStatus)"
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
