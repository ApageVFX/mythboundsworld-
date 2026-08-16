param(
    [switch]$ListOnly
)

$ErrorActionPreference = 'Stop'
$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$DesktopRoot = [System.IO.Path]::GetFullPath((Join-Path $RepoRoot '..\..'))
$ToolDirectory = Join-Path $DesktopRoot '01_Tools\CubeForge'

$candidates = @(
    (Join-Path $ToolDirectory 'CubeForge.exe'),
    (Join-Path $ToolDirectory 'CubeForge_next.exe'),
    (Join-Path $ToolDirectory 'CubeForge_NEW.exe')
) | Where-Object { Test-Path -LiteralPath $_ } | ForEach-Object { Get-Item -LiteralPath $_ }

if (-not $candidates) {
    throw "Nie znaleziono aplikacji CubeForge w: $ToolDirectory"
}

$selected = $candidates | Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1
Write-Host "CubeForge: $($selected.Name)" -ForegroundColor Green
Write-Host "Sciezka: $($selected.FullName)"

if (-not $ListOnly) {
    Start-Process -FilePath $selected.FullName
}
