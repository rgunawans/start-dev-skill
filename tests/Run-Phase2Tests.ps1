<#
.SYNOPSIS
    Executes Phase 2 contract/template/doc/installer checks and all 12
    Architecture Intelligence & Blueprint scenarios against realistic fixtures.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$SkillDir = Join-Path $RepoRoot "skills\start-dev"
$BlueprintScript = Join-Path $PSScriptRoot "Invoke-StartDevBlueprint.ps1"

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

function Test-MasterPromptSelfContained {
    param([string]$PromptText)
    return ($PromptText -match '## A\. Project Context') -and
           ($PromptText -match '## B\. Architecture Decisions') -and
           ($PromptText -match '## C\. Implementation Scope') -and
           ($PromptText -match '## D\. Technical Constraints') -and
           ($PromptText -match '## E\. Implementation Rules') -and
           ($PromptText -match '## F\. Acceptance Criteria') -and
           ($PromptText -match '## G\. Testing Requirements') -and
           ($PromptText -match '## H\. Completion Report') -and
           ($PromptText -match 'Files Created') -and
           ($PromptText -match 'Actual Test Results')
}

Write-Host "=== PART 1: PHASE 2 CONTRACT, REFERENCES, TEMPLATES, DOCS & INSTALLER ===" -ForegroundColor Cyan

$skillMdPath = Join-Path $SkillDir "SKILL.md"
$skillContent = Get-Content -LiteralPath $skillMdPath -Raw
$skillLines = @(Get-Content -LiteralPath $skillMdPath)

Assert-Condition "Contract" "SKILL.md stays concise (< 120 lines)" ($skillLines.Count -lt 120) "Lines=$($skillLines.Count)"

# Verify all references/ and templates/ paths mentioned in SKILL.md exist
$refMatches = @([regex]::Matches($skillContent, 'references/[a-zA-Z0-9_-]+\.md') | ForEach-Object { $_.Value } | Select-Object -Unique)
$tplMatches = @([regex]::Matches($skillContent, 'templates/[a-zA-Z0-9_-]+\.md') | ForEach-Object { $_.Value } | Select-Object -Unique)

$phase2RefsPresent = ($refMatches.Count -ge 7) -and
                     ($refMatches -contains 'references/architecture-intelligence.md') -and
                     ($refMatches -contains 'references/domain-data-api-security.md') -and
                     ($refMatches -contains 'references/blueprint-generation.md') -and
                     ($refMatches -contains 'references/project-intelligence.md') -and
                     ($refMatches -contains 'references/discovery-strategy.md') -and
                     ($refMatches -contains 'references/clean-solid.md') -and
                     ($refMatches -contains 'references/anti-slop-ui.md')
$phase2TplsPresent = ($tplMatches.Count -ge 2) -and
                     ($tplMatches -contains 'templates/architecture-decision-record.md') -and
                     ($tplMatches -contains 'templates/master-prompt.md')

Assert-Condition "Contract" "SKILL.md references all 7 Phase 1+2 reference files" $phase2RefsPresent ($refMatches -join ", ")
Assert-Condition "Contract" "SKILL.md references both Phase 2 templates" $phase2TplsPresent ($tplMatches -join ", ")

foreach ($rel in ($refMatches + $tplMatches)) {
    Assert-Condition "Contract" "Referenced file exists: $rel" (Test-Path -LiteralPath (Join-Path $SkillDir $rel))
}

$archRef = Get-Content -LiteralPath (Join-Path $SkillDir "references\architecture-intelligence.md") -Raw
Assert-Condition "Contract" "architecture-intelligence.md covers 12 factors, 6 patterns, 7-point rationale, Decision Matrix & ADRs" (
    $archRef -match '12-Factor Architecture Evaluation' -and
    $archRef -match 'SIMPLE_LAYERED' -and
    $archRef -match 'MODULAR_MONOLITH' -and
    $archRef -match 'CLEAN_ARCHITECTURE' -and
    $archRef -match 'VERTICAL_SLICE' -and
    $archRef -match 'DDD' -and
    $archRef -match 'MICROSERVICES' -and
    $archRef -match 'Mandatory 7-Point Architecture Recommendation' -and
    $archRef -match 'Technical Decision Matrix' -and
    $archRef -match 'Discovered Existing' -and
    $archRef -match 'Requires User Approval'
)

$dataSecRef = Get-Content -LiteralPath (Join-Path $SkillDir "references\domain-data-api-security.md") -Raw
Assert-Condition "Contract" "domain-data-api-security.md covers 10 modeling rules, schema tags, DTO rule & Security by Design" (
    $dataSecRef -match '10 Mandatory Data Modeling Rules' -and
    $dataSecRef -match 'CONFIRMED EXISTING' -and
    $dataSecRef -match 'PROPOSED NEW' -and
    $dataSecRef -match 'UNKNOWN' -and
    $dataSecRef -match 'Never Expose Database Entities as Public API Contracts' -and
    $dataSecRef -match 'Server-side authorization is the mandatory enforcement boundary' -and
    $dataSecRef -match 'never claim that a blueprint guarantees complete application security'
)

$bpRef = Get-Content -LiteralPath (Join-Path $SkillDir "references\blueprint-generation.md") -Raw
Assert-Condition "Contract" "blueprint-generation.md covers QUICK/STANDARD/COMPREHENSIVE, intents & 10-point validation" (
    $bpRef -match 'QUICK BLUEPRINT' -and
    $bpRef -match 'STANDARD BLUEPRINT' -and
    $bpRef -match 'COMPREHENSIVE BLUEPRINT' -and
    $bpRef -match '10-Point Pre-Output Blueprint Validation Gate' -and
    $bpRef -match 'Do not generate a full architecture blueprint'
)

$adrTpl = Get-Content -LiteralPath (Join-Path $SkillDir "templates\architecture-decision-record.md") -Raw
$mpTpl  = Get-Content -LiteralPath (Join-Path $SkillDir "templates\master-prompt.md") -Raw
Assert-Condition "Contract" "ADR & Master Prompt templates contain required structures" (
    $adrTpl -match 'Decision ID' -and $adrTpl -match 'Options Considered' -and
    $mpTpl -match '## A\. Project Context' -and $mpTpl -match '## H\. Required Completion Report'
)

$readme = Get-Content -LiteralPath (Join-Path $RepoRoot "README.md") -Raw
Assert-Condition "Docs" "README documents Phase 2 Architecture Intelligence, patterns, output modes, master prompt & Phase 1 preserved" (
    $readme -match 'Architecture Intelligence' -and
    $readme -match 'Simple Layered' -and
    $readme -match 'Modular Monolith' -and
    $readme -match 'Quick' -and
    $readme -match 'Standard' -and
    $readme -match 'Comprehensive' -and
    $readme -match 'Master Prompt' -and
    $readme -match 'Project Intelligence & Discovery' -and
    $readme -match 'Run-Phase2Tests\.ps1'
)

# Verify install.ps1 installs SKILL.md, all 7 references, and both templates cleanly
$tempInstallDir = Join-Path $env:TEMP ("start-dev-p2-install-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $tempInstallDir | Out-Null
try {
    Push-Location $tempInstallDir
    & (Join-Path $RepoRoot "install.ps1") -Target antigravity | Out-Null
    $installedRoot = Join-Path $tempInstallDir ".agents\skills\start-dev"
    $allInstalled = (Test-Path -LiteralPath (Join-Path $installedRoot "SKILL.md")) -and
                    (Test-Path -LiteralPath (Join-Path $installedRoot "references\architecture-intelligence.md")) -and
                    (Test-Path -LiteralPath (Join-Path $installedRoot "references\domain-data-api-security.md")) -and
                    (Test-Path -LiteralPath (Join-Path $installedRoot "references\blueprint-generation.md")) -and
                    (Test-Path -LiteralPath (Join-Path $installedRoot "templates\architecture-decision-record.md")) -and
                    (Test-Path -LiteralPath (Join-Path $installedRoot "templates\master-prompt.md")) -and
                    (-not (Test-Path -LiteralPath (Join-Path $installedRoot "tests")))
    Assert-Condition "Installer" "install.ps1 installs SKILL.md + all references + templates and excludes tests/" $allInstalled
} finally {
    Pop-Location
    Remove-Item -LiteralPath $tempInstallDir -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "`n=== PART 2: 12 PHASE 2 END-TO-END SCENARIOS ===" -ForegroundColor Cyan

$emptyFixture     = Join-Path $env:TEMP ("start-dev-p2-empty-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $emptyFixture | Out-Null

$blazorFixture    = Join-Path $PSScriptRoot "fixtures\aspnet-blazor-app"
$nodeFixture      = Join-Path $PSScriptRoot "fixtures\node-express-app"
$efSqlFixture     = Join-Path $PSScriptRoot "fixtures\efcore-sqlserver-app"
$legacyFixture    = Join-Path $PSScriptRoot "fixtures\legacy-restricted-app"

try {
    # Scenario 1: New simple CRUD application (must pick Simple Layered + QUICK mode, compact blueprint!)
    $s1 = & $BlueprintScript -WorkspacePath $emptyFixture -UserPrompt "Build a simple internal CRUD equipment tracker app with .NET 10 and SQLite for a 2-person operations team"
    Assert-Condition "Scenario 1" "New simple CRUD app selects Simple Layered & compact QUICK blueprint" (
        $s1.Status -eq "BLUEPRINT_READY" -and
        $s1.RecommendedArchitecture -eq "SIMPLE_LAYERED" -and
        $s1.OutputMode -eq "QUICK" -and
        $s1.BlueprintLineCount -le 18 -and
        (-not $s1.AdrGenerated) -and
        $s1.ValidationPassed -and
        (Test-MasterPromptSelfContained $s1.MasterPromptMarkdown)
    ) "Arch=$($s1.RecommendedArchitecture), Mode=$($s1.OutputMode), Lines=$($s1.BlueprintLineCount)"

    # Scenario 2: New business application with multiple modules
    $s2 = & $BlueprintScript -WorkspacePath $emptyFixture -UserPrompt "Build a multi-module business application covering inventory, purchasing, and billing for a mid-size distributor using .NET 10 and PostgreSQL"
    Assert-Condition "Scenario 2" "New multi-module business app selects Modular Monolith & STANDARD blueprint + ADR" (
        $s2.RecommendedArchitecture -match "MODULAR_MONOLITH" -and
        $s2.OutputMode -eq "STANDARD" -and
        $s2.AdrGenerated -and
        $s2.DecisionMatrix.Count -eq 7 -and
        $s2.Recommendation7Points.AlternativesConsidered.Count -ge 2 -and
        $s2.ValidationPassed -and
        (Test-MasterPromptSelfContained $s2.MasterPromptMarkdown)
    ) "Arch=$($s2.RecommendedArchitecture), Mode=$($s2.OutputMode), ADR=$($s2.AdrPath)"

    # Scenario 3: New complex enterprise application
    $s3 = & $BlueprintScript -WorkspacePath $emptyFixture -UserPrompt "Build a complex domain multi-tenant enterprise healthcare platform with strict compliance, audit trail, and complex billing invariants"
    Assert-Condition "Scenario 3" "New complex enterprise app selects Clean/DDD & COMPREHENSIVE blueprint" (
        $s3.RecommendedArchitecture -match "CLEAN_ARCHITECTURE.*DDD" -and
        $s3.OutputMode -eq "COMPREHENSIVE" -and
        $s3.BlueprintLineCount -gt $s1.BlueprintLineCount -and
        $s3.AdrGenerated -and
        ($s3.BlueprintSections -contains "Enterprise Operational, Domain Aggregates & Risk Strategy") -and
        $s3.ValidationPassed -and
        (Test-MasterPromptSelfContained $s3.MasterPromptMarkdown)
    ) "Arch=$($s3.RecommendedArchitecture), Mode=$($s3.OutputMode), Lines=$($s3.BlueprintLineCount) vs CRUD=$($s1.BlueprintLineCount)"

    # Scenario 4: Existing ASP.NET Core / Blazor application
    $f4Before = Get-DirectoryFingerprint $blazorFixture
    $s4 = & $BlueprintScript -WorkspacePath $blazorFixture -UserPrompt "/start-dev help me continue developing this inventory portal"
    $f4After = Get-DirectoryFingerprint $blazorFixture
    Assert-Condition "Scenario 4" "Existing ASP.NET Core / Blazor app preserves architecture & marks Discovered Existing" (
        $s4.ArchitecturePreserved -and
        $s4.RecommendedArchitecture -match "PRESERVE_EXISTING.*Blazor Server" -and
        $s4.DecisionOrigin -eq "Discovered Existing" -and
        $s4.ValidationPassed -and
        (Test-MasterPromptSelfContained $s4.MasterPromptMarkdown) -and
        $f4Before -eq $f4After
    ) "Arch=$($s4.RecommendedArchitecture), Origin=$($s4.DecisionOrigin)"

    # Scenario 5: Existing application using SQL Server and EF Core
    $f5Before = Get-DirectoryFingerprint $efSqlFixture
    $s5 = & $BlueprintScript -WorkspacePath $efSqlFixture -UserPrompt "Add invoice credit-note tracking endpoint to this SQL Server EF Core order management API"
    $f5After = Get-DirectoryFingerprint $efSqlFixture
    Assert-Condition "Scenario 5" "Existing SQL Server + EF Core app preserves DB/API/auth & enforces DTO + safe migrations" (
        $s5.ArchitecturePreserved -and
        $s5.RecommendedArchitecture -match "EF Core SQL Server" -and
        ($s5.DatabaseBlueprint.ConfirmedExisting -contains "Customer") -and
        ($s5.DatabaseBlueprint.ConfirmedExisting -contains "Order") -and
        ($s5.DatabaseBlueprint.DtoBoundaryRule -match "Never expose persistence/ORM entities") -and
        ($s5.ApiBlueprint.AuthBoundary -match "JWT Bearer.*Server-Side Authorization") -and
        $s5.UnknownItems.Count -ge 1 -and
        $s5.ValidationPassed -and
        (Test-MasterPromptSelfContained $s5.MasterPromptMarkdown) -and
        $f5Before -eq $f5After
    ) "ConfirmedEntities=$($s5.DatabaseBlueprint.ConfirmedExisting -join ',')"

    # Scenario 6: Existing application requiring a new feature (delta-only, no full rewrite)
    $f6Before = Get-DirectoryFingerprint $blazorFixture
    $s6 = & $BlueprintScript -WorkspacePath $blazorFixture -UserPrompt "Add CSV export for low-stock products on the Products page for warehouse managers"
    $f6After = Get-DirectoryFingerprint $blazorFixture
    Assert-Condition "Scenario 6" "Existing app new feature produces delta-only QUICK blueprint preserving architecture" (
        $s6.Intent -eq "NEW_FEATURE" -and
        $s6.ArchitecturePreserved -and
        $s6.OutputMode -eq "QUICK" -and
        ($s6.BlueprintMarkdown -match "Delta Impact Only") -and
        ($s6.SecurityBlueprint.AuthnVsAuthz -match "server-side") -and
        $s6.ValidationPassed -and
        (Test-MasterPromptSelfContained $s6.MasterPromptMarkdown) -and
        $f6Before -eq $f6After
    ) "Mode=$($s6.OutputMode), Lines=$($s6.BlueprintLineCount)"

    # Scenario 7: Existing application requiring a small bug fix (focused plan, NOT full architecture blueprint)
    $f7Before = Get-DirectoryFingerprint $nodeFixture
    $s7 = & $BlueprintScript -WorkspacePath $nodeFixture -UserPrompt "POST /api/orders returns 500 when discountCode is empty string instead of optional"
    $f7After = Get-DirectoryFingerprint $nodeFixture
    Assert-Condition "Scenario 7" "Small bug fix produces focused QUICK plan without full architecture regeneration" (
        $s7.Intent -eq "BUG_FIX" -and
        $s7.OutputMode -eq "QUICK" -and
        ($s7.BlueprintSections -contains "Focused Bug-Fix Plan") -and
        ($s7.BlueprintMarkdown -match "Root Cause Investigation Strategy") -and
        ($s7.BlueprintMarkdown -match "Regression Test Requirements") -and
        ($null -eq $s7.DatabaseBlueprint) -and
        $s7.BlueprintLineCount -le 12 -and
        (Test-MasterPromptSelfContained $s7.MasterPromptMarkdown) -and
        $f7Before -eq $f7After
    ) "Mode=$($s7.OutputMode), Lines=$($s7.BlueprintLineCount)"

    # Scenario 8: Existing application requiring refactoring
    $f8Before = Get-DirectoryFingerprint $blazorFixture
    $s8 = & $BlueprintScript -WorkspacePath $blazorFixture -UserPrompt "Refactor ProductService because query filtering and price calculation are tangled together; keep existing UI behavior unchanged"
    $f8After = Get-DirectoryFingerprint $blazorFixture
    Assert-Condition "Scenario 8" "Refactoring defines limitations, target design, unchanged invariants & sequence" (
        $s8.Intent -eq "REFACTORING" -and
        $s8.ArchitecturePreserved -and
        ($s8.BlueprintMarkdown -match "Current Design Limitations") -and
        ($s8.BlueprintMarkdown -match "Unchanged Invariants") -and
        ($s8.BlueprintMarkdown -match "Refactoring Boundaries & Sequence") -and
        $s8.ValidationPassed -and
        (Test-MasterPromptSelfContained $s8.MasterPromptMarkdown) -and
        $f8Before -eq $f8After
    ) "Mode=$($s8.OutputMode)"

    # Scenario 9: Existing application requiring framework modernization
    $f9Before = Get-DirectoryFingerprint $blazorFixture
    $s9 = & $BlueprintScript -WorkspacePath $blazorFixture -UserPrompt "Upgrade this Blazor application from .NET 8 and SQLite to .NET 10 and PostgreSQL"
    $f9After = Get-DirectoryFingerprint $blazorFixture
    Assert-Condition "Scenario 9" "Modernization defines breaking changes, staged migration, rollback & approval-gated ADR" (
        $s9.Intent -eq "MODERNIZATION" -and
        $s9.DecisionOrigin -eq "Requires User Approval" -and
        $s9.AdrGenerated -and
        ($s9.BlueprintMarkdown -match "Compatibility & Breaking Changes") -and
        ($s9.BlueprintMarkdown -match "Migration Stages & Rollback") -and
        $s9.ValidationPassed -and
        (Test-MasterPromptSelfContained $s9.MasterPromptMarkdown) -and
        $f9Before -eq $f9After
    ) "Origin=$($s9.DecisionOrigin), ADR=$($s9.AdrPath)"

    # Scenario 10: Application with unclear requirements
    $s10 = & $BlueprintScript -WorkspacePath $nodeFixture -UserPrompt "/start-dev fix and improve the orders stuff"
    Assert-Condition "Scenario 10" "Unclear requirements refuse to fabricate blueprint & surface critical unknowns" (
        $s10.Status -eq "PAUSED_UNCLEAR_REQUIREMENTS" -and
        $s10.RecommendedArchitecture -eq "DEFERRED_UNTIL_CLARIFIED" -and
        $s10.UnknownItems.Count -ge 1 -and
        $s10.ClarificationQuestions.Count -ge 1 -and
        $s10.ClarificationQuestions.Count -le 4
    ) "Status=$($s10.Status), Questions=$($s10.ClarificationQuestions.Count)"

    # Scenario 11: Application with restrictive legacy infrastructure
    $f11Before = Get-DirectoryFingerprint $legacyFixture
    $s11 = & $BlueprintScript -WorkspacePath $legacyFixture -UserPrompt "Add hourly anomaly logging batch to this field sync Windows service"
    $f11After = Get-DirectoryFingerprint $legacyFixture
    Assert-Condition "Scenario 11" "Restrictive legacy infrastructure respects air-gapped net48 & DBA-owned SQL constraints" (
        $s11.ArchitecturePreserved -and
        $s11.RecommendedArchitecture -match "net48|Framework 4\.8" -and
        ($s11.BlueprintMarkdown -match "air-gapped") -and
        ($s11.DatabaseBlueprint.MigrationRule -match "Manual DBA-reviewed") -and
        $s11.AdrGenerated -and
        $s11.ValidationPassed -and
        (Test-MasterPromptSelfContained $s11.MasterPromptMarkdown) -and
        $f11Before -eq $f11After
    ) "MigrationRule=$($s11.DatabaseBlueprint.MigrationRule)"

    # Scenario 12: Microservices explicitly requested but not justified
    $s12 = & $BlueprintScript -WorkspacePath $emptyFixture -UserPrompt "Build a small internal expense tracker CRUD app for our 2-person team using microservices"
    Assert-Condition "Scenario 12" "Unjustified microservices request triggers constructive pushback with Decision Matrix & triggers" (
        $s12.PushbackTriggered -and
        $s12.RecommendedArchitecture -eq "SIMPLE_LAYERED" -and
        ($s12.Recommendation7Points.AlternativesConsidered -join " " -match "MICROSERVICES") -and
        ($s12.Recommendation7Points.WhyAlternativesRejected -join " " -match "distributed") -and
        ($s12.Recommendation7Points.FutureEvolutionTriggers.Count -ge 1) -and
        $s12.DecisionMatrix.Count -eq 7 -and
        $s12.AdrGenerated -and
        $s12.ValidationPassed -and
        (Test-MasterPromptSelfContained $s12.MasterPromptMarkdown)
    ) "Pushback=$($s12.PushbackTriggered), Chosen=$($s12.RecommendedArchitecture), ADR=$($s12.AdrPath)"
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
