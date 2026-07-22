param(
    [ValidateSet('Quick', 'Full', 'Visual', 'Benchmark', 'All')]
    [string]$Mode = 'Quick'
)

$ErrorActionPreference = 'Stop'
$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$ProjectPath = Join-Path $RepoRoot 'godot\game'
$TestsPath = Join-Path $ProjectPath 'tests'
$SandboxAppData = Join-Path $RepoRoot 'work-game\sandbox\AppData'
$env:APPDATA = Join-Path $SandboxAppData 'Roaming'
$env:LOCALAPPDATA = Join-Path $SandboxAppData 'Local'
New-Item -ItemType Directory -Force -Path $env:APPDATA, $env:LOCALAPPDATA | Out-Null
$GodotCandidates = @(
    (Join-Path $env:USERPROFILE 'Desktop\CubeForge\01_Tools\Godot\Godot_v4.7-stable_win64_console.exe'),
    (Join-Path $env:USERPROFILE 'Desktop\CubeForge\01_NARZEDZIA\Godot\Godot_v4.7-stable_win64_console.exe')
)
$Godot = $GodotCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1

if (-not $Godot) {
    throw "Nie znaleziono konsolowego Godota. Sprawdzono: $($GodotCandidates -join ', ')"
}

$quickNames = @(
    'smoke_test.gd',
    'coop_session_test.gd',
    'camping_game_integration_test.gd',
    'rest_encounter_system_test.gd',
    'rest_encounter_state_test.gd',
    'rest_encounter_data_consistency_test.gd',
    'rest_encounter_game_integration_test.gd',
    'patrol_enemy_test.gd',
    'patrol_tactics_controller_test.gd',
	'quest_journal_test.gd',
	'first_hearth_quest_integration_test.gd',
    'playground_test.gd',
	'main_menu_test.gd',
	'player_movement_test.gd',
    'world_clock_test.gd'
    'danger_region_system_test.gd'
    'world_resource_data_consistency_test.gd'
    'streamed_world_resources_test.gd'
)

function Get-TestSet([string]$SelectedMode) {
    $all = @(Get-ChildItem -LiteralPath $TestsPath -Filter '*_test.gd' | Sort-Object Name)
    switch ($SelectedMode) {
        'Quick' { return @($all | Where-Object { $_.Name -in $quickNames }) }
        'Full' { return @($all | Where-Object { $_.Name -notmatch 'visual|benchmark|soak' }) }
        'Visual' { return @($all | Where-Object { $_.Name -match 'visual' }) }
        'Benchmark' { return @($all | Where-Object { $_.Name -match 'benchmark|soak' }) }
    }
}

function Invoke-TestSet([string]$SelectedMode) {
    $tests = @(Get-TestSet $SelectedMode)
    $failed = @()
    Write-Host "Mythbounds QA: $SelectedMode ($($tests.Count) testow)" -ForegroundColor Cyan
    foreach ($test in $tests) {
        Write-Host "  -> $($test.Name)" -ForegroundColor DarkGray
        $previousErrorActionPreference = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        if ($SelectedMode -eq 'Visual') {
            $output = @(& $Godot --disable-crash-handler --path $ProjectPath --script $test.FullName 2>&1)
        }
        else {
            $output = @(& $Godot --disable-crash-handler --headless --path $ProjectPath --script $test.FullName 2>&1)
        }
        $exitCode = $LASTEXITCODE
        $ErrorActionPreference = $previousErrorActionPreference
        foreach ($line in $output) {
            Write-Host $line
        }
        if ($exitCode -ne 0) {
            $failed += $test.Name
        }
    }
    Write-Host "Wynik ${SelectedMode}: $($tests.Count - $failed.Count)/$($tests.Count)" -ForegroundColor $(if ($failed.Count) { 'Red' } else { 'Green' })
    return $failed
}

$modes = if ($Mode -eq 'All') { @('Full', 'Visual', 'Benchmark') } else { @($Mode) }
$allFailures = @()
foreach ($selected in $modes) {
    $allFailures += @(Invoke-TestSet $selected)
}

if ($allFailures.Count) {
    Write-Host 'Nieudane testy:' -ForegroundColor Red
    $allFailures | Sort-Object -Unique | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
    exit 1
}

Write-Host 'Wszystkie wybrane testy przeszly.' -ForegroundColor Green
exit 0
