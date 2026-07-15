param([string]$Source)

$ErrorActionPreference = 'Stop'

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot '..')
$target = Join-Path $repoRoot 'godot\game\data\cubeforge_game_data.json'

if (-not $Source) {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Title = 'Wybierz eksport JSON z CubeForge'
    $dialog.Filter = 'CubeForge JSON (*.json)|*.json'
    if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { exit 0 }
    $Source = $dialog.FileName
}

if (-not (Test-Path -LiteralPath $Source)) {
    Write-Error "Nie znaleziono pliku: $Source"
    exit 1
}

try {
    $project = Get-Content -LiteralPath $Source -Raw -Encoding utf8 | ConvertFrom-Json
} catch {
    Write-Error "Plik nie zawiera poprawnego JSON-u: $($_.Exception.Message)"
    exit 1
}

if ($project.format -ne 'kostka-forge-project') {
    Write-Error 'To nie jest eksport projektu CubeForge.'
    exit 1
}

$sourcePath = [System.IO.Path]::GetFullPath((Resolve-Path -LiteralPath $Source).Path)
$targetPath = [System.IO.Path]::GetFullPath($target)
if (-not $sourcePath.Equals($targetPath, [System.StringComparison]::OrdinalIgnoreCase)) {
    Copy-Item -LiteralPath $sourcePath -Destination $targetPath -Force
}
$races = @($project.data.races).Count
$classes = @($project.data.classes).Count
$models = @($project.assets.models).Count
Write-Host "Dane gry zaktualizowane: $races ras, $classes klas, $models modeli."
Write-Host "Cel: $target"
