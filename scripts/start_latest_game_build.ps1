param(
    [switch]$ListOnly
)

$ErrorActionPreference = 'Stop'
$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$DesktopRoot = [System.IO.Path]::GetFullPath((Join-Path $RepoRoot '..\..'))
$BuildDirectory = Join-Path $DesktopRoot '02_Game_Builds\Current'

if (-not (Test-Path -LiteralPath $BuildDirectory)) {
    throw "Nie znaleziono folderu paczek: $BuildDirectory"
}

$candidates = foreach ($directory in Get-ChildItem -LiteralPath $BuildDirectory -Directory -Filter 'Mythbounds_*') {
    $launcher = Join-Path $directory.FullName 'START_MYTHBOUNDS.cmd'
    if (-not (Test-Path -LiteralPath $launcher)) { continue }
    $version = [version]'0.0'
    if ($directory.Name -match '_(\d+(?:\.\d+)+)$') {
        $version = [version]$matches[1]
    }
    [pscustomobject]@{
        Directory = $directory
        Launcher = $launcher
        Version = $version
    }
}

$selected = $candidates | Sort-Object Version, @{ Expression = { $_.Directory.LastWriteTimeUtc } } -Descending | Select-Object -First 1
if (-not $selected) {
    throw "Brak gotowej paczki Mythbounds w: $BuildDirectory"
}

Write-Host "Mythbounds: $($selected.Directory.Name)" -ForegroundColor Green
Write-Host "Launcher: $($selected.Launcher)"

if (-not $ListOnly) {
    Start-Process -FilePath $selected.Launcher -WorkingDirectory $selected.Directory.FullName
}
