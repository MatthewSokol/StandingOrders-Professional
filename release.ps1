# Builds the CurseForge upload: dist\StandingOrders_Professional-<version>.zip with one top-level StandingOrders_Professional\ folder
# (the addon files, without Tests\). The version comes from the vX.Y.Z tag on HEAD and fills the .toc's @project-version@. Zip entries use forward slashes, which
# Compress-Archive on Windows PowerShell 5.1 doesn't. Every entry is dated 00:00 UTC of today, like the
# commits, so the zip doesn't show when you worked.
# Test build from an untagged commit: -Version 1.2.3-test
param([string]$Version)
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

$root = $PSScriptRoot
$src = Join-Path $root "StandingOrders_Professional"
# The release tag on HEAD gives the version (v1.2.3 -> 1.2.3). git's stderr must not stop the script.
$tag = $null
if (-not $Version) {
    $ErrorActionPreference = "Continue"
    $tag = git -C $root describe --tags --exact-match --match "v[0-9]*" 2>$null
    $ErrorActionPreference = "Stop"
    if (-not $tag) { throw "HEAD has no release tag. Tag the release on main first (git tag vX.Y.Z), or pass -Version for a test build." }
    $Version = $tag -replace '^v', ''
}
$tocVersion = if ($tag) { $tag } else { $Version }

# The release notes: every CHANGELOG.md entry since the last release, from this version's entry down to the previous
# plain vX.Y.Z tag's (old tags like v0.1.0-beta1 are skipped). A test build takes the newest entry ([Unreleased]
# when no version has one yet).
$changelog = [IO.File]::ReadAllText((Join-Path $root "CHANGELOG.md"))
$start = [regex]::Match($changelog, "(?m)^## \[" + [regex]::Escape($Version) + "\]")
if (-not $start.Success -and $tag) { throw "CHANGELOG.md has no '## [$Version]' entry" }
if (-not $start.Success) { $start = [regex]::Match($changelog, "(?m)^## \[") }
$rest = $changelog.Substring($start.Index)
$prev = $null
if ($tag) {
    $ErrorActionPreference = "Continue"
    $prev = git -C $root describe --tags --abbrev=0 --match "v[0-9]*.[0-9]*.[0-9]*" --exclude "*-*" "$tag^" 2>$null
    $ErrorActionPreference = "Stop"
    # No earlier release (the first one) is fine: don't let git's exit code become the script's (GitHub's pwsh
    # wrapper exits with $LASTEXITCODE).
    $global:LASTEXITCODE = 0
}
$next = if ($tag -and $prev) { "(?m)^## \[" + [regex]::Escape(($prev -replace '^v', '')) + "\]" } elseif ($tag) { "(?!)" } else { "(?m)(?<!\A)^## \[" }
$end = [regex]::Match($rest, $next)
$notes = if ($end.Success) { $rest.Substring(0, $end.Index) } else { $rest }

$dist = Join-Path $root "dist"
New-Item -ItemType Directory -Force $dist | Out-Null
$notesPath = Join-Path $dist "StandingOrders_Professional-$Version-changelog.md"
[IO.File]::WriteAllText($notesPath, $notes.Trim() + "`n")
$zipPath = Join-Path $dist "StandingOrders_Professional-$version.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }

# Tests\ holds the offline specs (Mechanic's sandbox.test): players don't need them. LICENSE.txt is
# already in the addon folder. DemoShots.lua is the demo's dev-only screenshot mode: never shipped (its
# #@do-not-package@ block comes out of the .toc below, as the packager does).
$files = @(Get-ChildItem $src -Recurse -File | Where-Object { $_.FullName -notmatch '[\\/]Tests[\\/]' -and $_.Name -ne 'DemoShots.lua' } | ForEach-Object {
    @{ Path = $_.FullName; Entry = "StandingOrders_Professional/" + $_.FullName.Substring($src.Length + 1).Replace('\', '/') }
})

$stamp = [DateTimeOffset]::new([DateTime]::UtcNow.Date, [TimeSpan]::Zero)
$zip = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($f in $files) {
        $entry = $zip.CreateEntry($f.Entry, [System.IO.Compression.CompressionLevel]::Optimal)
        $entry.LastWriteTime = $stamp
        $out = $entry.Open()
        $in = [System.IO.File]::OpenRead($f.Path)
        try {
            if ($f.Path -like '*.toc') {
                $toc = [regex]::Replace([IO.File]::ReadAllText($f.Path), '(?ms)^#@do-not-package@.*?^#@end-do-not-package@\r?\n', '')
                $bytes = [Text.Encoding]::UTF8.GetBytes($toc.Replace('@project-version@', $tocVersion))
                $out.Write($bytes, 0, $bytes.Length)
            } else { $in.CopyTo($out) }
        } finally { $in.Dispose(); $out.Dispose() }
    }
} finally { $zip.Dispose() }
Write-Host "Built $zipPath ($($files.Count) files)"
Write-Host "Release notes: $notesPath"
