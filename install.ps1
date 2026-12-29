# MIT. Run this from an extracted release or a clone of mpv-uosc-bookmarks.
[CmdletBinding()]
param(
    [string]$ConfigDir = (Join-Path $env:APPDATA 'mpv'),
    [switch]$CheckOnly
)
$ErrorActionPreference = 'Stop'
# Use the utilities shipped with this host, even when launched from PowerShell 7.
Import-Module "$PSHOME/Modules/Microsoft.PowerShell.Utility/Microsoft.PowerShell.Utility.psd1" -Scope Local
$ConfigDir = (Resolve-Path -LiteralPath $ConfigDir).ProviderPath
$module = 'scripts/uosc/lib/bookmarks.lua'
$timeline = 'scripts/uosc/elements/Timeline.lua'
$allowed = @('scripts/uosc/main.lua','scripts/uosc/elements/Menu.lua',$timeline,'scripts/uosc/lib/fzy.lua')
$files = Get-Content -LiteralPath "$PSScriptRoot/uosc-5.13.0.json" -Raw | ConvertFrom-Json
if (@($files).Count -ne 4 -or (Compare-Object $allowed @($files.file) -CaseSensitive)) {
    throw 'Invalid uosc file list.'
}

# Check the entire installation before writing anything. Never patch an unknown build.
$pending = @()
foreach ($entry in $files) {
    $target = Join-Path $ConfigDir $entry.file
    if (!(Test-Path -LiteralPath $target -PathType Leaf)) { throw "Install uosc 5.13.0 first. Missing $target" }
    $hash = (Get-FileHash -LiteralPath $target).Hash
    if ($hash -eq $entry.patched) { continue }
    $upgrade = $entry.file -ceq $timeline -and $hash -eq $entry.previous
    if ($hash -ne $entry.base -and !$upgrade) {
        throw "Different version or custom edits in $target. No changes made."
    }
    $pending += $entry
}
$sourceModule = Join-Path $PSScriptRoot $module
$modulePath = Join-Path $ConfigDir $module
$newModule = !(Test-Path -LiteralPath $modulePath)
if (!$newModule -and (Get-FileHash -LiteralPath $modulePath).Hash -ne (Get-FileHash -LiteralPath $sourceModule).Hash) {
    throw "Another bookmarks module exists at $modulePath. No changes made."
}
if ($pending.Count -eq 0 -and !$newModule) { Write-Output 'Bookmarks already installed.'; return }

# Patch the three integration points. The complete timeline is shared with mpv-config.
$patch = [IO.File]::ReadAllLines("$PSScriptRoot/uosc-5.13.0.patch")
$utf8 = [Text.UTF8Encoding]::new($false)
function Merge-BookmarkChanges([string]$Name, [string]$Path) {
    $source = [IO.File]::ReadAllLines($Path, $utf8)
    $result = [Collections.Generic.List[string]]::new()
    $index = 0
    $matchFile = $false
    $inHunk = $false
    foreach ($line in $patch) {
        if ($line.StartsWith('diff --git ')) {
            $matchFile = $line -ceq "diff --git a/$Name b/$Name"
            $inHunk = $false
            continue
        }
        if (!$matchFile) { continue }
        if ($line -match '^@@ -(\d+),\d+ \+\d+,\d+ @@') {
            $start = [int]$Matches[1] - 1
            if ($start -lt $index -or $start -gt $source.Count) { throw "Invalid patch for $Name" }
            while ($index -lt $start) { $result.Add($source[$index++]) }
            $inHunk = $true
            continue
        }
        if (!$inHunk) { continue }
        $kind = $line.Substring(0, 1)
        $text = $line.Substring(1)
        if ($kind -notin ' ', '+', '-') { throw "Invalid patch line for $Name" }
        if ($kind -ne '+') {
            if ($source[$index] -cne $text) { throw "Unexpected content at $Name line $($index + 1)" }
            $index++
        }
        if ($kind -ne '-') { $result.Add($text) }
    }
    while ($index -lt $source.Count) { $result.Add($source[$index++]) }
    return ($result -join "`n") + "`n"
}

if (!(Test-Path -LiteralPath $sourceModule -PathType Leaf)) { throw 'Missing bookmarks.lua.' }
$prepared = @{}
foreach ($entry in $pending) {
    $target = Join-Path $ConfigDir $entry.file
    if ($entry.file -ceq $timeline) {
        $data = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot $timeline))
    } else {
        $data = $utf8.GetBytes((Merge-BookmarkChanges $entry.file $target))
    }
    $stream = [IO.MemoryStream]::new($data)
    try { $hash = (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash }
    finally { $stream.Dispose() }
    if ($hash -ne $entry.patched) { throw "Unexpected output for $($entry.file). No changes made." }
    $prepared[$entry.file] = $data
}
if ($CheckOnly) { Write-Output "Ready to install into $ConfigDir"; return }

$backup = Join-Path $ConfigDir ('backups/mpv-uosc-bookmarks-' + (Get-Date -Format 'yyyyMMdd-HHmmss-ffff'))
foreach ($entry in $pending) {
    $copy = Join-Path $backup $entry.file
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $copy))
    Copy-Item -LiteralPath (Join-Path $ConfigDir $entry.file) -Destination $copy
}
$moduleAdded = $false
try {
    if ($newModule) {
        [IO.File]::Copy($sourceModule, $modulePath)
        $moduleAdded = $true
    }
    foreach ($entry in $pending) {
        [IO.File]::WriteAllBytes((Join-Path $ConfigDir $entry.file), $prepared[$entry.file])
    }
} catch {
    if ($moduleAdded) { [IO.File]::Delete($modulePath) }
    foreach ($entry in $pending) {
        Copy-Item -LiteralPath (Join-Path $backup $entry.file) -Destination (Join-Path $ConfigDir $entry.file)
    }
    throw
}
if ($pending.Count) { Write-Output "Original files: $backup" }
if ($newModule) {
    Write-Output 'Installed. Add the two lines from input.conf.example to input.conf and restart mpv.'
} else {
    Write-Output 'Bookmarks updated. Restart mpv to load the new timeline.'
}
