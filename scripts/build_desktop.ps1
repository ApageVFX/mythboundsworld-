param(
    [string]$NeuCommand = "neu"
)

$ErrorActionPreference = "Stop"
$RepoRoot = [System.IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
$BuildRoot = [System.IO.Path]::GetFullPath((Join-Path $RepoRoot "work-desktop"))
if (-not $BuildRoot.StartsWith($RepoRoot + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Unsafe build path: $BuildRoot"
}
$Resources = Join-Path $BuildRoot "resources"

if (Test-Path -LiteralPath $BuildRoot) {
    Remove-Item -LiteralPath $BuildRoot -Recurse -Force
}

New-Item -ItemType Directory -Force (Join-Path $Resources "tools/model-editor"), (Join-Path $Resources "tools/item-generator"), (Join-Path $Resources "tools/cubeforge-shell"), (Join-Path $Resources "icons"), (Join-Path $Resources "js"), (Join-Path $BuildRoot "bin") | Out-Null
Copy-Item -LiteralPath (Join-Path $RepoRoot "index.html") -Destination (Join-Path $Resources "index.html")
Copy-Item -LiteralPath (Join-Path $RepoRoot "tools/model-editor/index.html") -Destination (Join-Path $Resources "tools/model-editor/index.html")
Copy-Item -LiteralPath (Join-Path $RepoRoot "tools/model-editor/modeler-theme.css") -Destination (Join-Path $Resources "tools/model-editor/modeler-theme.css")
Copy-Item -LiteralPath (Join-Path $RepoRoot "tools/model-editor/asset-catalog.js") -Destination (Join-Path $Resources "tools/model-editor/asset-catalog.js")
Copy-Item -LiteralPath (Join-Path $RepoRoot "tools/model-editor/rig-assembler.js") -Destination (Join-Path $Resources "tools/model-editor/rig-assembler.js")
Copy-Item -LiteralPath (Join-Path $RepoRoot "tools/item-generator/item-generator.js") -Destination (Join-Path $Resources "tools/item-generator/item-generator.js")
Copy-Item -LiteralPath (Join-Path $RepoRoot "tools/item-generator/item-generator.css") -Destination (Join-Path $Resources "tools/item-generator/item-generator.css")
Copy-Item -LiteralPath (Join-Path $RepoRoot "tools/cubeforge-shell/cubeforge-shell.css") -Destination (Join-Path $Resources "tools/cubeforge-shell/cubeforge-shell.css")
Copy-Item -LiteralPath (Join-Path $RepoRoot "tools/cubeforge-shell/cubeforge-shell.js") -Destination (Join-Path $Resources "tools/cubeforge-shell/cubeforge-shell.js")
Copy-Item -LiteralPath (Join-Path $RepoRoot "desktop/appIcon.png") -Destination (Join-Path $Resources "icons/appIcon.png")
Copy-Item -LiteralPath (Join-Path $RepoRoot "desktop/neutralino.js") -Destination (Join-Path $Resources "js/neutralino.js")
Copy-Item -LiteralPath (Join-Path $RepoRoot "desktop/runtime/neutralino-win_x64.exe") -Destination (Join-Path $BuildRoot "bin/neutralino-win_x64.exe")
Copy-Item -LiteralPath (Join-Path $RepoRoot "desktop/neutralino.config.json") -Destination (Join-Path $BuildRoot "neutralino.config.json")

Push-Location $BuildRoot
try {
    if ($NeuCommand -eq "neu" -and -not (Get-Command $NeuCommand -ErrorAction SilentlyContinue)) {
        $BundledNode = Join-Path $env:USERPROFILE ".cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe"
        $BundledNeuCandidates = @(
            [System.IO.Path]::GetFullPath((Join-Path $RepoRoot "..\..\work\desktop-build\neu-runtime\node_modules\@neutralinojs\neu\bin\neu.js")),
            (Join-Path $env:USERPROFILE "Documents\Codex\2026-07-12\c\work\desktop-build\neu-runtime\node_modules\@neutralinojs\neu\bin\neu.js")
        )
        $BundledNeu = $BundledNeuCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
        if (-not $BundledNeu) {
            $CodexDocuments = Join-Path $env:USERPROFILE "Documents\Codex"
            if (Test-Path -LiteralPath $CodexDocuments) {
                $BundledNeu = Get-ChildItem -LiteralPath $CodexDocuments -Recurse -Filter "neu.js" -ErrorAction SilentlyContinue |
                    Where-Object { $_.FullName -like "*\node_modules\@neutralinojs\neu\bin\neu.js" } |
                    Select-Object -First 1 -ExpandProperty FullName
            }
        }
        if (-not (Test-Path -LiteralPath $BundledNode) -or -not $BundledNeu -or -not (Test-Path -LiteralPath $BundledNeu)) {
            throw "Nie znaleziono polecenia neu ani lokalnego runtime Neutralino."
        }
        & $BundledNode $BundledNeu build --release --embed-resources
    }
    else {
        & $NeuCommand build --release --embed-resources
    }
    if ($LASTEXITCODE -ne 0) { throw "Neutralino build failed with exit code $LASTEXITCODE" }
}
finally {
    Pop-Location
}

Write-Host "Desktop build created in $BuildRoot/dist"
