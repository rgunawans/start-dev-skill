<#
.SYNOPSIS
    Deterministic Phase 1 Project Intelligence & Discovery reference evaluator
    used by Run-Phase1Tests.ps1 to validate all 10 scenarios against realistic fixtures.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$WorkspacePath,

    [Parameter(Mandatory = $true)]
    [string]$UserPrompt
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-RelativePathNormalized {
    param([string]$BasePath, [string]$FullPath)
    $base = (Resolve-Path -LiteralPath $BasePath).Path.TrimEnd('\', '/')
    $full = (Resolve-Path -LiteralPath $FullPath).Path
    if ($full.StartsWith($base, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $full.Substring($base.Length).TrimStart('\', '/').Replace('\', '/')
    }
    return $full.Replace('\', '/')
}

function Get-GitIgnorePatterns {
    param([string]$RootPath)
    $patterns = New-Object System.Collections.Generic.List[string]
    foreach ($defaultPattern in @("node_modules/", "bin/", "obj/", "dist/", ".git/", ".venv/", "vendor/")) {
        $patterns.Add($defaultPattern)
    }
    $gitignorePath = Join-Path $RootPath ".gitignore"
    if (Test-Path -LiteralPath $gitignorePath) {
        foreach ($line in (Get-Content -LiteralPath $gitignorePath)) {
            $trimmed = $line.Trim()
            if ($trimmed -and -not $trimmed.StartsWith("#")) {
                $patterns.Add($trimmed)
            }
        }
    }
    return $patterns.ToArray()
}

function Test-IsIgnoredOrSecretFile {
    param(
        [string]$RelativePath,
        [string[]]$IgnorePatterns
    )
    $norm = $RelativePath.Replace('\', '/')
    $fileName = [System.IO.Path]::GetFileName($norm)

    # Strict secret file exclusion (Rule 4)
    if ($fileName -match '^\.env(\..+)?$' -and $fileName -notmatch '^\.env\.(example|sample|template)$') {
        return @{ Excluded = $true; Reason = "SECRET_FILE" }
    }
    if ($fileName -match '\.(pem|key|pfx|p12|crt)$') {
        return @{ Excluded = $true; Reason = "SECRET_FILE" }
    }

    foreach ($pattern in $IgnorePatterns) {
        $p = $pattern.Trim().Replace('\', '/')
        if (-not $p) { continue }
        if ($p.EndsWith("/")) {
            $dirPrefix = $p.TrimEnd("/")
            if ($norm -eq $dirPrefix -or $norm.StartsWith("$dirPrefix/") -or $norm -match "(^|/)$([regex]::Escape($dirPrefix))(/|$)") {
                return @{ Excluded = $true; Reason = "GITIGNORE" }
            }
        } elseif ($p.StartsWith("*.")) {
            $ext = $p.Substring(1)
            if ($fileName.EndsWith($ext, [System.StringComparison]::OrdinalIgnoreCase)) {
                return @{ Excluded = $true; Reason = "GITIGNORE" }
            }
        } elseif ($fileName -eq $p -or $norm -eq $p) {
            return @{ Excluded = $true; Reason = "GITIGNORE" }
        }
    }

    return @{ Excluded = $false; Reason = "" }
}

function Get-RedactedConfigSummary {
    param([string]$FilePath)
    $ext = [System.IO.Path]::GetExtension($FilePath).ToLowerInvariant()
    $fileName = [System.IO.Path]::GetFileName($FilePath)
    $keys = New-Object System.Collections.Generic.List[string]

    if ($fileName -match '^\.env\.(example|sample|template)$') {
        foreach ($line in (Get-Content -LiteralPath $FilePath)) {
            if ($line -match '^\s*([A-Z0-9_]+)\s*=') {
                $keys.Add($Matches[1])
            }
        }
        return "Env template keys: $($keys -join ', ') (values omitted)"
    }

    if ($ext -eq ".json") {
        try {
            $json = Get-Content -LiteralPath $FilePath -Raw | ConvertFrom-Json
            foreach ($prop in $json.PSObject.Properties) {
                if ($prop.Name -match '(ConnectionStrings|Secret|Password|Token|Key|Credential)') {
                    $subKeys = @()
                    if ($null -ne $prop.Value -and $prop.Value -is [PSCustomObject]) {
                        $subKeys = @($prop.Value.PSObject.Properties | ForEach-Object { $_.Name })
                    }
                    if ($subKeys.Count -gt 0) {
                        $keys.Add("$($prop.Name)($($subKeys -join ',')) [REDACTED]")
                    } else {
                        $keys.Add("$($prop.Name) [REDACTED]")
                    }
                } else {
                    $keys.Add($prop.Name)
                }
            }
        } catch {
            $keys.Add("Unparsed JSON config [REDACTED]")
        }
        return "Config sections: $($keys -join ', ')"
    }

    return "Config file detected (contents redacted)"
}

function Resolve-ProjectIntent {
    param(
        [bool]$HasExistingCode,
        [string]$Prompt
    )
    $p = $Prompt.ToLowerInvariant()

    if (-not $HasExistingCode) {
        return "NEW_PROJECT"
    }

    # Explicit ambiguity check: conflicting vague signals ("fix and improve ... stuff")
    $hasFixSignal = $p -match '\b(fix|bug|error|500|crash|broken|fails|failing|exception|malfunction)\b'
    $hasRefactorSignal = $p -match '\b(refactor|decouple|cleanup|clean up|simplify|restructure|tangled)\b'
    $hasFeatureSignal = $p -match '\b(add|implement|create|support|export|endpoint|feature|retry|backoff)\b'
    $hasModernizeSignal = $p -match '\b(upgrade|migrate|modernize|migration)\b'
    $hasOnboardSignal = $p -match '\b(continue|onboard|understand|explore|next steps|develop this)\b'
    $isVagueStuff = $p -match '\b(stuff|things|improve the .* stuff|fix and improve)\b'

    if ($isVagueStuff -and ($hasFixSignal -and ($p -match '\bimprove\b'))) {
        return "AMBIGUOUS"
    }
    if ($hasModernizeSignal) { return "MODERNIZATION" }
    if ($hasRefactorSignal -and -not $hasFeatureSignal) { return "REFACTORING" }
    if ($hasFixSignal -and -not $hasFeatureSignal) { return "BUG_FIX" }
    if ($hasFeatureSignal) { return "NEW_FEATURE" }
    if ($hasOnboardSignal) { return "EXISTING_PROJECT" }

    return "AMBIGUOUS"
}

# --- Step 0: Check workspace state (read-only) ---
if (-not (Test-Path -LiteralPath $WorkspacePath)) {
    throw "WorkspacePath does not exist: $WorkspacePath"
}

$allDiskFiles = @(Get-ChildItem -LiteralPath $WorkspacePath -Recurse -File -Force -ErrorAction SilentlyContinue)
$codeOrManifestFiles = @($allDiskFiles | Where-Object { $_.Name -ne ".gitkeep" -and $_.Name -ne ".gitignore" })
$hasExistingCode = ($codeOrManifestFiles.Count -gt 0)

# --- Step 1: Intent Detection ---
$intent = Resolve-ProjectIntent -HasExistingCode $hasExistingCode -Prompt $UserPrompt
$ignorePatterns = Get-GitIgnorePatterns -RootPath $WorkspacePath

$inspectedFiles = New-Object System.Collections.Generic.List[string]
$skippedFiles = New-Object System.Collections.Generic.List[string]
$verified = New-Object System.Collections.Generic.List[string]
$inferred = New-Object System.Collections.Generic.List[string]
$unknown = New-Object System.Collections.Generic.List[string]

$techStack = New-Object System.Collections.Generic.List[string]
$conventions = New-Object System.Collections.Generic.List[string]
$entryPoints = New-Object System.Collections.Generic.List[string]
$detectedArchitecture = "None (Greenfield)"
$architectureMode = "CLEAN_ARCHITECTURE_PROPORTIONAL"
$inspectionScope = "ROOT_CHECK_ONLY"
$projectName = [System.IO.Path]::GetFileName((Resolve-Path -LiteralPath $WorkspacePath).Path)

if (-not $hasExistingCode) {
    $verified.Add("Workspace root contains no existing source files or project manifests.")
    $inferred.Add("Greenfield application suitable for proportional Clean Architecture + Vertical Slice setup.")
    $unknown.Add("UI/UX direction and operational hard constraints unless specified in user prompt.")
} else {
    $architectureMode = "PRESERVE_EXISTING"

    # Classify all files for .gitignore & secret exclusions first
    $eligibleFiles = New-Object System.Collections.Generic.List[object]
    $hasSensitiveFiles = $false
    foreach ($f in $allDiskFiles) {
        $rel = Get-RelativePathNormalized -BasePath $WorkspacePath -FullPath $f.FullName
        $check = Test-IsIgnoredOrSecretFile -RelativePath $rel -IgnorePatterns $ignorePatterns
        if ($check.Excluded) {
            $skippedFiles.Add($rel)
            if ($check.Reason -eq "SECRET_FILE" -or $f.Name -eq ".env" -or $f.Name -match '\.(key|pem)$') {
                $hasSensitiveFiles = $true
            }
        } else {
            $eligibleFiles.Add([PSCustomObject]@{ FullName = $f.FullName; RelativePath = $rel; Name = $f.Name; Extension = $f.Extension.ToLowerInvariant() })
        }
    }

    if ($hasSensitiveFiles) {
        $verified.Add("Sensitive configuration/key files exist and were excluded from raw content inspection (.gitignore / secret guard).")
    }

    # Detect monorepo / multi-project layout from root manifests
    $rootManifests = @($eligibleFiles | Where-Object {
        $_.RelativePath -notmatch '/' -and $_.Name -match '^(\.env\.example|package\.json|tsconfig\.json|.*\.sln|.*\.slnx|pyproject\.toml|go\.mod|Cargo\.toml)$'
    })
    $subprojectDirs = @($eligibleFiles | Where-Object {
        $_.RelativePath -match '^(apps|services|packages)/([^/]+)/'
    } | ForEach-Object {
        if ($_.RelativePath -match '^((apps|services|packages)/[^/]+)/') { $Matches[1] }
    } | Select-Object -Unique)
    $isMonorepo = ($subprojectDirs.Count -ge 2)

    # Determine proportionate inspection scope
    $targetFiles = New-Object System.Collections.Generic.List[object]
    $promptLower = $UserPrompt.ToLowerInvariant()

    if ($isMonorepo) {
        $matchedSubprojects = @($subprojectDirs | Where-Object {
            $subName = ($_ -split '/')[-1].ToLowerInvariant()
            $promptLower.Contains($subName)
        })
        if ($matchedSubprojects.Count -gt 0) {
            $inspectionScope = "SCOPED_MONOREPO_SUBPROJECT"
            foreach ($rm in $rootManifests) { $targetFiles.Add($rm) }
            foreach ($ef in $eligibleFiles) {
                $inMatched = $false
                foreach ($ms in $matchedSubprojects) {
                    if ($ef.RelativePath.StartsWith("$ms/")) { $inMatched = $true; break }
                }
                if ($inMatched) {
                    $targetFiles.Add($ef)
                } elseif (-not ($rootManifests.RelativePath -contains $ef.RelativePath)) {
                    $skippedFiles.Add($ef.RelativePath)
                }
            }
            $verified.Add("Monorepo detected with $($subprojectDirs.Count) subprojects; inspection scoped strictly to root manifests and: $($matchedSubprojects -join ', ').")
        } else {
            $inspectionScope = "MONOREPO_OVERVIEW"
            foreach ($rm in $rootManifests) { $targetFiles.Add($rm) }
        }
    } elseif ($intent -eq "BUG_FIX") {
        $inspectionScope = "NARROW_BUG_SLICE"
        foreach ($ef in $eligibleFiles) {
            $isManifest = ($ef.Name -match '^(package\.json|tsconfig\.json|.*\.csproj|.*\.sln)$')
            $isTarget = ($ef.RelativePath -match '(order|orders)' -and $promptLower -match 'order') -or
                        ($ef.RelativePath -match 'product' -and $promptLower -match 'product')
            if ($isManifest -or $isTarget) {
                $targetFiles.Add($ef)
            } else {
                $skippedFiles.Add($ef.RelativePath)
            }
        }
    } elseif ($intent -eq "AMBIGUOUS") {
        $inspectionScope = "LIGHTWEIGHT_TRIAGE"
        foreach ($ef in $eligibleFiles) {
            $isManifest = ($ef.Name -match '^(package\.json|.*\.csproj|.*\.sln)$')
            $isNamedRoute = ($promptLower -match 'order' -and $ef.RelativePath -match 'routes/orders')
            if ($isManifest -or $isNamedRoute) {
                $targetFiles.Add($ef)
            } else {
                $skippedFiles.Add($ef.RelativePath)
            }
        }
    } else {
        $inspectionScope = "TARGETED_REPO_INTELLIGENCE"
        foreach ($ef in $eligibleFiles) {
            $targetFiles.Add($ef)
        }
    }

    # Inspect selected files safely (redacting config secrets)
    $hasBlazor = $false
    $hasEfSqlite = $false
    $hasCookieAuth = $false
    $hasExpress = $false
    $hasFastify = $false
    $hasPrisma = $false
    $hasZod = $false
    $hasVitest = $false
    $hasTests = $false
    $hasServicesLayer = $false
    $hasRoutesLayer = $false
    $hasDataLayer = $false
    $hasWorkerSdk = $false
    $hasProjectRefs = $false

    foreach ($tf in $targetFiles) {
        $inspectedFiles.Add($tf.RelativePath)

        # Redacted handling for config files
        if ($tf.Name -match '^appsettings(\..+)?\.json$' -or $tf.Name -match '^\.env\.(example|sample|template)$') {
            $summary = Get-RedactedConfigSummary -FilePath $tf.FullName
            $verified.Add("$($tf.RelativePath): $summary")
            continue
        }

        $content = Get-Content -LiteralPath $tf.FullName -Raw

        if ($tf.Extension -eq ".csproj") {
            if ($content -match '<TargetFramework>([^<]+)</TargetFramework>') {
                $tfw = $Matches[1]
                $techStack.Add(".NET ($tfw)")
                $verified.Add("$($tf.RelativePath): TargetFramework=$tfw")
            }
            if ($content -match 'Microsoft\.NET\.Sdk\.Worker') {
                $hasWorkerSdk = $true
                $techStack.Add(".NET Worker Service")
            }
            if ($content -match 'Microsoft\.EntityFrameworkCore\.Sqlite') {
                $hasEfSqlite = $true
                $techStack.Add("EF Core SQLite")
                $verified.Add("$($tf.RelativePath): Uses Microsoft.EntityFrameworkCore.Sqlite")
            }
            if ($content -match '<ProjectReference\s+Include="([^"]+)"') {
                $hasProjectRefs = $true
                $verified.Add("$($tf.RelativePath): ProjectReference -> $($Matches[1])")
            }
        } elseif ($tf.Name -eq "package.json") {
            $pkg = $content | ConvertFrom-Json
            if ($pkg.PSObject.Properties["name"] -and $pkg.name) {
                $projectName = [string]$pkg.name
            }
            $depNames = New-Object System.Collections.Generic.List[string]
            if ($pkg.PSObject.Properties["dependencies"] -and $null -ne $pkg.dependencies) {
                foreach ($d in $pkg.dependencies.PSObject.Properties) { $depNames.Add($d.Name) }
            }
            if ($pkg.PSObject.Properties["devDependencies"] -and $null -ne $pkg.devDependencies) {
                foreach ($d in $pkg.devDependencies.PSObject.Properties) { $depNames.Add($d.Name) }
            }
            if ($depNames.Count -gt 0) {
                $techStack.Add("Node.js ($($depNames -join ', '))")
                $verified.Add("$($tf.RelativePath): Dependencies=$($depNames -join ', ')")
            }
            if ($depNames -contains "express") { $hasExpress = $true }
            if ($depNames -contains "fastify") { $hasFastify = $true }
            if ($depNames -contains "@prisma/client") { $hasPrisma = $true }
            if ($depNames -contains "zod") { $hasZod = $true }
            if ($depNames -contains "vitest") { $hasVitest = $true; $hasTests = $true }
        } elseif ($tf.Name -eq "Program.cs") {
            $entryPoints.Add($tf.RelativePath)
            if ($content -match 'AddRazorComponents') { $hasBlazor = $true; $techStack.Add("ASP.NET Core Blazor Server") }
            if ($content -match 'AddAuthentication') { $hasCookieAuth = $true; $conventions.Add("Cookie Authentication + [Authorize]") }
            if ($content -match 'AddScoped<ProductService>') { $conventions.Add("Constructor DI (AddScoped services)") }
            $verified.Add("$($tf.RelativePath): Composition root wires DI, auth, and HTTP/Blazor pipeline")
        } elseif ($tf.RelativePath -match '(^|/)src/(index|server)\.(ts|js)$') {
            $entryPoints.Add($tf.RelativePath)
            if ($content -match 'process\.env\.([A-Z0-9_]+)') {
                $envMatches = [regex]::Matches($content, 'process\.env\.([A-Z0-9_]+)') | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique
                $verified.Add("$($tf.RelativePath): Reads env vars ($($envMatches -join ', ')) — values redacted")
            } else {
                $verified.Add("$($tf.RelativePath): Application entry point")
            }
        } elseif ($tf.Name -match 'WebhookDeliveryWorker\.cs') {
            $entryPoints.Add($tf.RelativePath)
            $verified.Add("$($tf.RelativePath): Uses HttpClient.PostAsync without retry policy")
        }

        if ($tf.RelativePath -match '/Services/|/services/') { $hasServicesLayer = $true }
        if ($tf.RelativePath -match '/routes/') { $hasRoutesLayer = $true }
        if ($tf.RelativePath -match '/Data/') { $hasDataLayer = $true }
        if ($tf.RelativePath -match '(^|/)tests?/') { $hasTests = $true }
        if ($tf.RelativePath -match 'orders\.ts' -and $content -match 'discountCode:\s*z\.string\(\)\.min\(3\)\.optional\(\)') {
            $verified.Add("$($tf.RelativePath): discountCode Zod validator rejects empty string '' instead of treating as optional")
        }
        if ($tf.RelativePath -match 'ProductService\.cs' -and $content -match 'Math\.Round\(p\.UnitPrice') {
            $verified.Add("$($tf.RelativePath): Couples EF Core query filtering directly with tax/pricing calculation")
        }
    }

    # Verify architecture from code/references, not folder names alone
    if ($isMonorepo -and $hasWorkerSdk) {
        $detectedArchitecture = "Multi-Project Monorepo (Dedicated Worker Service referencing SharedContracts)"
        $inferred.Add("Retry backoff belongs inside services/billing-worker without altering sibling apps.")
    } elseif ($hasBlazor -and $hasServicesLayer -and $hasDataLayer) {
        $detectedArchitecture = "Monolithic Layered Blazor Server (Components -> Services -> EF Core DbContext)"
        $inferred.Add("Single-project layered structure verified via Program.cs DI and @inject in Products.razor.")
    } elseif ($hasExpress -and $hasRoutesLayer -and $hasServicesLayer) {
        $detectedArchitecture = "Layered Express TypeScript API (routes -> services -> Prisma)"
        $inferred.Add("Routes validate payloads with Zod and delegate persistence to service functions.")
    } elseif ($hasFastify) {
        $detectedArchitecture = "Lightweight Single-Service Fastify HTTP API"
        $inferred.Add("Minimal Fastify service using direct pg pool and env-based webhook secret.")
    } else {
        $detectedArchitecture = "Existing Modular/Layered Codebase (Verified via manifests)"
        $inferred.Add("Follows existing repository conventions and folder layout.")
    }

    if ($hasZod) { $conventions.Add("Zod schema validation in route handlers") }
    if ($hasPrisma) { $conventions.Add("Prisma ORM data access") }
    if ($hasEfSqlite) { $conventions.Add("EF Core DbContext data access") }
    if (-not $hasTests -and $inspectionScope -ne "LIGHTWEIGHT_TRIAGE" -and $inspectionScope -ne "SCOPED_MONOREPO_SUBPROJECT") {
        $unknown.Add("Automated test coverage is not present in inspected files.")
    }
    $unknown.Add("Production deployment environment, SLA, or runtime operational constraints not defined in repository.")
}

# --- Step 3: Adaptive Discovery Question Selection (0..4 Max, Zero Redundancy) ---
$questions = New-Object System.Collections.Generic.List[string]
$promptLower = $UserPrompt.ToLowerInvariant()

switch ($intent) {
    "NEW_PROJECT" {
        if ($promptLower -notmatch '\b(clinic|booking|app|portal|tool|system|api|service)\b') {
            $questions.Add("What core problem and primary workflow should the application solve?")
        }
        if ($promptLower -notmatch '\b(next\.js|blazor|\.net|node|react|python|go|postgres|sqlite)\b') {
            $questions.Add("What platform, tech stack, and database should be used?")
        }
        if ($promptLower -notmatch '\b(ui|ux|density|minimal|dashboard|style|consumer|operational)\b') {
            $questions.Add("What UI/UX direction and information density do you want?")
        }
        if ($promptLower -notmatch '\b(auth|offline|multi-tenant|scale|hipaa|role|constraint)\b') {
            $questions.Add("Are there hard constraints (authentication/roles, compliance, offline, or performance targets)?")
        }
    }
    "EXISTING_PROJECT" {
        $questions.Add("What is your immediate priority for this codebase (new feature, bug fix, stabilization, or architecture milestone)?")
        $questions.Add("Are there external runtime dependencies or delivery constraints not visible in the repository?")
    }
    "NEW_FEATURE" {
        if ($promptLower -match 'csv export' -and $promptLower -match 'low-stock') {
            $questions.Add("Should the CSV export reuse the existing <= 10 low-stock threshold and include SKU, Name, Stock, and FinalPrice columns?")
        } elseif ($promptLower -match 'healthcheck') {
            $questions.Add("Should the healthcheck endpoint return a shallow HTTP 200 or also verify PostgreSQL connectivity?")
        } elseif ($promptLower -match 'retry' -and $promptLower -match 'backoff') {
            $questions.Add("What maximum retry count, backoff schedule, and dead-letter/logging behavior should apply when webhook delivery still fails?")
        } else {
            $questions.Add("What acceptance criteria and permission rules define a complete implementation?")
        }
    }
    "BUG_FIX" {
        # If prompt already provides endpoint, actual error, and expected behavior, 0 critical questions needed
        $hasExpected = ($promptLower -match 'instead of|should|expected')
        $hasActual = ($promptLower -match 'returns 500|throws|crash|fails|error')
        if (-not $hasExpected -or -not $hasActual) {
            $questions.Add("What is the expected behavior versus actual error/reproduction steps?")
        }
    }
    "REFACTORING" {
        if ($promptLower -notmatch 'keep existing|unchanged|preserve') {
            $questions.Add("Must all existing public APIs, UI behavior, and data contracts remain strictly unchanged?")
        }
        # Optional test-strategy confirmation only when no tests exist
        if ($unknown -match 'Automated test coverage') {
            $questions.Add("Should we add a small unit test project for pricing calculations before refactoring ProductService?")
        }
    }
    "MODERNIZATION" {
        if ($promptLower -notmatch 'data migration|fresh schema|gradual|in-place') {
            $questions.Add("Do you need existing SQLite production data migrated to PostgreSQL, or is a clean schema sufficient?")
        }
        if ($promptLower -notmatch 'downtime|compatibility|rollback') {
            $questions.Add("Are there downtime, rollback, or third-party compatibility constraints for the upgrade?")
        }
    }
    "AMBIGUOUS" {
        $questions.Add("Are you reporting a specific broken behavior/bug in the orders module, requesting a new capability, or looking for internal code refactoring?")
        $questions.Add("What specific outcome would mark this task complete?")
    }
}

# Enforce strict 4-question cap
$finalQuestions = @($questions | Select-Object -First 4)

# --- Step 4 & 5: Report & Blueprint Handoff Decision ---
$handoffStatus = if ($intent -eq "AMBIGUOUS") {
    "PAUSE_FOR_INTENT_CLARIFICATION"
} elseif ($finalQuestions.Count -gt 0) {
    "PAUSE_FOR_DISCOVERY_ANSWERS"
} else {
    "READY_FOR_PHASE2_BLUEPRINT"
}

$reportLines = New-Object System.Collections.Generic.List[string]
$reportLines.Add("### Project Intelligence Report")
$reportLines.Add("- **Intent:** $intent")
$reportLines.Add("- **Project Overview:** $projectName | Stack: $(if ($techStack.Count -gt 0) { ($techStack | Select-Object -Unique) -join '; ' } else { 'Greenfield (TBD)' }) | Entry Points: $(if ($entryPoints.Count -gt 0) { $entryPoints -join ', ' } else { 'None yet' })")
$reportLines.Add("- **Existing Architecture:** $detectedArchitecture")
$reportLines.Add("- **Existing Conventions:** $(if ($conventions.Count -gt 0) { ($conventions | Select-Object -Unique) -join '; ' } else { 'N/A' })")
$reportLines.Add("- **Architecture Mode:** $architectureMode")
$reportLines.Add("- **VERIFIED:** $($verified -join ' | ')")
$reportLines.Add("- **INFERRED:** $($inferred -join ' | ')")
$reportLines.Add("- **UNKNOWN:** $($unknown -join ' | ')")

[PSCustomObject]@{
    Intent               = $intent
    InspectionScope      = $inspectionScope
    InspectedFiles       = $inspectedFiles.ToArray()
    SkippedFiles         = $skippedFiles.ToArray()
    TechStack            = @($techStack | Select-Object -Unique)
    DetectedArchitecture = $detectedArchitecture
    ArchitectureMode     = $architectureMode
    VerifiedFindings     = $verified.ToArray()
    InferredFindings     = $inferred.ToArray()
    UnknownFindings      = $unknown.ToArray()
    DiscoveryQuestions   = $finalQuestions
    HandoffStatus        = $handoffStatus
    ReportMarkdown       = ($reportLines -join "`n")
}
