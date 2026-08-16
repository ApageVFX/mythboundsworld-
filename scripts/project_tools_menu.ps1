param(
    [ValidateSet('Menu', 'List', 'Playground', 'TestsQuick', 'TestsAll', 'Dungeon', 'Terrain', 'Purrian', 'Build', 'Matrix', 'OpenFolder')]
    [string]$Action = 'Menu'
)

$ErrorActionPreference = 'Stop'
$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$DesktopRoot = [System.IO.Path]::GetFullPath((Join-Path $RepoRoot '..\..'))
$GamePath = Join-Path $RepoRoot 'godot\game'
$GodotConsole = Join-Path $DesktopRoot '01_Tools\Godot\Godot_v4.7-stable_win64_console.exe'

$entries = @(
    [pscustomobject]@{ Key = '1'; Action = 'Playground'; Label = 'Uruchom playground gry' },
    [pscustomobject]@{ Key = '2'; Action = 'TestsQuick'; Label = 'Szybkie testy gry' },
    [pscustomobject]@{ Key = '3'; Action = 'TestsAll'; Label = 'Pelna macierz testow' },
    [pscustomobject]@{ Key = '4'; Action = 'Dungeon'; Label = 'Test generatora lochow' },
    [pscustomobject]@{ Key = '5'; Action = 'Terrain'; Label = 'Test generatora terenu' },
    [pscustomobject]@{ Key = '6'; Action = 'Purrian'; Label = 'Test modelu Purriana' },
    [pscustomobject]@{ Key = '7'; Action = 'Build'; Label = 'Zbuduj paczke testowa' },
    [pscustomobject]@{ Key = '8'; Action = 'Matrix'; Label = 'Otworz panel AI Matrix' },
    [pscustomobject]@{ Key = '9'; Action = 'OpenFolder'; Label = 'Otworz folder projektu' }
)

function Show-Entries {
    Write-Host ''
    Write-Host 'MYTHBOUNDS / CUBEFORGE - NARZEDZIA' -ForegroundColor Green
    Write-Host '----------------------------------'
    foreach ($entry in $entries) {
        Write-Host ("  {0}. {1}" -f $entry.Key, $entry.Label)
    }
    Write-Host '  0. Zamknij'
    Write-Host ''
}

if ($Action -eq 'List') {
    Show-Entries
    exit 0
}

if ($Action -eq 'Menu') {
    Show-Entries
    $choice = Read-Host 'Wybierz numer'
    if ($choice -eq '0' -or [string]::IsNullOrWhiteSpace($choice)) { exit 0 }
    $selected = $entries | Where-Object Key -eq $choice | Select-Object -First 1
    if (-not $selected) {
        Write-Host 'Nieprawidlowy numer.' -ForegroundColor Red
        exit 1
    }
    $Action = $selected.Action
}

switch ($Action) {
    'Playground' {
        & (Join-Path $PSScriptRoot 'run_test_build.ps1') -Mode Playground
    }
    'TestsQuick' {
        & (Join-Path $PSScriptRoot 'test_game.ps1') -Mode Quick
    }
    'TestsAll' {
        & (Join-Path $PSScriptRoot 'test_game.ps1') -Mode All
    }
    'Dungeon' {
        if (-not (Test-Path -LiteralPath $GodotConsole)) { throw "Brak Godota: $GodotConsole" }
        & $GodotConsole --headless --path $GamePath --script 'res://tests/dungeon_builder_test.gd'
    }
    'Terrain' {
        if (-not (Test-Path -LiteralPath $GodotConsole)) { throw "Brak Godota: $GodotConsole" }
        & $GodotConsole --headless --path $GamePath --script 'res://tests/terrain_generator_test.gd'
    }
    'Purrian' {
        if (-not (Test-Path -LiteralPath $GodotConsole)) { throw "Brak Godota: $GodotConsole" }
        & $GodotConsole --headless --path $GamePath --script 'res://tests/purrian_avatar_v3_test.gd'
    }
    'Build' {
        & (Join-Path $PSScriptRoot 'release_package.ps1')
    }
    'Matrix' {
        $python = Get-Command python.exe -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source
        if (-not $python) {
            $bundled = Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe'
            if (Test-Path -LiteralPath $bundled) { $python = $bundled }
        }
        if (-not $python) { throw 'Nie znaleziono Pythona dla panelu Matrix.' }
        Start-Process 'http://127.0.0.1:8787/'
        & $python (Join-Path $RepoRoot 'tools\ai-bridge-dashboard\server.py') --port 8787
    }
    'OpenFolder' {
        Start-Process explorer.exe -ArgumentList $DesktopRoot
    }
}

if ($LASTEXITCODE -and $LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}
