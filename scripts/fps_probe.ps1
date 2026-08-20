# Pomiar wydajnosci Z RENDEROWANIEM.
#
# Celowo NIE uzywa --headless. Cala macierz testow leci headless, gdzie Godot
# nie rysuje ani jednej klatki - tamte benchmarki mierza tylko GDScript
# i fizyke. Na Intel UHD 620 waskim gardlem jest GPU, wiec jedyny sposob, zeby
# poznac prawdziwe liczby, to otworzyc okno.
#
# Uruchomienie:
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\fps_probe.ps1
#
# Zamknij inne ciezkie programy przed pomiarem - dzielone GPU laptopa reaguje
# na kazda otwarta przegladarke.

param([switch]$NoLod)

$ErrorActionPreference = 'Stop'
$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$ProjectPath = Join-Path $RepoRoot 'godot\game'

$GodotCandidates = @(
    'C:\Users\Lenovo\Desktop\CubeForge\01_Tools\Godot\Godot_v4.7-stable_win64_console.exe',
    'C:\Users\Lenovo\Desktop\CubeForge\01_Tools\Godot\Godot_v4.7-stable_win64.exe'
)
$Godot = $GodotCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $Godot) { throw "Nie znaleziono przenosnego Godota w 01_Tools\Godot." }

Write-Host "Sonda wydajnosci Mythbounds" -ForegroundColor Cyan
Write-Host "Okno gry otworzy sie na kilkanascie sekund. Nie klikaj w nie." -ForegroundColor DarkGray
Write-Host ""

$extra = if ($NoLod) { @('--', '--no-lod') } else { @() }
& $Godot --path $ProjectPath --script 'res://scripts/debug/fps_probe.gd' @extra
$code = $LASTEXITCODE

Write-Host ""
Write-Host "Jak czytac wynik:" -ForegroundColor Cyan
Write-Host "  POSTOJ    - gracz stoi, swiat doladowany. Mierzy koszt RYSOWANIA."
Write-Host "  BIEG      - gracz sie porusza, chunki doladowuja sie caly czas."
Write-Host "              Mierzy koszt BUDOWANIA swiata. To wersja, ktora czuje gracz."
Write-Host "  mediana   - typowa klatka"
Write-Host "  p95       - te gorsze 5 procent; TO decyduje, czy gra sie zacina"
Write-Host "  zaciec    - klatki dluzsze niz 25 ms, czyli widoczne szarpniecia"
Write-Host "  16.7 ms = 60 FPS, 22.2 ms = 45 FPS, 33.3 ms = 30 FPS"
Write-Host "  rysowan   - szczytowe wywolania rysowania; powyzej ~1500 na UHD 620 boli"
Write-Host ""
exit $code
