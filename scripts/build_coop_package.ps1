param(
    [string]$GodotDirectory = "C:\Users\Lenovo\Desktop\CubeForge\01_Tools\Godot",
    [string]$OutputDirectory = "",
    [string]$Version = "0.38"
)

$ErrorActionPreference = "Stop"
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path $repoRoot "work-game\dist"
}
$outputRoot = [System.IO.Path]::GetFullPath($OutputDirectory)
$packageRoot = Join-Path $outputRoot ("Mythbounds_Tester_" + $Version)
$repoPrefix = $repoRoot.TrimEnd('\') + '\'
$packagePrefix = [System.IO.Path]::GetFullPath($packageRoot)
$allowedBuilds = [System.IO.Path]::GetFullPath((Join-Path $repoRoot "..\..\02_Game_Builds"))
if (-not ($packagePrefix.StartsWith($repoPrefix, [System.StringComparison]::OrdinalIgnoreCase) -or
        $packagePrefix.StartsWith($allowedBuilds, [System.StringComparison]::OrdinalIgnoreCase))) {
    throw "Package output must stay inside the repository or 02_Game_Builds: $packagePrefix"
}

$godotExe = Join-Path $GodotDirectory "Godot_v4.7-stable_win64.exe"
$godotConsole = Join-Path $GodotDirectory "Godot_v4.7-stable_win64_console.exe"
if (-not (Test-Path -LiteralPath $godotExe)) {
    throw "Portable Godot runtime not found: $godotExe"
}
if (-not (Test-Path -LiteralPath $godotConsole)) {
    throw "Godot console needed to prepare the clean class cache was not found: $godotConsole"
}

New-Item -ItemType Directory -Force -Path $outputRoot | Out-Null
if (Test-Path -LiteralPath $packageRoot) {
    Remove-Item -LiteralPath $packageRoot -Recurse -Force
}
New-Item -ItemType Directory -Force -Path (Join-Path $packageRoot "Documentation") | Out-Null

Copy-Item -LiteralPath $godotExe -Destination (Join-Path $packageRoot "Mythbounds.exe")
$gameRoot = Join-Path $repoRoot "godot\game"
Copy-Item -LiteralPath (Join-Path $gameRoot "project.godot") -Destination (Join-Path $packageRoot "project.godot")
foreach ($directory in @("addons", "data", "scenes", "scripts")) {
    Copy-Item -LiteralPath (Join-Path $gameRoot $directory) -Destination (Join-Path $packageRoot $directory) -Recurse
}

# A source-style Godot package needs its global class registry on the first
# launch. Generate it inside the clean package instead of copying the editor's
# complete .godot cache or relying on state from the developer machine.
& $godotConsole --headless --path $packageRoot --editor --quit
if ($LASTEXITCODE -ne 0) {
    throw "Godot could not prepare the clean portable project (exit $LASTEXITCODE)."
}
$godotCache = Join-Path $packageRoot ".godot"
$classCache = Join-Path $godotCache "global_script_class_cache.cfg"
if (-not (Test-Path -LiteralPath $classCache)) {
    throw "Godot did not generate global_script_class_cache.cfg."
}
Get-ChildItem -LiteralPath $godotCache -Force | Where-Object { $_.Name -ne "global_script_class_cache.cfg" } | Remove-Item -Recurse -Force

Copy-Item -Path (Join-Path $repoRoot "packaging\windows\*.cmd") -Destination $packageRoot
Copy-Item -LiteralPath (Join-Path $repoRoot "packaging\windows\README_FIRST.txt") -Destination $packageRoot
foreach ($document in @("COOP_ALPHA_036.md", "NETWORK_ARCHITECTURE.md", "README_WYSYLKA_I_POLACZENIE.md", "AI_HANDOFF_036.md", "CLASS_COMBAT_DESIGN.md", "WARRIOR_RUNTIME_038.md", "MAIN_MENU_038.md", "BUILDING_EDITOR.md")) {
    $source = Join-Path $repoRoot "docs\$document"
    if (Test-Path -LiteralPath $source) {
        Copy-Item -LiteralPath $source -Destination (Join-Path $packageRoot "Documentation\$document")
    }
}

$manifest = @(
    "Mythbounds Tester $Version",
    "Built: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss K')",
    "Protocol: mythbounds-coop-1",
    "Players in current alpha runtime: 2 (host + one guest)",
    "Transport: ENet over UDP 7777",
    "Godot runtime: 4.7 stable Compatibility"
) -join [Environment]::NewLine
Set-Content -LiteralPath (Join-Path $packageRoot "BUILD_INFO.txt") -Value $manifest -Encoding UTF8

$zipPath = Join-Path $outputRoot ("Mythbounds_Tester_" + $Version + "_Windows.zip")
if (Test-Path -LiteralPath $zipPath) {
    Remove-Item -LiteralPath $zipPath -Force
}
Compress-Archive -LiteralPath $packageRoot -DestinationPath $zipPath -CompressionLevel Optimal
$zip = Get-Item -LiteralPath $zipPath
$hash = (Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash
Write-Output "PACKAGE=$packageRoot"
Write-Output "ZIP=$zipPath"
Write-Output "ZIP_SIZE=$($zip.Length)"
Write-Output "ZIP_SHA256=$hash"
