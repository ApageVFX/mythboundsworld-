# Spike terenu objetosciowego - pomiar wykonalnosci przed przebudowa.
#
# Liczy jeden chunk terenu voxelowego w kilku rozdzielczosciach i podaje koszt
# w milisekundach oraz w trojkatach. Nie dotyka gry i niczego nie zmienia.
#
# Leci headless, bo mierzymy WYLACZNIE GDScript - generowanie i siatkowanie.
# Strone GPU mierzy scripts/fps_probe.ps1, i dopiero ona zdecyduje, czy gotowy
# teren da sie narysowac.
#
# Uruchomienie:
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\voxel_spike.ps1

$ErrorActionPreference = 'Stop'
$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$ProjectPath = Join-Path $RepoRoot 'godot\game'

$GodotCandidates = @(
    'C:\Users\Lenovo\Desktop\CubeForge\01_Tools\Godot\Godot_v4.7-stable_win64_console.exe',
    'C:\Users\Lenovo\Desktop\CubeForge\01_Tools\Godot\Godot_v4.7-stable_win64.exe'
)
$Godot = $GodotCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $Godot) { throw "Nie znaleziono przenosnego Godota w 01_Tools\Godot." }

Write-Host "Spike terenu objetosciowego" -ForegroundColor Cyan
Write-Host "Sam pomiar, zadnych zmian w grze." -ForegroundColor DarkGray
Write-Host ""

& $Godot --headless --path $ProjectPath --script 'res://scripts/debug/voxel_terrain_spike.gd'
exit $LASTEXITCODE
