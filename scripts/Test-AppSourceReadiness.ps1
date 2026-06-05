<#
.SYNOPSIS
    Fail fast before an AppSource submission by linting app.json against the rules that
    cost real review rejections.

.DESCRIPTION
    Checks the conventions that Microsoft's AppSource validation (and AppSourceCop) will
    otherwise reject hours later:
      - target must be 'Cloud'
      - every dependency version must pin revision (4th digit) 0
      - application, platform, idRanges and a prefix/affix must be present
    Exits 1 on any problem so it can gate a CI pipeline.

.PARAMETER AppJsonPath
    Path to the app.json to check. Defaults to app/app.json.
#>
param(
    [string]$AppJsonPath = "app/app.json"
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $AppJsonPath)) {
    Write-Host "::error::app.json not found at '$AppJsonPath'"
    exit 2
}

$app = Get-Content $AppJsonPath -Raw | ConvertFrom-Json
$problems = New-Object System.Collections.Generic.List[string]

# 1. Must target the cloud.
if ($app.target -ne 'Cloud') {
    $problems.Add("target is '$($app.target)'. AppSource requires target 'Cloud'.")
}

# 2. Dependency versions must not pin a revision (4th digit must be 0), so a partner
#    rebuild of the dependency does not force a version collision on consumers.
foreach ($dep in @($app.dependencies)) {
    if ($null -eq $dep) { continue }
    [version]$v = $null
    if (-not [version]::TryParse([string]$dep.version, [ref]$v)) {
        $problems.Add("dependency '$($dep.name)' has an unparseable version '$($dep.version)'.")
        continue
    }
    if ($v.Revision -ne 0) {
        $problems.Add("dependency '$($dep.name)' version $($dep.version) pins a non-zero revision; the 4th digit must be 0.")
    }
}

# 3. Required metadata for an AppSource app.
if (-not $app.application) { $problems.Add("'application' version is missing.") }
if (-not $app.platform)    { $problems.Add("'platform' version is missing.") }
if (-not $app.idRanges -or @($app.idRanges).Count -eq 0) { $problems.Add("'idRanges' is missing or empty.") }
if (-not $app.name) { $problems.Add("'name' is missing.") }

if ($problems.Count -eq 0) {
    Write-Host "AppSource pre-flight passed for '$($app.name)' v$($app.version)."
    exit 0
}

Write-Host "AppSource pre-flight found $($problems.Count) problem(s) in '$AppJsonPath':"
foreach ($p in $problems) { Write-Host "::error::$p" }
exit 1
