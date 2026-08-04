param(
    [ValidateSet("Init", "Status", "Doctor", "Board", "QueueFromBoard", "AddTask", "BuildContext", "RunOnce", "Watch", "NightWatch", "TimedSession", "TokenStatus", "DetectTokens", "CompleteTask", "UnblockDue")]
    [string]$Mode = "Status",

    [ValidateSet("auto", "claude", "qwen")]
    [string]$Agent = "auto",

    [string]$Title = "",
    [string]$Body = "",
    [string]$TaskId = "",
    [string]$Message = "",
    [string]$ConfigPath = "",
    [string]$InputPath = "",
    [int]$IntervalMinutes = 15,
    [int]$DurationMinutes = 120,
    [string]$CommitMessage = "AI Bridge v2 timed session",

    [switch]$RunAgent,
    [switch]$AllowDirty,
    [switch]$CommitOnFinish,
    [switch]$PushOnFinish
)

$ErrorActionPreference = "Stop"

$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot ".."))
$BridgeRoot = Join-Path $RepoRoot "work-ai-bridge\v2"
$QueueRoot = Join-Path $BridgeRoot "tasks"
$PendingDir = Join-Path $QueueRoot "pending"
$RunningDir = Join-Path $QueueRoot "running"
$DoneDir = Join-Path $QueueRoot "done"
$BlockedDir = Join-Path $QueueRoot "blocked"
$PromptDir = Join-Path $BridgeRoot "prompts"
$OutboxDir = Join-Path $BridgeRoot "outbox"
$ContextDir = Join-Path $BridgeRoot "context"
$ScheduleDir = Join-Path $BridgeRoot "schedules"
$LogsDir = Join-Path $BridgeRoot "logs"
$LocksDir = Join-Path $BridgeRoot "locks"
$LockFile = Join-Path $LocksDir "bridge_v2.lock"
$SprintBoardPath = Join-Path $RepoRoot "docs\AI_SPRINT_BOARD.md"

$DefaultConfig = [ordered]@{
    version = 2
    default_agent = "claude"
    token_resume_delay_minutes = 15
    stop_on_dirty_repo = $true
    max_prompt_chars = 24000
    night_window = [ordered]@{
        enabled = $true
        start = "00:00"
        end = "06:00"
        agent = "qwen"
    }
    agents = [ordered]@{
        claude = [ordered]@{
            enabled = $false
            mode = "command"
            command = "claude"
            args = @("-p")
        }
        qwen = [ordered]@{
            enabled = $false
            mode = "openai_compatible"
            endpoint = "http://127.0.0.1:8000/v1/chat/completions"
            model = "qwen3-coder"
            api_key_env = ""
            temperature = 0.2
        }
    }
    context_files = @(
        "AI_COLLABORATION.md",
        "docs/HANDOFF_2026_07_20.md",
        "docs/AI_BRIDGE.md",
        "docs/MYTHBOUNDS_VISION.md",
        "docs/DECISIONS.md"
    )
    never_include_patterns = @(
        "godot/game/data/cubeforge_game_data.json",
        "node_modules/",
        ".godot/",
        "exports/",
        "builds/",
        "work-ai-bridge/",
        ".git/"
    )
}

function Assert-InRepo([string]$Path) {
    $full = [System.IO.Path]::GetFullPath($Path)
    if (-not $full.StartsWith($RepoRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Unsafe path outside repo: $full"
    }
    return $full
}

function Initialize-BridgeV2 {
    foreach ($dir in @($PendingDir, $RunningDir, $DoneDir, $BlockedDir, $PromptDir, $OutboxDir, $ContextDir, $ScheduleDir, $LogsDir, $LocksDir)) {
        New-Item -ItemType Directory -Force -Path (Assert-InRepo $dir) | Out-Null
    }

    $localConfig = Join-Path $BridgeRoot "config.local.json"
    if (-not (Test-Path -LiteralPath $localConfig)) {
        $example = Join-Path $RepoRoot "ai_bridge.v2.config.example.json"
        if (Test-Path -LiteralPath $example) {
            Copy-Item -LiteralPath $example -Destination $localConfig -Force
        }
        else {
            $DefaultConfig | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $localConfig -Encoding UTF8
        }
    }

    $readme = Join-Path $BridgeRoot "README_RUNTIME.md"
    if (-not (Test-Path -LiteralPath $readme)) {
        $runtimeReadme = @"
# AI Bridge v2 runtime

Ten folder jest ignorowany przez Git. Tu trafia kolejka taskow, prompty,
outbox agentow, harmonogram wznowien po limitach tokenow i context packi.

Nie commituj tego folderu. Trwale decyzje zapisuj w normalnych plikach repo.
"@
        $runtimeReadme | Set-Content -LiteralPath $readme -Encoding UTF8
    }
}

function Get-BridgeConfig {
    Initialize-BridgeV2
    if ([string]::IsNullOrWhiteSpace($ConfigPath)) {
        $ConfigPath = Join-Path $BridgeRoot "config.local.json"
    }
    if (Test-Path -LiteralPath $ConfigPath) {
        return Get-Content -Raw -Encoding UTF8 -LiteralPath $ConfigPath | ConvertFrom-Json
    }
    return $DefaultConfig | ConvertTo-Json -Depth 12 | ConvertFrom-Json
}

function Read-Json([string]$Path) {
    return Get-Content -Raw -Encoding UTF8 -LiteralPath $Path | ConvertFrom-Json
}

function Write-Json([string]$Path, [object]$Value) {
    $safe = Assert-InRepo $Path
    $Value | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $safe -Encoding UTF8
}

function Set-JsonProperty([object]$Object, [string]$Name, [object]$Value) {
    if ($Object.PSObject.Properties[$Name]) {
        $Object.$Name = $Value
    }
    else {
        $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Value -Force
    }
}

function Get-GitStatusLines {
    return @(git -C $RepoRoot status --short)
}

function Get-GitLogLines {
    return @(git -C $RepoRoot log --oneline -8)
}

function ConvertTo-Slug([string]$Value) {
    $slug = $Value.ToLowerInvariant() -replace "[^a-z0-9]+", "-"
    $slug = $slug.Trim("-")
    if ($slug.Length -gt 54) { $slug = $slug.Substring(0, 54).Trim("-") }
    if ([string]::IsNullOrWhiteSpace($slug)) { $slug = "task" }
    return $slug
}

function Resolve-AgentName([object]$Config) {
    if ($Agent -ne "auto") { return $Agent }

    $now = Get-Date
    $window = $Config.night_window
    if ($window -and $window.enabled -eq $true) {
        $start = [TimeSpan]::Parse([string]$window.start)
        $end = [TimeSpan]::Parse([string]$window.end)
        $time = $now.TimeOfDay
        $inside = if ($start -le $end) {
            ($time -ge $start -and $time -lt $end)
        }
        else {
            ($time -ge $start -or $time -lt $end)
        }
        if ($inside -and $window.agent) { return [string]$window.agent }
    }

    if ($Config.default_agent) { return [string]$Config.default_agent }
    return "claude"
}

function Test-TokenLimitText([string]$Text) {
    if ([string]::IsNullOrWhiteSpace($Text)) { return $false }
    return ($Text -match "(?i)(usage limit|rate limit|token limit|quota|too many requests|429|limit reached|credits exhausted|insufficient quota|try again|retry after|odnow)")
}

function Get-ResumeAfter([string]$Text, [int]$DelayMinutes) {
    $now = Get-Date

    $iso = [regex]::Match($Text, "\d{4}-\d{2}-\d{2}[T ]\d{2}:\d{2}(?::\d{2})?(?:Z|[+-]\d{2}:?\d{2})?")
    if ($iso.Success) {
        try {
            return ([datetimeoffset]::Parse($iso.Value).LocalDateTime).AddMinutes($DelayMinutes)
        }
        catch {}
    }

    $retry = [regex]::Match($Text, "(?i)retry(?:\s|-)?after[:\s]+(\d+)\s*(s|sec|second|seconds|m|min|minute|minutes|h|hour|hours)?")
    if ($retry.Success) {
        $amount = [int]$retry.Groups[1].Value
        $unit = $retry.Groups[2].Value.ToLowerInvariant()
        if ($unit -match "^h") { return $now.AddHours($amount).AddMinutes($DelayMinutes) }
        if ($unit -match "^m") { return $now.AddMinutes($amount + $DelayMinutes) }
        return $now.AddSeconds($amount).AddMinutes($DelayMinutes)
    }

    $time = [regex]::Match($Text, "(?i)(?:reset|resets|renews|available|try again|until|after|odnow\w*)[^\d]{0,40}(\d{1,2}):(\d{2})")
    if ($time.Success) {
        $hour = [int]$time.Groups[1].Value
        $minute = [int]$time.Groups[2].Value
        if ($hour -ge 0 -and $hour -le 23 -and $minute -ge 0 -and $minute -le 59) {
            $candidate = Get-Date -Hour $hour -Minute $minute -Second 0
            if ($candidate -le $now) { $candidate = $candidate.AddDays(1) }
            return $candidate.AddMinutes($DelayMinutes)
        }
    }

    return $now.AddHours(1).AddMinutes($DelayMinutes)
}

function New-TaskObject([string]$TaskTitle, [string]$TaskBody) {
    $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $id = "${stamp}_$(ConvertTo-Slug $TaskTitle)"
    return [ordered]@{
        id = $id
        title = $TaskTitle
        body = $TaskBody
        status = "pending"
        priority = 50
        created_at = (Get-Date).ToString("o")
        created_by = "human_or_codex"
        repo = $RepoRoot
        branch_policy = "agent_may_create_branch_but_main_requires_review"
        expected_output = "patch_or_branch_plus_short_report"
        required_reads = @("AI_COLLABORATION.md", "docs/HANDOFF_2026_07_20.md", "docs/AI_BRIDGE_V2.md", "docs/AI_SPRINT_BOARD.md")
        safety = [ordered]@{
            no_tree_sync = $true
            no_direct_main_push = $true
            stop_on_dirty_repo = $true
            keep_runtime_untracked = $true
        }
    }
}

function Add-BridgeTaskV2 {
    Initialize-BridgeV2
    if ([string]::IsNullOrWhiteSpace($Title)) { throw "Podaj -Title." }
    if ([string]::IsNullOrWhiteSpace($Body)) { $Body = "Doprecyzuj task przed uruchomieniem agenta." }
    $task = New-TaskObject $Title $Body
    $path = Join-Path $PendingDir "$($task.id).json"
    Write-Json $path $task
    Write-Host "Dodano task v2: $path" -ForegroundColor Green
}

function Show-SprintBoard {
    if (-not (Test-Path -LiteralPath $SprintBoardPath)) {
        throw "Brak docs/AI_SPRINT_BOARD.md"
    }
    Get-Content -LiteralPath $SprintBoardPath -TotalCount 120 | ForEach-Object { Write-Host $_ }
}

function Get-BoardTask([string]$BoardTaskId) {
    if ([string]::IsNullOrWhiteSpace($BoardTaskId)) { throw "Podaj -TaskId, np. S-003." }
    if (-not (Test-Path -LiteralPath $SprintBoardPath)) { throw "Brak docs/AI_SPRINT_BOARD.md" }
    $lines = Get-Content -LiteralPath $SprintBoardPath
    $escaped = [regex]::Escape($BoardTaskId)
    $line = $lines | Where-Object { $_ -match "^\|\s*$escaped\s*\|" } | Select-Object -First 1
    if (-not $line) { throw "Nie znaleziono taska w boardzie: $BoardTaskId" }
    $cells = $line.Trim().Trim("|").Split("|") | ForEach-Object { $_.Trim() }
    if ($cells.Count -lt 7) { throw "Niepoprawny format wiersza boarda: $line" }
    return [ordered]@{
        board_id = $cells[0]
        priority = $cells[1]
        status = $cells[2]
        owner = $cells[3]
        area = $cells[4]
        goal = $cells[5]
        definition_of_done = $cells[6]
        raw = $line
    }
}

function Queue-TaskFromBoard {
    Initialize-BridgeV2
    $boardTask = Get-BoardTask $TaskId
    $title = "$($boardTask.board_id) $($boardTask.area): $($boardTask.goal)"
    $body = @(
        "Board task: $($boardTask.board_id)",
        "Priority: $($boardTask.priority)",
        "Suggested owner: $($boardTask.owner)",
        "Area: $($boardTask.area)",
        "",
        "Goal:",
        $boardTask.goal,
        "",
        "Definition of Done:",
        $boardTask.definition_of_done,
        "",
        "Before work: update docs/AI_SPRINT_BOARD.md status to In Progress if you take this task.",
        "After work: update docs/AI_SPRINT_BOARD.md and Session log."
    ) -join "`n"
    $task = New-TaskObject $title $body
    Set-JsonProperty $task "board_id" $boardTask.board_id
    Set-JsonProperty $task "priority" $boardTask.priority
    Set-JsonProperty $task "suggested_owner" $boardTask.owner
    $path = Join-Path $PendingDir "$($task.id).json"
    Write-Json $path $task
    Write-Host "Dodano task z boarda: $($boardTask.board_id) -> $path" -ForegroundColor Green
}

function Get-NextPendingTaskFile([string]$PreferredAgent = "auto") {
    $files = @(Get-ChildItem -LiteralPath $PendingDir -Filter "*.json" -ErrorAction SilentlyContinue | Sort-Object Name)
    if (-not $files.Count) { return $null }

    $preferred = $PreferredAgent.ToLowerInvariant()
    foreach ($file in $files) {
        $task = Read-Json $file.FullName
        $requested = ""
        if ($task.requested_agent) { $requested = ([string]$task.requested_agent).ToLowerInvariant() }

        if ($preferred -eq "claude" -or $preferred -eq "qwen") {
            if ($requested -eq "" -or $requested -eq "auto" -or $requested -eq $preferred) {
                return $file
            }
            continue
        }

        if ($requested -eq "codex") {
            continue
        }
        return $file
    }

    return $files | Select-Object -First 1
}

function New-ContextPack([object]$Config, [object]$Task) {
    $maxChars = 24000
    if ($Config.max_prompt_chars) { $maxChars = [int]$Config.max_prompt_chars }

    $chunks = New-Object System.Collections.Generic.List[string]
    $chunks.Add("# Mythbounds/CubeForge AI context pack")
    $chunks.Add("")
    $chunks.Add("Generated: $((Get-Date).ToString('o'))")
    $chunks.Add("Repo: $RepoRoot")
    $chunks.Add("")
    $chunks.Add("## Git status")
    $status = Get-GitStatusLines
    if ($status.Count) {
        $chunks.Add($status -join "`n")
    }
    else {
        $chunks.Add("clean")
    }
    $chunks.Add("")
    $chunks.Add("## Recent commits")
    $chunks.Add((Get-GitLogLines) -join "`n")
    $chunks.Add("")
    $chunks.Add("## Current task")
    $chunks.Add("ID: $($Task.id)")
    $chunks.Add("Title: $($Task.title)")
    $chunks.Add("")
    $chunks.Add($Task.body)
    $chunks.Add("")
    $chunks.Add("## Mandatory rules")
    $chunks.Add("- Repo is the single source of truth.")
    $chunks.Add("- Do not sync/copy whole directory trees.")
    $chunks.Add("- Prefer small diffs and small commits.")
    $chunks.Add("- Do not push to main without human/Codex review.")
    $chunks.Add("- Runtime folders under work-ai-bridge are private and ignored by Git.")

    foreach ($rel in @($Config.context_files)) {
        if ([string]::IsNullOrWhiteSpace($rel)) { continue }
        $path = Join-Path $RepoRoot $rel
        if (-not (Test-Path -LiteralPath $path)) { continue }
        $content = Get-Content -Raw -Encoding UTF8 -LiteralPath $path
        $section = @(
            "",
            "## File: $rel",
            "",
            '```text',
            $content,
            '```'
        ) -join "`n"
        $current = ($chunks -join "`n").Length
        if (($current + $section.Length) -gt $maxChars) {
            $chunks.Add("")
            $chunks.Add("## Context truncated")
            $chunks.Add("Skipped `$rel` because max_prompt_chars=$maxChars.")
            break
        }
        $chunks.Add($section)
    }

    return $chunks -join "`n"
}

function Write-ContextPack([object]$Config, [object]$Task) {
    Initialize-BridgeV2
    $context = New-ContextPack $Config $Task
    $path = Join-Path $ContextDir "$($Task.id)_context.md"
    $context | Set-Content -LiteralPath $path -Encoding UTF8
    return $path
}

function New-AgentPrompt([string]$AgentName, [object]$Task, [string]$ContextPath) {
    return @(
        "You are $AgentName working on Mythbounds/CubeForge with Codex.",
        "",
        "Read the context pack below and execute only the requested task.",
        "Before changing project files, check docs/AI_SPRINT_BOARD.md and keep the selected task status/session log updated.",
        "If you hit a token/rate/usage limit, print the exact error text. The bridge will schedule resume automatically.",
        "If the repository is dirty with changes you did not make, stop and report it.",
        "Do not copy whole trees. Do not overwrite unrelated work.",
        "Prefer a branch or patch plus concise report. Main requires review.",
        "",
        "CONTEXT FILE:",
        $ContextPath,
        "",
        "TASK:",
        $Task.title,
        "",
        $Task.body
    ) -join "`n"
}

function Invoke-CommandAgent([object]$AgentConfig, [string]$Prompt) {
    $cmd = [string]$AgentConfig.command
    if ([string]::IsNullOrWhiteSpace($cmd)) { throw "Agent command is empty." }
    $resolved = Get-Command $cmd -ErrorAction SilentlyContinue
    if (-not $resolved) { throw "Agent command not found: $cmd" }
    $args = @()
    if ($AgentConfig.args) { $args += @($AgentConfig.args) }
    $output = & $cmd @args $Prompt 2>&1
    return [ordered]@{
        exit_code = $LASTEXITCODE
        text = ($output -join "`n")
    }
}

function Invoke-OpenAICompatibleAgent([object]$AgentConfig, [string]$Prompt) {
    $headers = @{ "Content-Type" = "application/json" }
    if ($AgentConfig.api_key_env) {
        $key = [Environment]::GetEnvironmentVariable([string]$AgentConfig.api_key_env)
        if ($key) { $headers["Authorization"] = "Bearer $key" }
    }
    $temperature = 0.2
    if ($AgentConfig.temperature -ne $null) {
        $temperature = [double]$AgentConfig.temperature
    }

    $body = [ordered]@{
        model = [string]$AgentConfig.model
        temperature = $temperature
        messages = @(
            [ordered]@{ role = "system"; content = "You are a careful coding agent. Return concise reports and avoid unrelated changes." },
            [ordered]@{ role = "user"; content = $Prompt }
        )
    } | ConvertTo-Json -Depth 10

    try {
        $response = Invoke-RestMethod -Method Post -Uri ([string]$AgentConfig.endpoint) -Headers $headers -Body $body -TimeoutSec 1800
        $text = ""
        if ($response.choices -and $response.choices[0].message.content) {
            $text = [string]$response.choices[0].message.content
        }
        else {
            $text = $response | ConvertTo-Json -Depth 20
        }
        return [ordered]@{ exit_code = 0; text = $text }
    }
    catch {
        return [ordered]@{ exit_code = 1; text = $_.Exception.Message }
    }
}

function Move-TaskFile([string]$FromPath, [string]$TargetDir) {
    $target = Join-Path $TargetDir ([System.IO.Path]::GetFileName($FromPath))
    Move-Item -LiteralPath $FromPath -Destination $target -Force
    return $target
}

function Block-TaskForTokens([string]$TaskPath, [object]$Task, [string]$AgentName, [string]$Text, [object]$Config) {
    $delay = 15
    if ($Config.token_resume_delay_minutes) { $delay = [int]$Config.token_resume_delay_minutes }
    $resumeAfter = Get-ResumeAfter $Text $delay
    Set-JsonProperty $Task "status" "waiting_tokens"
    Set-JsonProperty $Task "agent" $AgentName
    Set-JsonProperty $Task "resume_after" $resumeAfter.ToString("o")
    Set-JsonProperty $Task "token_error_excerpt" ($Text.Substring(0, [Math]::Min(1200, $Text.Length)))
    Write-Json $TaskPath $Task
    $blockedPath = Move-TaskFile $TaskPath $BlockedDir

    $schedule = [ordered]@{
        task_id = $Task.id
        agent = $AgentName
        resume_after = $resumeAfter.ToString("o")
        created_at = (Get-Date).ToString("o")
        source = "token_limit_detection"
        blocked_task = $blockedPath
    }
    Write-Json (Join-Path $ScheduleDir "$($Task.id)_resume.json") $schedule
    Write-Host "Token limit wykryty. Task wznowi sie po: $($resumeAfter.ToString('yyyy-MM-dd HH:mm'))" -ForegroundColor Yellow
}

function Restore-DueTokenTasks {
    Initialize-BridgeV2
    $now = Get-Date
    $restored = 0
    foreach ($file in Get-ChildItem -LiteralPath $BlockedDir -Filter "*.json" -ErrorAction SilentlyContinue) {
        $task = Read-Json $file.FullName
        if ($task.status -ne "waiting_tokens" -or -not $task.resume_after) { continue }
        $resume = [datetime]::Parse([string]$task.resume_after)
        if ($resume -le $now) {
            Set-JsonProperty $task "status" "pending"
            Set-JsonProperty $task "restored_at" $now.ToString("o")
            Write-Json $file.FullName $task
            Move-TaskFile $file.FullName $PendingDir | Out-Null
            $restored++
        }
    }
    if ($restored -gt 0) {
        Write-Host "Wznowiono taski po tokenach: $restored" -ForegroundColor Green
    }
    return $restored
}

function Invoke-RunOnceV2 {
    Initialize-BridgeV2
    $Config = Get-BridgeConfig
    Restore-DueTokenTasks | Out-Null

    if (Test-Path -LiteralPath $LockFile) {
        Write-Host "Bridge v2 jest zablokowany: $LockFile" -ForegroundColor Yellow
        return
    }

    New-Item -ItemType File -Force -Path $LockFile | Out-Null
    try {
        $dirty = @(Get-GitStatusLines)
        $stopOnDirty = ($Config.stop_on_dirty_repo -eq $true)
        if ($dirty.Count -and $stopOnDirty -and -not $AllowDirty) {
            $logPath = Join-Path $LogsDir "$(Get-Date -Format 'yyyyMMdd_HHmmss')_dirty_repo.txt"
            @("Repo dirty; bridge v2 stopped.", "", ($dirty -join "`n")) | Set-Content -LiteralPath $logPath -Encoding UTF8
            Write-Host "Repo jest dirty. Bridge v2 zatrzymany. Log: $logPath" -ForegroundColor Yellow
            return
        }

        $taskFile = Get-NextPendingTaskFile $Agent
        if (-not $taskFile) {
            Write-Host "Brak pending taskow v2." -ForegroundColor DarkGray
            return
        }

        $task = Read-Json $taskFile.FullName
        $agentName = Resolve-AgentName $Config
        if ($task.requested_agent) {
            $requested = ([string]$task.requested_agent).ToLowerInvariant()
            if ($requested -eq "codex") {
                Write-Host "Task jest skierowany do Codexa i czeka na reczna sesje: $($task.id)" -ForegroundColor Yellow
                return
            }
            if ($requested -eq "claude" -or $requested -eq "qwen") {
                $agentName = $requested
            }
        }
        $agentConfig = $Config.agents.$agentName
        if (-not $agentConfig) { throw "Brak konfiguracji agenta: $agentName" }

        $contextPath = Write-ContextPack $Config $task
        $prompt = New-AgentPrompt $agentName $task $contextPath
        $promptPath = Join-Path $PromptDir "$($task.id)_$agentName.md"
        $prompt | Set-Content -LiteralPath $promptPath -Encoding UTF8

        if (-not $RunAgent -or $agentConfig.enabled -ne $true) {
            Write-Host "Bridge v2 przygotowal prompt: $promptPath" -ForegroundColor Green
            Write-Host "Agent: $agentName. RunAgent=$RunAgent, enabled=$($agentConfig.enabled)."
            return
        }

        Set-JsonProperty $task "status" "running"
        Set-JsonProperty $task "agent" $agentName
        Set-JsonProperty $task "started_at" (Get-Date).ToString("o")
        Write-Json $taskFile.FullName $task
        $runningPath = Move-TaskFile $taskFile.FullName $RunningDir

        $result = if ($agentConfig.mode -eq "openai_compatible") {
            Invoke-OpenAICompatibleAgent $agentConfig $prompt
        }
        else {
            Invoke-CommandAgent $agentConfig $prompt
        }

        $outPath = Join-Path $OutboxDir "$($task.id)_$agentName.md"
        @(
            "# Agent response - $($task.id)",
            "",
            "- agent: $agentName",
            "- exit_code: $($result.exit_code)",
            "- created_at: $((Get-Date).ToString('o'))",
            "- prompt: $promptPath",
            "- context: $contextPath",
            "",
            '```text',
            $result.text,
            '```'
        ) | Set-Content -LiteralPath $outPath -Encoding UTF8

        if (Test-TokenLimitText $result.text) {
            Block-TaskForTokens $runningPath $task $agentName $result.text $Config
            return
        }

        $after = @(Get-GitStatusLines)
        Set-JsonProperty $task "finished_at" (Get-Date).ToString("o")
        Set-JsonProperty $task "outbox" $outPath
        Set-JsonProperty $task "exit_code" $result.exit_code
        if ($after.Count -or $result.exit_code -ne 0) {
            Set-JsonProperty $task "status" "needs_review"
            Write-Json $runningPath $task
            Move-TaskFile $runningPath $BlockedDir | Out-Null
            Write-Host "Agent zakonczyl, ale wynik wymaga review. Outbox: $outPath" -ForegroundColor Yellow
        }
        else {
            Set-JsonProperty $task "status" "done"
            Write-Json $runningPath $task
            Move-TaskFile $runningPath $DoneDir | Out-Null
            Write-Host "Task v2 zakonczony bez zmian w repo: $($task.id)" -ForegroundColor Green
        }
    }
    finally {
        if (Test-Path -LiteralPath $LockFile) {
            Remove-Item -LiteralPath $LockFile -Force
        }
    }
}

function Show-StatusV2 {
    Initialize-BridgeV2
    $Config = Get-BridgeConfig
    $pending = @(Get-ChildItem -LiteralPath $PendingDir -Filter "*.json" -ErrorAction SilentlyContinue)
    $running = @(Get-ChildItem -LiteralPath $RunningDir -Filter "*.json" -ErrorAction SilentlyContinue)
    $blocked = @(Get-ChildItem -LiteralPath $BlockedDir -Filter "*.json" -ErrorAction SilentlyContinue)
    $done = @(Get-ChildItem -LiteralPath $DoneDir -Filter "*.json" -ErrorAction SilentlyContinue)
    $dirty = @(Get-GitStatusLines)

    Write-Host "AI Bridge v2 status" -ForegroundColor Cyan
    Write-Host "Repo: $RepoRoot"
    Write-Host "Runtime: $BridgeRoot"
    Write-Host "Agent auto teraz wybralby: $(Resolve-AgentName $Config)"
    Write-Host "Pending: $($pending.Count), running: $($running.Count), blocked: $($blocked.Count), done: $($done.Count)"
    Write-Host "Git: $(if ($dirty.Count) { "dirty ($($dirty.Count))" } else { "clean" })"
    if ($dirty.Count) { $dirty | Select-Object -First 20 | ForEach-Object { Write-Host "  $_" } }
    Write-Host ""
    Write-Host "Pending:"
    $pending | Sort-Object Name | Select-Object -First 8 | ForEach-Object {
        $task = Read-Json $_.FullName
        Write-Host "  $($task.id) - $($task.title)"
    }
    Write-Host ""
    Write-Host "Blocked/waiting:"
    $blocked | Sort-Object Name | Select-Object -First 8 | ForEach-Object {
        $task = Read-Json $_.FullName
        $extra = if ($task.resume_after) { " resume_after=$($task.resume_after)" } else { "" }
        Write-Host "  $($task.id) - $($task.status)$extra"
    }
}

function Show-DoctorV2 {
    Initialize-BridgeV2
    $Config = Get-BridgeConfig
    Write-Host "AI Bridge v2 doctor" -ForegroundColor Cyan
    Write-Host "Repo: $RepoRoot"
    Write-Host "Runtime: $BridgeRoot"
    Write-Host "Config: $(if ([string]::IsNullOrWhiteSpace($ConfigPath)) { Join-Path $BridgeRoot 'config.local.json' } else { $ConfigPath })"
    Write-Host "Git status: $(if ((Get-GitStatusLines).Count) { "dirty" } else { "clean" })"
    foreach ($name in @("claude", "qwen")) {
        $agentConfig = $Config.agents.$name
        if (-not $agentConfig) { continue }
        Write-Host ""
        Write-Host "Agent ${name}: enabled=$($agentConfig.enabled), mode=$($agentConfig.mode)"
        if ($agentConfig.mode -eq "command") {
            $cmd = Get-Command ([string]$agentConfig.command) -ErrorAction SilentlyContinue
            Write-Host "  command: $($agentConfig.command) => $(if ($cmd) { $cmd.Source } else { 'NOT FOUND' })"
        }
        elseif ($agentConfig.mode -eq "openai_compatible") {
            Write-Host "  endpoint: $($agentConfig.endpoint)"
            Write-Host "  model: $($agentConfig.model)"
        }
    }
}

function Complete-TaskV2 {
    Initialize-BridgeV2
    if ([string]::IsNullOrWhiteSpace($TaskId)) { throw "Podaj -TaskId." }
    $file = Get-ChildItem -LiteralPath $PendingDir,$RunningDir,$BlockedDir -Filter "*.json" -ErrorAction SilentlyContinue |
        Where-Object { $_.BaseName -like "*$TaskId*" } |
        Select-Object -First 1
    if (-not $file) { throw "Nie znaleziono taska: $TaskId" }
    $task = Read-Json $file.FullName
    Set-JsonProperty $task "status" "done"
    Set-JsonProperty $task "finished_at" (Get-Date).ToString("o")
    if ($Message) { Set-JsonProperty $task "summary" $Message }
    Write-Json $file.FullName $task
    Move-TaskFile $file.FullName $DoneDir | Out-Null
    Write-Host "Zamknieto task v2: $($task.id)" -ForegroundColor Green
}

function Show-TokenStatus {
    Initialize-BridgeV2
    $blocked = @(Get-ChildItem -LiteralPath $BlockedDir -Filter "*.json" -ErrorAction SilentlyContinue)
    Write-Host "Token / blocked status" -ForegroundColor Cyan
    foreach ($file in $blocked) {
        $task = Read-Json $file.FullName
        if ($task.status -eq "waiting_tokens") {
            Write-Host "  $($task.id): $($task.agent), resume_after=$($task.resume_after)"
        }
    }
}

function Invoke-DetectTokens {
    $Config = Get-BridgeConfig
    $text = $Message
    if (-not [string]::IsNullOrWhiteSpace($InputPath)) {
        $text = Get-Content -Raw -Encoding UTF8 -LiteralPath $InputPath
    }
    if ([string]::IsNullOrWhiteSpace($text)) {
        throw "Podaj -Message albo -InputPath z tekstem bledu limitu tokenow."
    }

    $isLimit = Test-TokenLimitText $text
    Write-Host "Token/rate/quota limit detected: $isLimit"
    if ($isLimit) {
        $delay = 15
        if ($Config.token_resume_delay_minutes) { $delay = [int]$Config.token_resume_delay_minutes }
        $resume = Get-ResumeAfter $text $delay
        Write-Host "Resume after: $($resume.ToString('o'))"
    }
}

function Finish-TimedSession([datetime]$StartedAt, [datetime]$Deadline, [int]$Iterations, [string]$SessionId) {
    $dirty = @(Get-GitStatusLines)
    $branch = (git -C $RepoRoot branch --show-current)
    $reportPath = Join-Path $LogsDir "${SessionId}_timed_session_report.md"
    $commitHash = ""
    $pushText = ""
    $commitText = ""

    if ($CommitOnFinish) {
        if (Test-Path -LiteralPath (Join-Path $RepoRoot ".git\index.lock")) {
            $commitText = "Skipped: .git/index.lock exists."
        }
        elseif (-not $dirty.Count) {
            $commitText = "Skipped: no git changes."
        }
        else {
            $check = @(git -C $RepoRoot diff --check 2>&1)
            if ($LASTEXITCODE -ne 0) {
                $commitText = "Skipped: git diff --check failed.`n$($check -join "`n")"
            }
            else {
                git -C $RepoRoot add -A
                git -C $RepoRoot commit -m $CommitMessage
                if ($LASTEXITCODE -eq 0) {
                    $commitHash = (git -C $RepoRoot rev-parse --short HEAD)
                    $commitText = "Committed: $commitHash"
                }
                else {
                    $commitText = "Commit failed."
                }
            }
        }
    }
    else {
        $commitText = "Skipped: -CommitOnFinish not set."
    }

    if ($PushOnFinish) {
        if (Test-Path -LiteralPath (Join-Path $RepoRoot ".git\index.lock")) {
            $pushText = "Skipped: .git/index.lock exists."
        }
        else {
            $pushOutput = @(git -C $RepoRoot push 2>&1)
            $pushText = $pushOutput -join "`n"
            if (-not $pushText) { $pushText = "git push returned no output." }
        }
    }
    else {
        $pushText = "Skipped: -PushOnFinish not set."
    }

    $finalDirty = @(Get-GitStatusLines)
    @(
        "# AI Bridge v2 timed session report",
        "",
        "- session_id: $SessionId",
        "- started_at: $($StartedAt.ToString('o'))",
        "- deadline: $($Deadline.ToString('o'))",
        "- finished_at: $((Get-Date).ToString('o'))",
        "- iterations: $Iterations",
        "- branch: $branch",
        "- commit_on_finish: $CommitOnFinish",
        "- push_on_finish: $PushOnFinish",
        "",
        "## Commit",
        "",
        '```text',
        $commitText,
        '```',
        "",
        "## Push",
        "",
        '```text',
        $pushText,
        '```',
        "",
        "## Final git status",
        "",
        '```text',
        $(if ($finalDirty.Count) { $finalDirty -join "`n" } else { "clean" }),
        '```'
    ) | Set-Content -LiteralPath $reportPath -Encoding UTF8

    Write-Host "Raport sesji: $reportPath" -ForegroundColor Green
}

function Start-TimedSessionV2 {
    Initialize-BridgeV2
    if ($DurationMinutes -lt 1) { throw "DurationMinutes musi byc >= 1." }
    if ($IntervalMinutes -lt 1) { throw "IntervalMinutes musi byc >= 1." }

    $started = Get-Date
    $deadline = $started.AddMinutes($DurationMinutes)
    $sessionId = Get-Date -Format "yyyyMMdd_HHmmss"
    $iterations = 0

    Write-Host "AI Bridge v2 timed session: $DurationMinutes min, do $($deadline.ToString('HH:mm'))." -ForegroundColor Cyan
    Write-Host "CommitOnFinish=$CommitOnFinish, PushOnFinish=$PushOnFinish, RunAgent=$RunAgent"

    while ((Get-Date) -lt $deadline) {
        $pending = @(Get-ChildItem -LiteralPath $PendingDir -Filter "*.json" -ErrorAction SilentlyContinue)
        Restore-DueTokenTasks | Out-Null
        $pendingAfterRestore = @(Get-ChildItem -LiteralPath $PendingDir -Filter "*.json" -ErrorAction SilentlyContinue)

        if (-not $pending.Count -and -not $pendingAfterRestore.Count) {
            $remaining = [int][Math]::Max(1, ($deadline - (Get-Date)).TotalSeconds)
            $sleepSeconds = [Math]::Min(($IntervalMinutes * 60), $remaining)
            Write-Host "Brak taskow. Czekam $sleepSeconds s..." -ForegroundColor DarkGray
            Start-Sleep -Seconds $sleepSeconds
            continue
        }

        Invoke-RunOnceV2
        $iterations++

        $after = @(Get-GitStatusLines)
        if ($after.Count -and -not $AllowDirty -and -not $CommitOnFinish) {
            Write-Host "Repo ma zmiany, a -CommitOnFinish nie jest ustawione. Zatrzymuje sesje do review." -ForegroundColor Yellow
            break
        }

        $remainingAfterRun = [int][Math]::Max(0, ($deadline - (Get-Date)).TotalSeconds)
        if ($remainingAfterRun -le 0) { break }
        Start-Sleep -Seconds ([Math]::Min(($IntervalMinutes * 60), $remainingAfterRun))
    }

    Finish-TimedSession $started $deadline $iterations $sessionId
}

function Start-WatchV2([switch]$NightOnly) {
    if ($IntervalMinutes -lt 1) { throw "IntervalMinutes musi byc >= 1." }
    Write-Host "AI Bridge v2 watch co $IntervalMinutes min. Ctrl+C konczy." -ForegroundColor Cyan
    while ($true) {
        if ($NightOnly) {
            $Config = Get-BridgeConfig
            $chosen = Resolve-AgentName $Config
            if ($chosen -ne "qwen") {
                Write-Host "Poza nocnym oknem Qwen. Czekam..." -ForegroundColor DarkGray
            }
            else {
                Invoke-RunOnceV2
            }
        }
        else {
            Invoke-RunOnceV2
        }
        Start-Sleep -Seconds ($IntervalMinutes * 60)
    }
}

Initialize-BridgeV2

switch ($Mode) {
    "Init" { Show-StatusV2 }
    "Status" { Show-StatusV2 }
    "Doctor" { Show-DoctorV2 }
    "Board" { Show-SprintBoard }
    "QueueFromBoard" { Queue-TaskFromBoard }
    "AddTask" { Add-BridgeTaskV2 }
    "BuildContext" {
        $Config = Get-BridgeConfig
        $taskFile = if ($TaskId) {
            Get-ChildItem -LiteralPath $PendingDir,$RunningDir,$BlockedDir -Filter "*.json" -ErrorAction SilentlyContinue |
                Where-Object { $_.BaseName -like "*$TaskId*" } |
                Select-Object -First 1
        }
        else { Get-NextPendingTaskFile }
        if (-not $taskFile) { throw "Brak taska do context packa." }
        $task = Read-Json $taskFile.FullName
        Write-Host (Write-ContextPack $Config $task)
    }
    "RunOnce" { Invoke-RunOnceV2 }
    "Watch" { Start-WatchV2 }
    "NightWatch" { Start-WatchV2 -NightOnly }
    "TimedSession" { Start-TimedSessionV2 }
    "TokenStatus" { Show-TokenStatus }
    "DetectTokens" { Invoke-DetectTokens }
    "CompleteTask" { Complete-TaskV2 }
    "UnblockDue" { Restore-DueTokenTasks | Out-Null }
}
