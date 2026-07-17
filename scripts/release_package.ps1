# Buduje paczke testowa jednym kliknieciem:
# 1. Czyta GAME_VERSION z game.gd.
# 2. Jesli paczka tej wersji juz istnieje w 02_Game_Builds\Current,
#    podbija wersje o 0.01 i zapisuje ja z powrotem do game.gd.
# 3. Buduje paczke (build_coop_package.ps1) i sprawdza jej smoke test.
# 4. Wynikowy folder i ZIP laduja w 02_Game_Builds\Current, gotowe do wyslania.

$ErrorActionPreference = "Stop"
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$gameScript = Join-Path $repoRoot "godot\game\scripts\game.gd"
$buildsDir = [System.IO.Path]::GetFullPath((Join-Path $repoRoot "..\..\02_Game_Builds\Current"))

# --- 1. wersja z kodu ---
$source = Get-Content -LiteralPath $gameScript -Raw
if ($source -notmatch 'const GAME_VERSION := "(\d+)\.(\d+)"') {
    throw "Nie znaleziono GAME_VERSION w game.gd"
}
$major = [int]$Matches[1]
$minor = [int]$Matches[2]
$version = "$major.$minor"

# --- 2. auto-bump, jesli ta wersja juz ma paczke ---
$existing = Join-Path $buildsDir ("Mythbounds_Tester_" + $version + "_Windows.zip")
if (Test-Path -LiteralPath $existing) {
    $minor += 1
    $version = "$major.$minor"
    $source = $source -replace 'const GAME_VERSION := "\d+\.\d+"', ('const GAME_VERSION := "' + $version + '"')
    [System.IO.File]::WriteAllText($gameScript, $source, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "Wersja podbita do $version (poprzednia miala juz paczke)." -ForegroundColor Yellow
}
Write-Host "Buduje Mythbounds Tester $version..." -ForegroundColor Cyan

# --- 3. budowa paczki do folderu buildow ---
& (Join-Path $PSScriptRoot "build_coop_package.ps1") -OutputDirectory $buildsDir -Version $version
if ($LASTEXITCODE -ne 0) { throw "Budowa paczki nie powiodla sie." }

# --- 4. szybki smoke test paczki (headless) ---
$packageRoot = Join-Path $buildsDir ("Mythbounds_Tester_" + $version)
$godotConsole = "C:\Users\Lenovo\Desktop\CubeForge\01_Tools\Godot\Godot_v4.7-stable_win64_console.exe"
$smokeSource = Join-Path $repoRoot "godot\game\tests\smoke_test.gd"
$smokeTarget = Join-Path $packageRoot "tests"
New-Item -ItemType Directory -Force -Path $smokeTarget | Out-Null
Copy-Item -LiteralPath $smokeSource -Destination (Join-Path $smokeTarget "smoke_test.gd") -Force
$smoke = & $godotConsole --headless --path $packageRoot --script "res://tests/smoke_test.gd" 2>&1
Remove-Item -LiteralPath $smokeTarget -Recurse -Force
if (($smoke | Out-String) -notmatch "CUBEFORGE_SMOKE_OK") {
    Write-Host ($smoke | Select-Object -Last 12 | Out-String)
    throw "Smoke test paczki NIE przeszedl - nie wysylaj tej wersji."
}
Write-Host "Smoke test paczki: OK" -ForegroundColor Green

$zipPath = Join-Path $buildsDir ("Mythbounds_Tester_" + $version + "_Windows.zip")
Write-Host ""
Write-Host "=== GOTOWE ===" -ForegroundColor Green
Write-Host "Do wyslania: $zipPath"
Write-Host ("Rozmiar: {0:N1} MB" -f ((Get-Item -LiteralPath $zipPath).Length / 1MB))
Write-Host "Odbiorca: rozpakowac CALY folder, uruchomic START_MYTHBOUNDS.cmd."
