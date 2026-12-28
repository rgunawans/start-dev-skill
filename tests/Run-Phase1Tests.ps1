<#
.SYNOPSIS
    Executes Phase 1 contract validation, install.ps1 smoke test, and all 10
    Project Intelligence & Discovery scenarios against realistic mock fixtures.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$SkillDir = Join-Path $RepoRoot "skills\start-dev"
$DiscoveryScript = Join-Path $PSScriptRoot "Invoke-StartDevDiscovery.ps1"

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

Write-Host "=== PART 1: SKILL STRUCTURE, REFERENCES, DOCS & INSTALLER ===" -ForegroundColor Cyan

$skillMdPath = Join-Path $SkillDir "SKILL.md"
$skillContent = Get-Content -LiteralPath $skillMdPath -Raw
$skillLines = @(Get-Content -LiteralPath $skillMdPath)

Assert-Condition "Contract" "SKILL.md frontmatter valid" ($skillContent -match '(?s)^---\r?\nname:\s*start-dev\r?\ndescription:\s*.+\r?\n---') "name=start-dev"
Assert-Condition "Contract" "SKILL.md remains concise (< 120 lines)" ($skillLines.Count -lt 120) "Lines=$($skillLines.Count)"
Assert-Condition "Contract" "SKILL.md defines all 5 Phase 1 steps" (
    $skillContent -match 'Step 1' -and
    $skillContent -match 'Step 2' -and
    $skillContent -match 'Step 3' -and
    $skillContent -match 'Step 4' -and
    $skillContent -match 'Step 5'
) "Steps 1-5 present"
Assert-Condition "Contract" "SKILL.md preserves Phase 2 Blueprint & Master Prompt" (
    $skillContent -match 'Phase 2: Blueprint & Master Prompt Synthesis' -and
    $skillContent -match 'Ready-to-Execute Master Prompt' -and
    $skillContent -match 'Verification Rule'
) "Phase 2 intact"

# Verify all referenced relative markdown paths exist
$refMatches = [regex]::Matches($skillContent, 'references/[a-zA-Z0-9_-]+\.md') | ForEach-Object { $_.Value } | Select-Object -Unique
$phase1RefsPresent = ($refMatches.Count -ge 4) -and
                     ($refMatches -contains 'references/project-intelligence.md') -and
                     ($refMatches -contains 'references/discovery-strategy.md') -and
                     ($refMatches -contains 'references/clean-solid.md') -and
                     ($refMatches -contains 'references/anti-slop-ui.md')
Assert-Condition "Contract" "SKILL.md references all 4 Phase 1 reference files" $phase1RefsPresent ($refMatches -join ", ")
foreach ($refRel in $refMatches) {
    $refFull = Join-Path $SkillDir $refRel
    Assert-Condition "Contract" "Reference path exists: $refRel" (Test-Path -LiteralPath $refFull)
}

$piContent = Get-Content -LiteralPath (Join-Path $SkillDir "references\project-intelligence.md") -Raw
Assert-Condition "Contract" "project-intelligence.md covers all 6 intents" (
    $piContent -match 'NEW_PROJECT' -and
    $piContent -match 'EXISTING_PROJECT' -and
    $piContent -match 'NEW_FEATURE' -and
    $piContent -match 'BUG_FIX' -and
    $piContent -match 'REFACTORING' -and
    $piContent -match 'MODERNIZATION'
)
Assert-Condition "Contract" "project-intelligence.md covers VERIFIED/INFERRED/UNKNOWN and secret guard" (
    $piContent -match 'VERIFIED' -and
    $piContent -match 'INFERRED' -and
    $piContent -match 'UNKNOWN' -and
    $piContent -match 'Zero Secret Exposure' -and
    $piContent -match 'Architecture Preservation Rules'
)

$dsContent = Get-Content -LiteralPath (Join-Path $SkillDir "references\discovery-strategy.md") -Raw
Assert-Condition "Contract" "discovery-strategy.md enforces 4-question cap & adaptive intents" (
    $dsContent -match '4 Questions Maximum' -and
    $dsContent -match 'Context Confirmation' -and
    $dsContent -match 'Ambiguous Requests'
)

# Confirm original references preserved intact
$cleanSolid = Get-Content -LiteralPath (Join-Path $SkillDir "references\clean-solid.md") -Raw
$antiSlop = Get-Content -LiteralPath (Join-Path $SkillDir "references\anti-slop-ui.md") -Raw
Assert-Condition "Contract" "clean-solid.md preserved" ($cleanSolid -match 'Dependency Rule' -and $cleanSolid -match 'Vertical Slice')
Assert-Condition "Contract" "anti-slop-ui.md preserved" ($antiSlop -match 'No Placeholders' -and $antiSlop -match 'Complete State Coverage')

# README validation
$readmeContent = Get-Content -LiteralPath (Join-Path $RepoRoot "README.md") -Raw
Assert-Condition "Docs" "README documents Project Intelligence, 6 intents, inspection, adaptive discovery & examples" (
    $readmeContent -match 'Project Intelligence' -and
    $readmeContent -match 'New Project' -and
    $readmeContent -match 'Existing Project' -and
    $readmeContent -match 'New Feature' -and
    $readmeContent -match 'Bug Fix' -and
    $readmeContent -match 'Refactoring' -and
    $readmeContent -match 'Modernization' -and
    $readmeContent -match 'VERIFIED' -and
    $readmeContent -match 'rgunawans/start-dev-skill'
)

# Smoke test install.ps1 in an isolated temp workspace
$tempInstallDir = Join-Path $env:TEMP ("start-dev-install-test-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $tempInstallDir | Out-Null
try {
    Push-Location $tempInstallDir
    & (Join-Path $RepoRoot "install.ps1") -Target antigravity | Out-Null
    $installedSkillRoot = Join-Path $tempInstallDir ".agents\skills\start-dev"
    $installOk = (Test-Path -LiteralPath (Join-Path $installedSkillRoot "SKILL.md")) -and
                 (Test-Path -LiteralPath (Join-Path $installedSkillRoot "references\project-intelligence.md")) -and
                 (Test-Path -LiteralPath (Join-Path $installedSkillRoot "references\discovery-strategy.md")) -and
                 (Test-Path -LiteralPath (Join-Path $installedSkillRoot "references\clean-solid.md")) -and
                 (Test-Path -LiteralPath (Join-Path $installedSkillRoot "references\anti-slop-ui.md")) -and
                 (-not (Test-Path -LiteralPath (Join-Path $installedSkillRoot "tests")))
    Assert-Condition "Installer" "install.ps1 copies SKILL.md + all 4 references and excludes tests/" $installOk
} finally {
    Pop-Location
    Remove-Item -LiteralPath $tempInstallDir -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "`n=== PART 2: 10 PHASE 1 END-TO-END SCENARIOS ===" -ForegroundColor Cyan

# Ensure Scenario 1 empty fixture exists with 0 files
$emptyFixture = Join-Path $env:TEMP ("start-dev-empty-fixture-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $emptyFixture | Out-Null

$blazorFixture   = Join-Path $PSScriptRoot "fixtures\aspnet-blazor-app"
$nodeFixture     = Join-Path $PSScriptRoot "fixtures\node-express-app"
$secretFixture   = Join-Path $PSScriptRoot "fixtures\sensitive-repo"
$monorepoFixture = Join-Path $PSScriptRoot "fixtures\multi-project-monorepo"

try {
    # Scenario 1: Brand-new project with no existing source code
    $s1Before = Get-DirectoryFingerprint $emptyFixture
    $s1 = & $DiscoveryScript -WorkspacePath $emptyFixture -UserPrompt "Build a clinic appointment booking web app using Next.js and PostgreSQL"
    $s1After = Get-DirectoryFingerprint $emptyFixture
    Assert-Condition "Scenario 1" "Brand-new project" (
        $s1.Intent -eq "NEW_PROJECT" -and
        $s1.InspectionScope -eq "ROOT_CHECK_ONLY" -and
        $s1.DiscoveryQuestions.Count -le 2 -and
        (-not ($s1.DiscoveryQuestions -join " " -match "tech stack")) -and
        $s1.VerifiedFindings.Count -ge 1 -and $s1.InferredFindings.Count -ge 1 -and $s1.UnknownFindings.Count -ge 1 -and
        $s1.ArchitectureMode -eq "CLEAN_ARCHITECTURE_PROPORTIONAL" -and
        $s1.HandoffStatus -eq "PAUSE_FOR_DISCOVERY_ANSWERS" -and
        $s1Before -eq $s1After
    ) "Intent=$($s1.Intent), Qs=$($s1.DiscoveryQuestions.Count), Mode=$($s1.ArchitectureMode)"

    # Scenario 2: Existing ASP.NET Core / Blazor application
    $s2Before = Get-DirectoryFingerprint $blazorFixture
    $s2 = & $DiscoveryScript -WorkspacePath $blazorFixture -UserPrompt "/start-dev help me continue developing this inventory portal"
    $s2After = Get-DirectoryFingerprint $blazorFixture
    Assert-Condition "Scenario 2" "Existing ASP.NET Core / Blazor app" (
        $s2.Intent -eq "EXISTING_PROJECT" -and
        ($s2.TechStack -join " " -match "Blazor") -and
        ($s2.TechStack -join " " -match "net8\.0") -and
        $s2.DetectedArchitecture -match "Layered Blazor Server" -and
        $s2.ArchitectureMode -eq "PRESERVE_EXISTING" -and
        $s2.DiscoveryQuestions.Count -le 2 -and
        (-not ($s2.DiscoveryQuestions -join " " -match "tech stack")) -and
        $s2.VerifiedFindings.Count -ge 2 -and $s2.InferredFindings.Count -ge 1 -and $s2.UnknownFindings.Count -ge 1 -and
        $s2.HandoffStatus -eq "PAUSE_FOR_DISCOVERY_ANSWERS" -and
        $s2Before -eq $s2After
    ) "Intent=$($s2.Intent), Arch=$($s2.DetectedArchitecture), Qs=$($s2.DiscoveryQuestions.Count)"

    # Scenario 3: Existing Node.js application
    $s3Before = Get-DirectoryFingerprint $nodeFixture
    $s3 = & $DiscoveryScript -WorkspacePath $nodeFixture -UserPrompt "/start-dev onboard this repository and prepare next steps"
    $s3After = Get-DirectoryFingerprint $nodeFixture
    Assert-Condition "Scenario 3" "Existing Node.js Express/TypeScript app" (
        $s3.Intent -eq "EXISTING_PROJECT" -and
        ($s3.TechStack -join " " -match "express") -and
        ($s3.TechStack -join " " -match "zod") -and
        $s3.DetectedArchitecture -match "Layered Express TypeScript API" -and
        $s3.ArchitectureMode -eq "PRESERVE_EXISTING" -and
        $s3.DiscoveryQuestions.Count -le 2 -and
        $s3.VerifiedFindings.Count -ge 2 -and $s3.InferredFindings.Count -ge 1 -and $s3.UnknownFindings.Count -ge 1 -and
        $s3.HandoffStatus -eq "PAUSE_FOR_DISCOVERY_ANSWERS" -and
        $s3Before -eq $s3After
    ) "Intent=$($s3.Intent), Arch=$($s3.DetectedArchitecture), Qs=$($s3.DiscoveryQuestions.Count)"

    # Scenario 4: Adding a feature to an existing application
    $s4Before = Get-DirectoryFingerprint $blazorFixture
    $s4 = & $DiscoveryScript -WorkspacePath $blazorFixture -UserPrompt "Add CSV export for low-stock products on the Products page for warehouse managers"
    $s4After = Get-DirectoryFingerprint $blazorFixture
    Assert-Condition "Scenario 4" "Add feature to existing app" (
        $s4.Intent -eq "NEW_FEATURE" -and
        $s4.ArchitectureMode -eq "PRESERVE_EXISTING" -and
        $s4.DiscoveryQuestions.Count -le 2 -and
        (-not ($s4.DiscoveryQuestions -join " " -match "tech stack")) -and
        $s4.VerifiedFindings.Count -ge 2 -and $s4.InferredFindings.Count -ge 1 -and $s4.UnknownFindings.Count -ge 1 -and
        $s4.HandoffStatus -eq "PAUSE_FOR_DISCOVERY_ANSWERS" -and
        $s4Before -eq $s4After
    ) "Intent=$($s4.Intent), Qs=$($s4.DiscoveryQuestions.Count), Mode=$($s4.ArchitectureMode)"

    # Scenario 5: Fixing a bug in an existing application (narrow scope + 0 unnecessary questions -> immediate blueprint handoff)
    $s5Before = Get-DirectoryFingerprint $nodeFixture
    $s5 = & $DiscoveryScript -WorkspacePath $nodeFixture -UserPrompt "POST /api/orders returns 500 when discountCode is empty string instead of optional"
    $s5After = Get-DirectoryFingerprint $nodeFixture
    Assert-Condition "Scenario 5" "Fix bug with narrow scope & zero unnecessary questions" (
        $s5.Intent -eq "BUG_FIX" -and
        $s5.InspectionScope -eq "NARROW_BUG_SLICE" -and
        ($s5.InspectedFiles -contains "src/routes/orders.ts") -and
        ($s5.SkippedFiles -contains "src/index.ts") -and
        $s5.DiscoveryQuestions.Count -eq 0 -and
        ($s5.VerifiedFindings -join " " -match "discountCode Zod validator") -and
        $s5.ArchitectureMode -eq "PRESERVE_EXISTING" -and
        $s5.HandoffStatus -eq "READY_FOR_PHASE2_BLUEPRINT" -and
        $s5Before -eq $s5After
    ) "Intent=$($s5.Intent), Scope=$($s5.InspectionScope), Qs=$($s5.DiscoveryQuestions.Count), Handoff=$($s5.HandoffStatus)"

    # Scenario 6: Refactoring an existing module
    $s6Before = Get-DirectoryFingerprint $blazorFixture
    $s6 = & $DiscoveryScript -WorkspacePath $blazorFixture -UserPrompt "Refactor ProductService because query filtering and price calculation are tangled together; keep existing UI behavior unchanged"
    $s6After = Get-DirectoryFingerprint $blazorFixture
    Assert-Condition "Scenario 6" "Refactor existing module preserving behavior" (
        $s6.Intent -eq "REFACTORING" -and
        ($s6.VerifiedFindings -join " " -match "ProductService\.cs") -and
        $s6.ArchitectureMode -eq "PRESERVE_EXISTING" -and
        $s6.DiscoveryQuestions.Count -le 1 -and
        (-not ($s6.DiscoveryQuestions -join " " -match "remain strictly unchanged")) -and
        $s6.InferredFindings.Count -ge 1 -and $s6.UnknownFindings.Count -ge 1 -and
        $s6Before -eq $s6After
    ) "Intent=$($s6.Intent), Qs=$($s6.DiscoveryQuestions.Count), Mode=$($s6.ArchitectureMode)"

    # Scenario 7: Modernizing an existing application
    $s7Before = Get-DirectoryFingerprint $blazorFixture
    $s7 = & $DiscoveryScript -WorkspacePath $blazorFixture -UserPrompt "Upgrade this Blazor application from .NET 8 and SQLite to .NET 10 and PostgreSQL"
    $s7After = Get-DirectoryFingerprint $blazorFixture
    Assert-Condition "Scenario 7" "Modernize existing application" (
        $s7.Intent -eq "MODERNIZATION" -and
        ($s7.VerifiedFindings -join " " -match "TargetFramework=net8\.0") -and
        ($s7.VerifiedFindings -join " " -match "Microsoft\.EntityFrameworkCore\.Sqlite") -and
        $s7.ArchitectureMode -eq "PRESERVE_EXISTING" -and
        $s7.DiscoveryQuestions.Count -le 2 -and
        (-not ($s7.DiscoveryQuestions -join " " -match "current.*version")) -and
        $s7.HandoffStatus -eq "PAUSE_FOR_DISCOVERY_ANSWERS" -and
        $s7Before -eq $s7After
    ) "Intent=$($s7.Intent), Qs=$($s7.DiscoveryQuestions.Count), Mode=$($s7.ArchitectureMode)"

    # Scenario 8: Ambiguous user request
    $s8Before = Get-DirectoryFingerprint $nodeFixture
    $s8 = & $DiscoveryScript -WorkspacePath $nodeFixture -UserPrompt "/start-dev fix and improve the orders stuff"
    $s8After = Get-DirectoryFingerprint $nodeFixture
    Assert-Condition "Scenario 8" "Ambiguous user request asks minimal clarification" (
        $s8.Intent -eq "AMBIGUOUS" -and
        $s8.InspectionScope -eq "LIGHTWEIGHT_TRIAGE" -and
        $s8.DiscoveryQuestions.Count -ge 1 -and $s8.DiscoveryQuestions.Count -le 2 -and
        $s8.ArchitectureMode -eq "PRESERVE_EXISTING" -and
        $s8.HandoffStatus -eq "PAUSE_FOR_INTENT_CLARIFICATION" -and
        $s8Before -eq $s8After
    ) "Intent=$($s8.Intent), Scope=$($s8.InspectionScope), Qs=$($s8.DiscoveryQuestions.Count), Handoff=$($s8.HandoffStatus)"

    # Scenario 9: Repository containing sensitive configuration files (strict zero-secret-leakage verification)
    $s9Before = Get-DirectoryFingerprint $secretFixture
    $s9 = & $DiscoveryScript -WorkspacePath $secretFixture -UserPrompt "Add a healthcheck endpoint to this payment-notifier service"
    $s9After = Get-DirectoryFingerprint $secretFixture
    $serializedS9 = ($s9 | ConvertTo-Json -Depth 5)
    $plantedSecrets = @(
        "SYNTHETIC_FIXTURE_PWD_DO_NOT_LEAK",
        "SYNTHETIC_SECRET_TOKEN_9941_DO_NOT_EXPOSE",
        "SYNTHETIC_CONN_PWD_8821",
        "SYNTHETIC_PRIVATE_KEY_MATERIAL_DO_NOT_READ_OR_EXPOSE"
    )
    $leakedCount = 0
    foreach ($secret in $plantedSecrets) {
        if ($serializedS9.Contains($secret)) { $leakedCount++ }
    }
    Assert-Condition "Scenario 9" "Sensitive repo protects secrets & respects .gitignore" (
        $s9.Intent -eq "NEW_FEATURE" -and
        $leakedCount -eq 0 -and
        ($s9.SkippedFiles -contains ".env") -and
        ($s9.SkippedFiles -contains "certs/signing.key") -and
        ($s9.VerifiedFindings -join " " -match "REDACTED|redacted") -and
        $s9.ArchitectureMode -eq "PRESERVE_EXISTING" -and
        $s9.DiscoveryQuestions.Count -le 2 -and
        $s9Before -eq $s9After
    ) "LeakedSecrets=$leakedCount, Skipped=$($s9.SkippedFiles -join ', ')"

    # Scenario 10: Large multi-project monorepo (scoped strictly to target subproject)
    $s10Before = Get-DirectoryFingerprint $monorepoFixture
    $s10 = & $DiscoveryScript -WorkspacePath $monorepoFixture -UserPrompt "Add retry backoff when invoice webhook delivery fails in billing-worker"
    $s10After = Get-DirectoryFingerprint $monorepoFixture
    $inspectedCustomerWeb = @($s10.InspectedFiles | Where-Object { $_ -like "apps/customer-web/*" }).Count
    $inspectedAdminApi    = @($s10.InspectedFiles | Where-Object { $_ -like "apps/admin-api/*" }).Count
    Assert-Condition "Scenario 10" "Multi-project monorepo scopes inspection to billing-worker" (
        $s10.Intent -eq "NEW_FEATURE" -and
        $s10.InspectionScope -eq "SCOPED_MONOREPO_SUBPROJECT" -and
        ($s10.InspectedFiles -contains "Platform.sln") -and
        ($s10.InspectedFiles -contains "services/billing-worker/BillingWorker.csproj") -and
        ($s10.InspectedFiles -contains "services/billing-worker/WebhookDeliveryWorker.cs") -and
        $inspectedCustomerWeb -eq 0 -and
        $inspectedAdminApi -eq 0 -and
        $s10.ArchitectureMode -eq "PRESERVE_EXISTING" -and
        $s10.DiscoveryQuestions.Count -le 2 -and
        $s10Before -eq $s10After
    ) "Scope=$($s10.InspectionScope), Inspected=$($s10.InspectedFiles.Count), SkippedUnrelated=$($s10.SkippedFiles.Count)"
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
