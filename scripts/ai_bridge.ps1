param(
    [ValidateSet("Init", "Status", "AddTask", "RunOnce", "Watch")]
    [string]$Mode = "Status",

    [string]$Title = "",
    [string]$Body = "",
    [int]$IntervalMinutes = 15,
    [string]$ClaudeCommand = "claude",

    [switch]$RunClaude,
    [switch]$AllowDirty
)

$ErrorActionPreference = "Stop"

$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot ".."))
$BridgeRoot = Join-Path $RepoRoot "work-ai-bridge"
$PendingDir = Join-Path $BridgeRoot "tasks\pending"
$ProgressDir = Join-Path $BridgeRoot "tasks\in_progress"
$DoneDir = Join-Path $BridgeRoot "tasks\done"
$ClaudePromptDir = Join-Path $BridgeRoot "prompts\claude"
$ClaudeOutboxDir = Join-Path $BridgeRoot "outbox\claude"
$CodexOutboxDir = Join-Path $BridgeRoot "outbox\codex"
$LogsDir = Join-Path $BridgeRoot "logs"
$LocksDir = Join-Path $BridgeRoot "locks"
$LockFile = Join-Path $LocksDir "ai_bridge.lock"

function Assert-InRepo([string]$Path) {
    $full = [System.IO.Path]::GetFullPath($Path)
    if (-not $full.StartsWith($RepoRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Unsafe path outside repo: $full"
    }
    return $full
}

function Initialize-Bridge {
    foreach ($dir in @($PendingDir, $ProgressDir, $DoneDir, $ClaudePromptDir, $ClaudeOutboxDir, $CodexOutboxDir, $LogsDir, $LocksDir)) {
        $safe = Assert-InRepo $dir
        New-Item -ItemType Directory -Force -Path $safe | Out-Null
    }

    $readme = Join-Path $BridgeRoot "README_RUNTIME.md"
    if (-not (Test-Path -LiteralPath $readme)) {
        @"
# AI Bridge runtime

Ten folder jest generowany przez `scripts/ai_bridge.ps1` i ignorowany przez Git.

Nie przenos go do repo jako zrodla prawdy. Wazne ustalenia zapisuj w commitach,
`docs/DECISIONS.md`, `docs/MYTHBOUNDS_VISION.md` albo w normalnych plikach projektu.
"@ | Set-Content -LiteralPath $readme -Encoding UTF8
    }
}

function Get-GitStatusLines {
    return @(git -C $RepoRoot status --short)
}

function Get-GitLogLines {
    return @(git -C $RepoRoot log --oneline -5)
}

function ConvertTo-Slug([string]$Value) {
    $slug = $Value.ToLowerInvariant() -replace "[^a-z0-9]+", "-"
    $slug = $slug.Trim("-")
    if ($slug.Length -gt 48) { $slug = $slug.Substring(0, 48).Trim("-") }
    if ([string]::IsNullOrWhiteSpace($slug)) { $slug = "task" }
    return $slug
}

function Write-JsonFile([string]$Path, [object]$Value) {
    $safe = Assert-InRepo $Path
    $Value | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $safe -Encoding UTF8
}

function Read-JsonFile([string]$Path) {
    return Get-Content -Raw -Encoding UTF8 -LiteralPath $Path | ConvertFrom-Json
}

function Add-BridgeTask {
    Initialize-Bridge
    if ([string]::IsNullOrWhiteSpace($Title)) {
        throw "Podaj -Title dla zadania."
    }
    if ([string]::IsNullOrWhiteSpace($Body)) {
        $Body = "Brak opisu. Doprecyzuj zadanie przed uruchomieniem Claude Code."
    }

    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $id = "${stamp}_$(ConvertTo-Slug $Title)"
    $taskPath = Join-Path $PendingDir "$id.json"
    $task = [ordered]@{
        id = $id
        title = $Title
        body = $Body
        status = "pending"
        created_by = "human_or_codex"
        created_at = (Get-Date).ToString("o")
        repo = $RepoRoot
        required_reads = @("AI_COLLABORATION.md", "docs/HANDOFF_2026_07_20.md", "docs/AI_BRIDGE.md")
        safety = [ordered]@{
            no_tree_sync = $true
            small_commits = $true
            stop_on_dirty_repo = -not [bool]$AllowDirty
        }
    }
    Write-JsonFile $taskPath $task
    Write-Host "Dodano task: $taskPath" -ForegroundColor Green
}

function Show-BridgeStatus {
    Initialize-Bridge
    $pending = @(Get-ChildItem -LiteralPath $PendingDir -Filter "*.json" -ErrorAction SilentlyContinue)
    $progress = @(Get-ChildItem -LiteralPath $ProgressDir -Filter "*.json" -ErrorAction SilentlyContinue)
    $done = @(Get-ChildItem -LiteralPath $DoneDir -Filter "*.json" -ErrorAction SilentlyContinue)
    $dirty = @(Get-GitStatusLines)

    Write-Host "AI Bridge status" -ForegroundColor Cyan
    Write-Host "Repo: $RepoRoot"
    Write-Host "Pending: $($pending.Count), in_progress: $($progress.Count), done: $($done.Count)"
    if ($dirty.Count) {
        Write-Host "Git: dirty ($($dirty.Count) zmian)" -ForegroundColor Yellow
        $dirty | Select-Object -First 20 | ForEach-Object { Write-Host "  $_" }
    }
    else {
        Write-Host "Git: clean" -ForegroundColor Green
    }
    Write-Host ""
    Write-Host "Ostatnie commity:"
    Get-GitLogLines | ForEach-Object { Write-Host "  $_" }
    Write-Host ""
    Write-Host "Nastepne taski:"
    $pending | Sort-Object Name | Select-Object -First 5 | ForEach-Object {
        $task = Read-JsonFile $_.FullName
        Write-Host "  $($task.id) - $($task.title)"
    }
}

function New-ClaudePrompt([object]$Task) {
    $status = Get-GitStatusLines
    $log = Get-GitLogLines
    $dirtyText = if ($status.Count) { ($status -join "`n") } else { "clean" }
    $logText = $log -join "`n"

    return @"
Pracujesz jako Claude Code nad Mythbounds/CubeForge we wspolpracy z Codex.

REPO:
$RepoRoot

OBOWIAZKOWE PRZED ZMIANA:
1. Przeczytaj AI_COLLABORATION.md
2. Przeczytaj docs/HANDOFF_2026_07_20.md
3. Przeczytaj docs/AI_BRIDGE.md
4. Wykonaj git status --short i git log --oneline -5

ZASADY:
- To repo jest jedynym zrodlem prawdy.
- Nie kopiuj calych drzew plikow.
- Nie nadpisuj cudzej pracy.
- Jesli repo jest brudne i zmiany nie sa Twoje, zatrzymaj sie i opisz problem.
- Rob male commity po zamknietej zmianie.
- Nie wklejaj starej monolitycznej wersji godot/game/scripts/game.gd.
- Po zmianie napisz krotki raport: pliki, testy, commit, ryzyka.

AKTUALNY GIT STATUS:
$dirtyText

OSTATNIE COMMITY:
$logText

TASK ID:
$($Task.id)

TYTUL:
$($Task.title)

OPIS:
$($Task.body)

WYJSCIE:
Zwroc raport w stdout. Jesli tworzysz/zmieniasz pliki, zrob commit.
Jesli nie mozesz bezpiecznie dzialac, nie zmieniaj plikow i wyjasnij blokade.
"@
}

function Invoke-RunOnce {
    Initialize-Bridge

    if (Test-Path -LiteralPath $LockFile) {
        Write-Host "Bridge jest zablokowany: $LockFile" -ForegroundColor Yellow
        return
    }

    New-Item -ItemType File -Force -Path $LockFile | Out-Null
    try {
        $dirty = @(Get-GitStatusLines)
        if ($dirty.Count -and -not $AllowDirty) {
            $dirtyStamp = Get-Date -Format 'yyyyMMdd_HHmmss'
            $logPath = Join-Path $LogsDir "${dirtyStamp}_dirty_repo.txt"
            @(
                "Bridge zatrzymany: repo ma niezacommitowane zmiany.",
                "",
                "git status --short:",
                ($dirty -join "`n")
            ) | Set-Content -LiteralPath $logPath -Encoding UTF8
            Write-Host "Repo jest brudne. Zatrzymuje bridge. Log: $logPath" -ForegroundColor Yellow
            return
        }

        $taskFile = Get-ChildItem -LiteralPath $PendingDir -Filter "*.json" -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -First 1
        if (-not $taskFile) {
            Write-Host "Brak pending taskow." -ForegroundColor DarkGray
            return
        }

        $task = Read-JsonFile $taskFile.FullName
        $prompt = New-ClaudePrompt $task
        $promptPath = Join-Path $ClaudePromptDir "$($task.id).md"
        $prompt | Set-Content -LiteralPath $promptPath -Encoding UTF8

        if (-not $RunClaude) {
            Write-Host "Przygotowano prompt dla Claude: $promptPath" -ForegroundColor Green
            Write-Host "Uruchom recznie albo uzyj -RunClaude, gdy Claude Code bedzie dostepny."
            return
        }

        $command = Get-Command $ClaudeCommand -ErrorAction SilentlyContinue
        if (-not $command) {
            Write-Host "Nie znaleziono komendy Claude: $ClaudeCommand" -ForegroundColor Yellow
            Write-Host "Prompt gotowy: $promptPath"
            return
        }

        $task.status = "in_progress"
        $task.started_at = (Get-Date).ToString("o")
        $progressPath = Join-Path $ProgressDir $taskFile.Name
        Move-Item -LiteralPath $taskFile.FullName -Destination $progressPath -Force
        Write-JsonFile $progressPath $task

        $outPath = Join-Path $ClaudeOutboxDir "$($task.id).md"
        $runLogPath = Join-Path $LogsDir "$($task.id)_claude_run.txt"
        Write-Host "Uruchamiam Claude Code: $ClaudeCommand -p <prompt>" -ForegroundColor Cyan
        $output = & $ClaudeCommand -p $prompt 2>&1
        $exitCode = $LASTEXITCODE

        @(
            "# Claude response - $($task.id)",
            "",
            "- exit_code: $exitCode",
            "- created_at: $((Get-Date).ToString('o'))",
            "- prompt: $promptPath",
            "",
            '```text',
            ($output -join "`n"),
            '```'
        ) | Set-Content -LiteralPath $outPath -Encoding UTF8

        $after = @(Get-GitStatusLines)
        $afterText = if ($after.Count) { $after -join "`n" } else { "clean" }
        @(
            "Task: $($task.id)",
            "Exit code: $exitCode",
            "Outbox: $outPath",
            "",
            "Git status after Claude:",
            $afterText
        ) | Set-Content -LiteralPath $runLogPath -Encoding UTF8

        if (-not $after.Count -and $exitCode -eq 0) {
            $task.status = "done"
            $task.finished_at = (Get-Date).ToString("o")
            $task.outbox = $outPath
            $donePath = Join-Path $DoneDir $taskFile.Name
            Write-JsonFile $donePath $task
            Move-Item -LiteralPath $progressPath -Destination $donePath -Force
            Write-Host "Task zakonczony: $donePath" -ForegroundColor Green
        }
        else {
            Write-Host "Claude zakonczyl, ale repo nie jest clean albo exit_code != 0. Sprawdz: $runLogPath" -ForegroundColor Yellow
        }
    }
    finally {
        if (Test-Path -LiteralPath $LockFile) {
            Remove-Item -LiteralPath $LockFile -Force
        }
    }
}

function Start-BridgeWatch {
    Initialize-Bridge
    if ($IntervalMinutes -lt 1) { throw "IntervalMinutes musi byc >= 1." }
    Write-Host "AI Bridge watch co $IntervalMinutes min. Ctrl+C konczy." -ForegroundColor Cyan
    while ($true) {
        Invoke-RunOnce
        Start-Sleep -Seconds ($IntervalMinutes * 60)
    }
}

switch ($Mode) {
    "Init" { Initialize-Bridge; Show-BridgeStatus }
    "Status" { Show-BridgeStatus }
    "AddTask" { Add-BridgeTask }
    "RunOnce" { Invoke-RunOnce }
    "Watch" { Start-BridgeWatch }
}
