param(
    [ValidateSet('Test', 'Playground')]
    [string]$Mode = 'Playground'
)

$ErrorActionPreference = 'Stop'
$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$ProjectPath = Join-Path $RepoRoot 'godot\game'
$Godot = Join-Path $env:USERPROFILE 'Desktop\CubeForge\01_NARZEDZIA\Godot\Godot_v4.7-stable_win64.exe'

if (-not (Test-Path -LiteralPath $Godot)) {
    throw "Nie znaleziono Godota: $Godot"
}
if (-not (Test-Path -LiteralPath (Join-Path $ProjectPath 'project.godot'))) {
    throw "Nie znaleziono projektu Mythbounds: $ProjectPath"
}

$UserFlag = if ($Mode -eq 'Playground') { '--playground' } else { '--test-build' }
Start-Process -FilePath $Godot -ArgumentList @('--path', $ProjectPath, '--', $UserFlag)
Write-Host "Uruchomiono Mythbounds $Mode z osobnym plikiem zapisu." -ForegroundColor Green
