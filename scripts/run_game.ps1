param([switch]$Editor)

$godot = 'C:\Users\Lenovo\Desktop\CubeForge\01_NARZEDZIA\Godot\Godot_v4.7-stable_win64.exe'
$project = Join-Path $PSScriptRoot '..\godot\game'

if (-not (Test-Path -LiteralPath $godot)) {
    Write-Error "Nie znaleziono Godota: $godot"
    exit 1
}

if ($Editor) {
    Start-Process -FilePath $godot -ArgumentList @('--editor', '--path', $project)
} else {
    Start-Process -FilePath $godot -ArgumentList @('--path', $project)
}
