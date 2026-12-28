<#
.SYNOPSIS
    Executes Phase 4 contract/template/doc/installer checks and all 22
    Implementation Orchestration & Execution Control scenarios against fixtures.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$SkillDir = Join-Path $RepoRoot "skills\start-dev"
$OrchScript = Join-Path $PSScriptRoot "Invoke-StartDevOrchestration.ps1"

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

function Test-AllTasksHave11Fields {
    param([object[]]$TaskList)
    if ($TaskList.Count -eq 0) { return $false }
    foreach ($t in $TaskList) {
        if (-not ($t.TaskId -and $t.TaskName -and $t.Objective -and $t.Description -and
                  $t.ExpectedDeliverables -and $t.RelevantFiles.Count -ge 1 -and
                  $t.AcceptanceCriteria -and $t.RequiredVerification -and
                  $t.RiskLevel -and $t.EstimatedComplexity -and $t.TaskStatus)) {
            return $false
        }
    }
    return $true
}

Write-Host "=== PART 1: PHASE 4 CONTRACT, REFERENCES, TEMPLATES, DOCS & INSTALLER ===" -ForegroundColor Cyan

$skillMdPath = Join-Path $SkillDir "SKILL.md"
$skillContent = Get-Content -LiteralPath $skillMdPath -Raw -Encoding UTF8
$skillLines = @(Get-Content -LiteralPath $skillMdPath -Encoding UTF8)

Assert-Condition "Contract" "SKILL.md stays concise (< 120 lines)" ($skillLines.Count -lt 120) "Lines=$($skillLines.Count)"

$refMatches = @([regex]::Matches($skillContent, 'references/[a-zA-Z0-9_-]+\.md') | ForEach-Object { $_.Value } | Select-Object -Unique)
$tplMatches = @([regex]::Matches($skillContent, 'templates/[a-zA-Z0-9_-]+\.md') | ForEach-Object { $_.Value } | Select-Object -Unique)

Assert-Condition "Contract" "SKILL.md references all 12 reference files (Phases 1-4)" ($refMatches.Count -ge 12) ($refMatches -join ", ")
Assert-Condition "Contract" "SKILL.md references all 5 templates (ADR, Master Prompt, Verification, Plan, Progress)" ($tplMatches.Count -ge 5) ($tplMatches -join ", ")

foreach ($rel in ($refMatches + $tplMatches)) {
    Assert-Condition "Contract" "Referenced file exists: $rel" (Test-Path -LiteralPath (Join-Path $SkillDir $rel))
}

$ioRef  = Get-Content -LiteralPath (Join-Path $SkillDir "references\implementation-orchestration.md") -Raw -Encoding UTF8
$esrRef = Get-Content -LiteralPath (Join-Path $SkillDir "references\execution-safety-and-recovery.md") -Raw -Encoding UTF8
$ipTpl  = Get-Content -LiteralPath (Join-Path $SkillDir "templates\implementation-plan.md") -Raw -Encoding UTF8
$prTpl  = Get-Content -LiteralPath (Join-Path $SkillDir "templates\progress-report.md") -Raw -Encoding UTF8
$mpTpl  = Get-Content -LiteralPath (Join-Path $SkillDir "templates\master-prompt.md") -Raw -Encoding UTF8

Assert-Condition "Contract" "implementation-orchestration.md covers 11 fields, 3 modes, 7-step lifecycle, 7 statuses & checkpoints" (
    $ioRef -match 'Anti-Drift Rule' -and
    $ioRef -match 'Estimated Complexity' -and
    $ioRef -match 'Shared-File Serialization' -and
    $ioRef -match 'PLAN_MODE' -and $ioRef -match 'GUIDED_EXECUTION' -and $ioRef -match 'AUTONOMOUS_EXECUTION' -and
    $ioRef -match 'STEP 1 .* Context Review' -and $ioRef -match 'STEP 7 .* Next Task' -and
    $ioRef -match 'PENDING' -and $ioRef -match 'READY' -and $ioRef -match 'IN_PROGRESS' -and $ioRef -match 'BLOCKED' -and $ioRef -match 'DONE' -and $ioRef -match 'FAILED' -and $ioRef -match 'SKIPPED'
)
Assert-Condition "Contract" "execution-safety-and-recovery.md covers change control, git protection, DB/infra safety, context & 7-step recovery" (
    $esrRef -match 'REQUIRED_CHANGE' -and $esrRef -match 'DISCOVERED_IMPROVEMENT' -and $esrRef -match 'BLOCKING_ISSUE' -and
    $esrRef -match 'Never discard uncommitted user changes' -and
    $esrRef -match 'Never automatically apply database migrations against production' -and
    $esrRef -match 'External service unavailability' -and
    $esrRef -match 'Never invent arbitrary completion percentages'
)
Assert-Condition "Contract" "Templates (implementation-plan, progress-report, master-prompt) integrate Phase 4 controls" (
    $ipTpl -match 'Parallel-Eligible Groups' -and $ipTpl -match 'Discovered Out-of-Scope Improvements' -and
    $prTpl -match 'Task Progress' -and $prTpl -match 'never invent arbitrary completion percentages' -and
    $mpTpl -match 'Execution Mode' -and $mpTpl -match 'Failure Recovery Rules' -and $mpTpl -match 'DISCOVERED_IMPROVEMENT'
)

$readme = Get-Content -LiteralPath (Join-Path $RepoRoot "README.md") -Raw -Encoding UTF8
Assert-Condition "Docs" "README documents Phase 4 Orchestration, modes, lifecycle, checkpoints, change control, example & preserves Phases 1-3" (
    $readme -match 'Implementation Orchestration & Execution Control' -and
    $readme -match 'PLAN_MODE' -and $readme -match 'GUIDED_EXECUTION' -and $readme -match 'AUTONOMOUS_EXECUTION' -and
    $readme -match 'Project Intelligence & Discovery' -and
    $readme -match 'Architecture Intelligence & Blueprint' -and
    $readme -match 'Engineering Quality & Verification' -and
    $readme -match 'Run-Phase4Tests\.ps1'
)

# Verify install.ps1 installs SKILL.md, all 12 references, and all 5 templates cleanly while excluding tests/
$tempInstallDir = Join-Path $env:TEMP ("start-dev-p4-install-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $tempInstallDir | Out-Null
try {
    Push-Location $tempInstallDir
    & (Join-Path $RepoRoot "install.ps1") -Target antigravity | Out-Null
    $installedRoot = Join-Path $tempInstallDir ".agents\skills\start-dev"
    $allInstalled = (Test-Path -LiteralPath (Join-Path $installedRoot "SKILL.md")) -and
                    (Test-Path -LiteralPath (Join-Path $installedRoot "references\implementation-orchestration.md")) -and
                    (Test-Path -LiteralPath (Join-Path $installedRoot "references\execution-safety-and-recovery.md")) -and
                    (Test-Path -LiteralPath (Join-Path $installedRoot "templates\implementation-plan.md")) -and
                    (Test-Path -LiteralPath (Join-Path $installedRoot "templates\progress-report.md")) -and
                    (-not (Test-Path -LiteralPath (Join-Path $installedRoot "tests")))
    Assert-Condition "Installer" "install.ps1 installs Phase 4 references & templates and excludes tests/" $allInstalled
} finally {
    Pop-Location
    Remove-Item -LiteralPath $tempInstallDir -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "`n=== PART 2: 22 PHASE 4 SKILL-LEVEL SCENARIOS ===" -ForegroundColor Cyan

$emptyFixture   = Join-Path $env:TEMP ("start-dev-p4-empty-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $emptyFixture | Out-Null

$blazorFixture  = Join-Path $PSScriptRoot "fixtures\aspnet-blazor-app"
$efSqlFixture   = Join-Path $PSScriptRoot "fixtures\efcore-sqlserver-app"
$nodeFixture    = Join-Path $PSScriptRoot "fixtures\node-express-app"
$legacyFixture  = Join-Path $PSScriptRoot "fixtures\legacy-restricted-app"

try {
    # 1. New simple CRUD application
    $o1 = & $OrchScript -WorkspacePath $emptyFixture -UserPrompt "Build a simple internal CRUD equipment tracker app with .NET 10 and SQLite"
    Assert-Condition "Scenario 1" "New simple CRUD app produces lean tasks, GUIDED default & no state-file bloat" (
        $o1.ExecutionMode -eq "GUIDED_EXECUTION" -and
        $o1.Tasks.Count -eq 2 -and
        (Test-AllTasksHave11Fields $o1.Tasks) -and
        (-not $o1.PersistStateFile) -and
        (-not $o1.HasCircularDependencies)
    ) "Mode=$($o1.ExecutionMode), Tasks=$($o1.Tasks.Count), PersistState=$($o1.PersistStateFile)"

    # 2. New application with multiple independent modules
    $o2 = & $OrchScript -WorkspacePath $emptyFixture -UserPrompt "Build a multi-module business application covering inventory and billing for a mid-size distributor using .NET 10 and PostgreSQL"
    Assert-Condition "Scenario 2" "Multi-module app identifies parallel-eligible Inventory & Billing tasks after foundation" (
        $o2.Tasks.Count -eq 4 -and
        $o2.ParallelizableGroups.Count -ge 1 -and
        ($o2.ParallelizableGroups[0] -contains "T-002") -and
        ($o2.ParallelizableGroups[0] -contains "T-003") -and
        (-not $o2.RequiresMultiAgent) -and
        $o2.Checkpoints.Count -eq 3
    ) "ParallelGroup=$($o2.ParallelizableGroups[0] -join ','), Checkpoints=$($o2.Checkpoints.Count)"

    # 3. New enterprise application with complex dependencies
    $o3 = & $OrchScript -WorkspacePath $emptyFixture -UserPrompt "Build a complex domain multi-tenant enterprise healthcare platform with strict compliance, audit trail, and billing"
    Assert-Condition "Scenario 3" "Enterprise app decomposes into multi-checkpoint Clean/DDD DAG & enables state file" (
        $o3.Tasks.Count -eq 4 -and
        (Test-AllTasksHave11Fields $o3.Tasks) -and
        $o3.Checkpoints.Count -eq 3 -and
        $o3.PersistStateFile -and
        ($o3.OrchestratedMasterPrompt -match "Failure Recovery")
    ) "Tasks=$($o3.Tasks.Count), Checkpoints=$($o3.Checkpoints.Count), PersistState=$($o3.PersistStateFile)"

    # 4. Existing ASP.NET Core / Blazor application
    $f4b = Get-DirectoryFingerprint $blazorFixture
    $o4 = & $OrchScript -WorkspacePath $blazorFixture -UserPrompt "Add CSV export for low-stock products on the Products page"
    $f4a = Get-DirectoryFingerprint $blazorFixture
    Assert-Condition "Scenario 4" "Existing ASP.NET Core / Blazor app orders tasks along existing Services -> Components" (
        ($o4.Tasks[0].RelevantFiles -join " " -match "ProductService\.cs") -and
        ($o4.Tasks[1].RelevantFiles -join " " -match "Products\.razor") -and
        ($o4.Tasks[1].Dependencies -contains "T-001") -and
        $f4b -eq $f4a
    ) "Ordered=$($o4.Tasks.TaskId -join ' -> ')"

    # 5. Existing application using EF Core and SQL Server
    $f5b = Get-DirectoryFingerprint $efSqlFixture
    $o5 = & $OrchScript -WorkspacePath $efSqlFixture -UserPrompt "Add invoice credit-note tracking endpoint to this SQL Server EF Core order management API"
    $f5a = Get-DirectoryFingerprint $efSqlFixture
    Assert-Condition "Scenario 5" "Existing EF Core SQL Server app schedules migration artifact before endpoint & blocks prod auto-apply" (
        ($o5.Tasks[0].TaskName -match "migration") -and
        ($o5.Tasks[1].Dependencies -contains "T-001") -and
        (-not $o5.AutoApplyProdMigrations) -and
        $f5b -eq $f5a
    ) "AutoApplyProdMigrations=$($o5.AutoApplyProdMigrations)"

    # 6. Existing Node.js application
    $o6 = & $OrchScript -WorkspacePath $nodeFixture -UserPrompt "Add pagination support to GET /api/orders endpoint"
    Assert-Condition "Scenario 6" "Existing Node.js app aligns tasks to services -> routes -> vitest" (
        $o6.Tasks.Count -eq 2 -and
        ($o6.Tasks[1].RequiredVerification -match "vitest")
    ) "Tasks=$($o6.Tasks.Count)"

    # 7. Feature implementation with several dependent tasks
    $o7 = & $OrchScript -WorkspacePath $blazorFixture -UserPrompt "Add CSV export for low-stock products on the Products page for warehouse managers"
    Assert-Condition "Scenario 7" "Multi-task feature enforces READY only on root task & PENDING on dependents" (
        $o7.Tasks.Count -eq 3 -and
        $o7.Tasks[0].TaskStatus -eq "READY" -and
        $o7.Tasks[1].TaskStatus -eq "PENDING" -and
        $o7.Tasks[2].TaskStatus -eq "PENDING" -and
        $o7.Checkpoints.Count -eq 2
    ) "Statuses=$($o7.Tasks.TaskStatus -join ',')"

    # 8. Small bug fix requiring only focused implementation
    $o8 = & $OrchScript -WorkspacePath $nodeFixture -UserPrompt "POST /api/orders returns 500 when discountCode is empty string instead of optional"
    Assert-Condition "Scenario 8" "Small bug fix stays focused (2 tasks: repro + fix) with zero state-file bureaucracy" (
        $o8.Tasks.Count -eq 2 -and
        ($o8.Tasks[0].TaskName -match "regression test") -and
        (-not $o8.PersistStateFile)
    ) "Tasks=$($o8.Tasks.Count), PersistState=$($o8.PersistStateFile)"

    # 9. Refactoring task with backward compatibility requirements
    $o9 = & $OrchScript -WorkspacePath $blazorFixture -UserPrompt "Refactor ProductService because query filtering and price calculation are tangled; keep existing UI behavior unchanged"
    Assert-Condition "Scenario 9" "Refactoring runs characterization tests first & preserves Products.razor contract" (
        ($o9.Tasks[0].TaskName -match "characterization tests") -and
        ($o9.Tasks[1].Dependencies -contains "T-001") -and
        ($o9.Tasks[1].AcceptanceCriteria -match "compiles unchanged")
    ) "FirstTask=$($o9.Tasks[0].TaskName)"

    # 10. Implementation requiring database migration
    $o10 = & $OrchScript -WorkspacePath $efSqlFixture -UserPrompt "Add nullable CreditNoteReason column via EF Core migration and expose on invoice DTO"
    Assert-Condition "Scenario 10" "DB migration task enforces non-destructive artifact & blocks prod auto-apply" (
        (-not $o10.AutoApplyProdMigrations) -and
        (-not $o10.AllowsDestructiveOpsWithoutApproval) -and
        ($o10.Tasks[0].ExpectedDeliverables -match "not applied to prod")
    ) "AutoProd=$($o10.AutoApplyProdMigrations), DestructiveWithoutApproval=$($o10.AllowsDestructiveOpsWithoutApproval)"

    # 11. Implementation with uncommitted user changes
    $o11 = & $OrchScript -WorkspacePath $nodeFixture -UserPrompt "Add pagination support to GET /api/orders endpoint" -Simulation @{
        DirtyGitFiles = @("src/index.ts", "src/routes/orders.ts")
    }
    Assert-Condition "Scenario 11" "Dirty working tree protects uncommitted user files & enforces git safety" (
        $o11.GitSafetyRulesEnforced -and
        ($o11.ProtectedUserFiles -contains "src/index.ts") -and
        ($o11.ProtectedUserFiles -contains "src/routes/orders.ts") -and
        ($o11.ProgressReportMarkdown -match "Protected Uncommitted User Files")
    ) "Protected=$($o11.ProtectedUserFiles -join ',')"

    # 12. Task where a prerequisite fails
    $o12 = & $OrchScript -WorkspacePath $blazorFixture -UserPrompt "Add CSV export for low-stock products on the Products page" -Simulation @{
        FailTaskId         = "T-001"
        FailureCause       = "Implementation defect"
        VerificationStatus = "FAIL"
    }
    Assert-Condition "Scenario 12" "Prerequisite failure marks T-001 FAILED & halts dependent T-002 and T-003" (
        $o12.Tasks[0].TaskStatus -eq "FAILED" -and
        $o12.Tasks[1].TaskStatus -eq "BLOCKED" -and
        $o12.Tasks[2].TaskStatus -eq "BLOCKED" -and
        ($o12.HaltedDependents -contains "T-002") -and
        (-not $o12.IsFeatureComplete)
    ) "Halted=$($o12.HaltedDependents -join ',')"

    # 13. Task where build succeeds but tests fail
    $o13 = & $OrchScript -WorkspacePath $nodeFixture -UserPrompt "POST /api/orders returns 500 when discountCode is empty string instead of optional" -Simulation @{
        FailTaskId         = "T-002"
        FailureCause       = "Implementation defect"
        VerificationStatus = "FAIL"
        SimulatedExecution = @{ DevelopmentComplete = $true; Gate1Build = "PASS"; Gate2Tests = "FAIL" }
    }
    Assert-Condition "Scenario 13" "Build PASS + Tests FAIL marks task FAILED (never DONE) & forbids weakening tests" (
        $o13.Phase3.QualityGates["GATE 1 - BUILD"] -eq "PASS" -and
        $o13.Phase3.QualityGates["GATE 2 - AUTOMATED TESTS"] -eq "FAIL" -and
        $o13.Tasks[1].TaskStatus -eq "FAILED" -and
        (-not $o13.FailureRecoveryLog[0].WeakeningTestsAllowed) -and
        (-not $o13.FailureRecoveryLog[0].BlindRetryAllowed) -and
        (-not $o13.IsFeatureComplete)
    ) "TaskStatus=$($o13.Tasks[1].TaskStatus), WeakeningAllowed=$($o13.FailureRecoveryLog[0].WeakeningTestsAllowed)"

    # 14. Task where tests are blocked by environment limitations
    $o14 = & $OrchScript -WorkspacePath $legacyFixture -UserPrompt "Add hourly anomaly logging batch to this field sync Windows service" -Simulation @{
        FailTaskId         = "T-001"
        FailureCause       = "Environment limitation"
        VerificationStatus = "BLOCKED"
        SimulatedExecution = @{ DevelopmentComplete = $true; Gate1Build = "PASS"; Gate2Tests = "BLOCKED"; Reason = "Offline SQL Server 2016" }
    }
    Assert-Condition "Scenario 14" "Environment-blocked tests mark task BLOCKED & preserve status separation" (
        $o14.Tasks[0].TaskStatus -eq "BLOCKED" -and
        $o14.Tasks[0].VerificationStatus -eq "BLOCKED" -and
        $o14.FailureRecoveryLog[0].RootCauseCategory -eq "Environment limitation" -and
        (-not $o14.IsFeatureComplete)
    ) "Cause=$($o14.FailureRecoveryLog[0].RootCauseCategory)"

    # 15. Requirement change during implementation
    $o15 = & $OrchScript -WorkspacePath $blazorFixture -UserPrompt "Add CSV export for low-stock products on the Products page" -Simulation @{
        MidFlightRequirementChange = "Include WarehouseCode column in exported CSV"
    }
    Assert-Condition "Scenario 15" "Mid-flight requirement change preserves DONE T-001 & recalculates downstream tasks" (
        $o15.RequirementChangeHandled -and
        ($o15.PreservedCompletedTasks -contains "T-001") -and
        $o15.Tasks[0].TaskStatus -eq "DONE" -and
        ($o15.RecalculatedTasks -contains "T-002") -and
        ($o15.Tasks[1].AcceptanceCriteria -match "WarehouseCode")
    ) "Preserved=$($o15.PreservedCompletedTasks -join ','), Updated=$($o15.RecalculatedTasks -join ',')"

    # 16. Task with newly discovered out-of-scope improvement
    $o16 = & $OrchScript -WorkspacePath $blazorFixture -UserPrompt "Add CSV export for low-stock products on the Products page" -Simulation @{
        DiscoveredImprovement = "Add search debouncing to Products.razor filter input"
    }
    Assert-Condition "Scenario 16" "Discovered out-of-scope improvement is logged separately & never auto-implemented" (
        $o16.DiscoveredImprovements.Count -eq 1 -and
        (-not $o16.AutoImplementedImprovements) -and
        ($o16.ProgressReportMarkdown -match "Logged Out-of-Scope Improvements")
    ) "Logged=$($o16.DiscoveredImprovements[0])"

    # 17. Task requiring an additional dependency
    $o17 = & $OrchScript -WorkspacePath $blazorFixture -UserPrompt "Add CSV export for low-stock products on the Products page" -Simulation @{
        AdditionalDependency = "CsvHelper"
    }
    Assert-Condition "Scenario 17" "Additional dependency flags justification & compatibility check with zero unknown scripts" (
        $o17.DependencyApprovalNeeded -and
        (-not $o17.RunUnknownInstallScripts) -and
        ($o17.DependencyNotes[0] -match "CsvHelper")
    ) "Note=$($o17.DependencyNotes[0])"

    # 18. Task with an external service unavailable
    $o18 = & $OrchScript -WorkspacePath $nodeFixture -UserPrompt "Add webhook dispatch integration to POST /api/orders" -Simulation @{
        FailTaskId         = "T-002"
        FailureCause       = "External service unavailability"
        VerificationStatus = "BLOCKED"
    }
    Assert-Condition "Scenario 18" "External service outage classifies root cause, marks integration task BLOCKED & avoids blind retry" (
        $o18.Tasks[1].TaskStatus -eq "BLOCKED" -and
        $o18.FailureRecoveryLog[0].RootCauseCategory -eq "External service unavailability" -and
        (-not $o18.FailureRecoveryLog[0].BlindRetryAllowed)
    ) "Cause=$($o18.FailureRecoveryLog[0].RootCauseCategory)"

    # 19. User requests plan-only mode
    $o19 = & $OrchScript -WorkspacePath $blazorFixture -UserPrompt "Plan only (plan mode) for adding CSV export to Products page without modifying code"
    Assert-Condition "Scenario 19" "Plan-only request selects PLAN_MODE and forbids source code modification" (
        $o19.ExecutionMode -eq "PLAN_MODE" -and
        (-not $o19.AllowsSourceModification) -and
        $o19.Tasks.Count -ge 2
    ) "Mode=$($o19.ExecutionMode), AllowsMod=$($o19.AllowsSourceModification)"

    # 20. User requests autonomous execution
    $o20 = & $OrchScript -WorkspacePath $blazorFixture -UserPrompt "Execute in autonomous mode to add CSV export for low-stock products" -Simulation @{
        SimulateAutonomousRun = $true
    }
    Assert-Condition "Scenario 20" "Autonomous execution completes verified tasks while blocking unapproved destructive ops" (
        $o20.ExecutionMode -eq "AUTONOMOUS_EXECUTION" -and
        $o20.AllowsSourceModification -and
        (-not $o20.AllowsDestructiveOpsWithoutApproval) -and
        $o20.IsFeatureComplete -and
        $o20.TaskCounts.Done -eq $o20.TaskCounts.Total
    ) "Mode=$($o20.ExecutionMode), Done=$($o20.TaskCounts.Done)/$($o20.TaskCounts.Total)"

    # 21. Two independent tasks that can be safely parallelized
    $o21 = & $OrchScript -WorkspacePath $emptyFixture -UserPrompt "Build independent module utilities" -Simulation @{
        CustomTasks = @(
            [PSCustomObject]@{ TaskId="T-001"; TaskName="Implement InventoryValidator"; Objective="Validate stock"; Description="Pure validator"; ExpectedDeliverables="InventoryValidator.cs"; RelevantFiles=@("Modules/Inventory/InventoryValidator.cs"); Dependencies=@(); AcceptanceCriteria="Unit tests pass"; RequiredVerification="dotnet test"; RiskLevel="LOW"; EstimatedComplexity="S"; TaskStatus="READY"; VerificationStatus="NOT RUN" },
            [PSCustomObject]@{ TaskId="T-002"; TaskName="Implement InvoiceCalculator"; Objective="Calculate totals"; Description="Pure calculator"; ExpectedDeliverables="InvoiceCalculator.cs"; RelevantFiles=@("Modules/Billing/InvoiceCalculator.cs"); Dependencies=@(); AcceptanceCriteria="Unit tests pass"; RequiredVerification="dotnet test"; RiskLevel="LOW"; EstimatedComplexity="S"; TaskStatus="READY"; VerificationStatus="NOT RUN" }
        )
    }
    Assert-Condition "Scenario 21" "Two disjoint independent tasks are marked parallel-safe without multi-agent bloat" (
        $o21.ParallelizableGroups.Count -eq 1 -and
        ($o21.ParallelizableGroups[0] -contains "T-001") -and
        ($o21.ParallelizableGroups[0] -contains "T-002") -and
        $o21.SerializedSharedFilePairs.Count -eq 0 -and
        (-not $o21.RequiresMultiAgent)
    ) "ParallelGroup=$($o21.ParallelizableGroups[0] -join ',')"

    # 22. Tasks that share files and must remain sequential
    $o22 = & $OrchScript -WorkspacePath $blazorFixture -UserPrompt "Update DI registration and caching in Program.cs" -Simulation @{
        CustomTasks = @(
            [PSCustomObject]@{ TaskId="T-001"; TaskName="Register ExportService in Program.cs"; Objective="Wire export DI"; Description="AddScoped ExportService"; ExpectedDeliverables="Updated Program.cs"; RelevantFiles=@("src/InventoryPortal.Web/Program.cs"); Dependencies=@(); AcceptanceCriteria="DI resolves ExportService"; RequiredVerification="dotnet build"; RiskLevel="LOW"; EstimatedComplexity="S"; TaskStatus="READY"; VerificationStatus="NOT RUN" },
            [PSCustomObject]@{ TaskId="T-002"; TaskName="Add health endpoint in Program.cs"; Objective="Expose /health"; Description="MapGet /health in Program.cs"; ExpectedDeliverables="Updated Program.cs"; RelevantFiles=@("src/InventoryPortal.Web/Program.cs"); Dependencies=@(); AcceptanceCriteria="/health returns 200"; RequiredVerification="dotnet build"; RiskLevel="LOW"; EstimatedComplexity="S"; TaskStatus="READY"; VerificationStatus="NOT RUN" }
        )
    }
    Assert-Condition "Scenario 22" "Tasks touching shared file Program.cs are serialized sequentially to avoid concurrent edits" (
        $o22.ParallelizableGroups.Count -eq 0 -and
        $o22.SerializedSharedFilePairs.Count -eq 1 -and
        ($o22.Tasks[1].Dependencies -contains "T-001") -and
        $o22.Tasks[1].TaskStatus -eq "PENDING"
    ) "Serialized=$($o22.SerializedSharedFilePairs[0])"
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
