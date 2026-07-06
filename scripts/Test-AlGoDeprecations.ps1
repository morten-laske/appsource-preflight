<#
.SYNOPSIS
    Fail (or warn) before a dated AL-Go deprecation lands, by linting your AL-Go settings JSON
    against deprecations that will not announce themselves in a build result.

.DESCRIPTION
    A green pipeline is a claim about your code, not about your toolchain's shelf life. Some AL-Go
    deprecations remove a setting on a fixed date and simply stop reading it afterwards: no error,
    no red build, the setting just goes quiet and your configuration silently reverts.

    This check reads an AL-Go settings file (or scans a repo for the standard ones) and reports any
    known-deprecated key, with the replacement and the removal date in the message, so the change
    shows up as a line in a July pull request instead of a surprise in October.

    Currently checked:
      - unusedALGoSystemFiles  -> removed after 2026-10-01, replace with customALGoFiles.filesToExclude
                                  (silent: the key is ignored after removal and excluded system files return)

.PARAMETER SettingsPath
    Path to a specific AL-Go settings JSON. If omitted, the standard locations under -RepoRoot
    are scanned: .github/AL-Go-Settings.json and **/.AL-Go/settings.json.

.PARAMETER RepoRoot
    Repo root to scan when -SettingsPath is not given. Defaults to the current directory.

.PARAMETER WarnOnly
    Report findings but exit 0, so the check can be adopted without breaking a pipeline on day one.

.EXAMPLE
    pwsh ./scripts/Test-AlGoDeprecations.ps1 -SettingsPath .github/AL-Go-Settings.json

.EXAMPLE
    pwsh ./scripts/Test-AlGoDeprecations.ps1 -RepoRoot . -WarnOnly
#>
param(
    [string]$SettingsPath,
    [string]$RepoRoot = ".",
    [switch]$WarnOnly
)

$ErrorActionPreference = 'Stop'

# Known deprecations. Keep this table current with the AL-Go release notes:
# https://github.com/microsoft/AL-Go/blob/main/RELEASENOTES.md
$deprecations = @(
    @{
        Key         = 'unusedALGoSystemFiles'
        RemovedAfter = '2026-10-01'
        Replacement = "customALGoFiles.filesToExclude"
        Note        = "Fails silently: after removal the key is ignored and your excluded system files return on the next 'Update AL-Go System Files' run."
    }
)

function Resolve-SettingsFiles {
    param([string]$Path, [string]$Root)
    if ($Path) {
        if (-not (Test-Path $Path)) {
            Write-Host "::error::AL-Go settings file not found at '$Path'"
            exit 2
        }
        return @($Path)
    }
    $found = New-Object System.Collections.Generic.List[string]
    $primary = Join-Path $Root '.github/AL-Go-Settings.json'
    if (Test-Path $primary) { $found.Add($primary) }
    Get-ChildItem -Path $Root -Recurse -Filter 'settings.json' -ErrorAction SilentlyContinue |
        Where-Object { $_.DirectoryName -match '[\\/]\.AL-Go$' } |
        ForEach-Object { $found.Add($_.FullName) }
    return $found
}

$files = Resolve-SettingsFiles -Path $SettingsPath -Root $RepoRoot
if (@($files).Count -eq 0) {
    Write-Host "No AL-Go settings files found under '$RepoRoot'. Nothing to check."
    exit 0
}

$problemCount = 0
foreach ($file in $files) {
    try {
        $json = Get-Content $file -Raw | ConvertFrom-Json
    }
    catch {
        Write-Host "::error::'$file' is not valid JSON: $($_.Exception.Message)"
        $problemCount++
        continue
    }
    $keys = @($json.PSObject.Properties.Name)
    foreach ($d in $deprecations) {
        if ($keys -contains $d.Key) {
            $problemCount++
            $msg = "'$($d.Key)' is deprecated and will be removed after $($d.RemovedAfter). $($d.Note) Fix: move the entries to '$($d.Replacement)'."
            if ($WarnOnly) { Write-Host "::warning file=$file::$msg" }
            else { Write-Host "::error file=$file::$msg" }
            Write-Host "[$(if ($WarnOnly) { 'WARN' } else { 'FAIL' })] $file"
            Write-Host "  $msg"
        }
    }
}

if ($problemCount -eq 0) {
    Write-Host "AL-Go deprecation check passed for $(@($files).Count) file(s)."
    exit 0
}

Write-Host "AL-Go deprecation check found $problemCount finding(s)."
if ($WarnOnly) { exit 0 } else { exit 1 }
