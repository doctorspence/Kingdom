# KINGDOM team dashboard: a small web server on this PC only (http://localhost:8765).
# Shows each agent and what it is working on, the Claude Code sessions in this project,
# and starts new background Claude Code sessions from the "New task" form.
# Start it with "Start dashboard.cmd" (double-click) or:
#   powershell -ExecutionPolicy Bypass -File tools/dashboard/server.ps1
# Stop it by closing its window (or Ctrl+C).
#
# Where the data comes from (Claude Code 2.1.33x; these are Claude Code's own files and may change):
#   agents   .claude/agents/*.md (name, model, description)
#   runs     ~/.claude/projects/C--Users-reals-Documents-Kingdom*/<session>/subagents/agent-*.meta.json
#   sessions `claude agents --json --all`
#   new task `claude --bg -n <title> --agent <agent> --permission-mode <mode> <prompt>`
param([int]$Port = 8765)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$page = Join-Path $PSScriptRoot "index.html"
$projDirs = Join-Path $env:USERPROFILE ".claude\projects"
$token = [guid]::NewGuid().ToString("N")
$allowedModes = @("auto", "acceptEdits", "plan", "manual")
$script:sessionCache = $null
$script:sessionCacheAt = [datetime]::MinValue
$script:tailCache = @{}
# The whole /api/state answer is reused for a few seconds, so several open tabs don't queue up work.
$script:stateCache = $null
$script:stateCacheAt = [datetime]::MinValue

function Read-Agents {
    $list = @()
    foreach ($f in Get-ChildItem (Join-Path $root ".claude\agents") -Filter *.md) {
        $text = [IO.File]::ReadAllText($f.FullName)
        $m = [regex]::Match($text, "(?s)^---\s*\r?\n(.*?)\r?\n---")
        if (-not $m.Success) { continue }
        $fm = @{}
        foreach ($line in ($m.Groups[1].Value -split "\r?\n")) {
            $kv = [regex]::Match($line, "^(\w+):\s*(.*)$")
            if ($kv.Success) { $fm[$kv.Groups[1].Value] = $kv.Groups[2].Value.Trim() }
        }
        $name = $fm["name"]
        $older = ($name -like "kingdom-*") -or ($name -like "highcrown-*") -or ($name -eq "godot-level-builder")
        $list += [pscustomobject]@{ name = $name; model = $fm["model"]; description = $fm["description"]; team = -not $older }
    }
    return $list
}

function Read-SessionTitles {
    # sessionId -> title, from the Claude Code session list and custom-title.json files
    $titles = @{}
    foreach ($s in (Get-Sessions)) { if ($s.sessionId) { $titles[$s.sessionId] = $s.name } }
    return $titles
}

function Read-Runs([int]$days = 7) {
    $since = (Get-Date).AddDays(-$days)
    $runs = @()
    $titles = Read-SessionTitles
    foreach ($pd in Get-ChildItem $projDirs -Directory -Filter "C--Users-reals-Documents-Kingdom*") {
        foreach ($sd in Get-ChildItem $pd.FullName -Directory -ErrorAction SilentlyContinue) {
            $sub = Join-Path $sd.FullName "subagents"
            if (-not (Test-Path $sub)) { continue }
            foreach ($mf in Get-ChildItem $sub -Filter *.meta.json) {
                if ($mf.LastWriteTime -lt $since) { continue }
                try { $meta = Get-Content $mf.FullName -Raw | ConvertFrom-Json } catch { continue }
                $log = Join-Path $sub ($mf.Name -replace "\.meta\.json$", ".jsonl")
                $last = if (Test-Path $log) { (Get-Item $log).LastWriteTime } else { $mf.LastWriteTime }
                $state = if ($meta.finished) { "finished" } elseif (((Get-Date) - $last).TotalMinutes -gt 30) { "stalled" } else { "working" }
                $title = $titles[$sd.Name]
                if (-not $title) {
                    $ct = Join-Path $sd.FullName "custom-title.json"
                    if (Test-Path $ct) { try { $title = (Get-Content $ct -Raw | ConvertFrom-Json).title } catch {} }
                }
                $runs += [pscustomobject]@{
                    agent = $meta.agentType; task = $meta.description; model = $meta.model
                    state = $state; depth = $meta.spawnDepth; startedBy = if ($meta.parentAgentId) { "another agent" } else { "the session" }
                    session = if ($title) { $title } else { $sd.Name.Substring(0, 8) }
                    started = $mf.CreationTime.ToString("s"); lastActivity = $last.ToString("s")
                }
            }
        }
    }
    return @($runs | Sort-Object lastActivity -Descending)
}

function Get-Sessions {
    if ($script:sessionCache -ne $null -and ((Get-Date) - $script:sessionCacheAt).TotalSeconds -lt 10) { return $script:sessionCache }
    $list = @()
    try {
        $raw = (& claude agents --json --all 2>$null) | Out-String
        foreach ($s in ($raw | ConvertFrom-Json)) {
            if ("$($s.cwd)" -notmatch "Kingdom") { continue }
            $list += [pscustomobject]@{
                sessionId = $s.sessionId; id = $s.id; name = $s.name; status = $s.status; kind = $s.kind
                # "waiting" + waitingFor ("permission prompt", ...) = it is stuck until the owner answers it.
                waitingFor = $s.waitingFor; state = $s.state
                started = if ($s.startedAt) { [DateTimeOffset]::FromUnixTimeMilliseconds([int64]$s.startedAt).LocalDateTime.ToString("s") } else { "" }
            }
        }
    } catch {}
    $script:sessionCache = @($list)
    $script:sessionCacheAt = Get-Date
    return $script:sessionCache
}

function Start-Task($body, [string]$retryOf = "") {
    $agents = @((Read-Agents) | ForEach-Object { $_.name })
    $title = ("$($body.title)").Trim()
    $prompt = ("$($body.prompt)").Trim()
    $agent = "$($body.agent)"
    $mode = "$($body.mode)"
    if (-not $title -or -not $prompt) { return @{ ok = $false; error = "Give the task a title and say what to do." } }
    if ($title.Length -gt 80) { return @{ ok = $false; error = "Title is too long (80 characters max)." } }
    if ($agent -and ($agents -notcontains $agent)) { return @{ ok = $false; error = "Unknown agent '$agent'." } }
    if ($allowedModes -notcontains $mode) { return @{ ok = $false; error = "Unknown permission mode '$mode'." } }
    $full = "Task from the KINGDOM dashboard (owner). Follow CLAUDE.md and KINGDOM_AGENT_WORKFLOW.md.`n`n$prompt"
    $cliArgs = @("--bg", "-n", $title, "--permission-mode", $mode)
    if ($agent) { $cliArgs += @("--agent", $agent) }
    $cliArgs += $full
    Push-Location $root
    try {
        $old = $ErrorActionPreference; $ErrorActionPreference = "Continue"
        $out = (& claude @cliArgs 2>&1 | ForEach-Object { "$_" }) -join "`n"
        $code = $LASTEXITCODE
        $ErrorActionPreference = $old
    } finally { Pop-Location }
    $out = ($out -replace "\x1b\[[0-9;?]*[A-Za-z]", "" -replace "\s+", " ").Trim()
    $script:sessionCacheAt = [datetime]::MinValue
    $script:stateCacheAt = [datetime]::MinValue
    if ($code -ne 0) { return @{ ok = $false; error = "Claude Code said: $out" } }
    $m = [regex]::Match($out, "backgrounded\W+([0-9a-f]{6,})")
    $id = if ($m.Success) { $m.Groups[1].Value } else { "" }
    # tasks.log: one line per task started here (time, session id, agent, mode, title, retry of). Local only.
    Add-Content -Path (Join-Path $PSScriptRoot "tasks.log") -Encoding UTF8 -Value ("{0}`t{1}`t{2}`t{3}`t{4}`t{5}" -f (Get-Date).ToString("s"), $id, $agent, $mode, $title, $retryOf)
    # tasks/<id>.json keeps the full instructions so the task can be retried. Local only.
    if ($id) {
        $dir = Join-Path $PSScriptRoot "tasks"
        New-Item -ItemType Directory -Force $dir | Out-Null
        [IO.File]::WriteAllText((Join-Path $dir "$id.json"), (@{ title = $title; prompt = $prompt; agent = $agent; mode = $mode; retryOf = $retryOf } | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))
    }
    $who = if ($agent) { $agent } else { "a normal session" }
    $what = if ($retryOf) { "Retry started as session $id" } else { "Session $id started" }
    return @{ ok = $true; output = "$what, led by $who. Open it any time with:  claude attach $id" }
}

function Get-SavedTask([string]$id) {
    # The original title, instructions, agent and mode of a task started from this dashboard.
    if ($id -notmatch "^[0-9a-f]{6,}$") { return $null }
    $saved = Join-Path $PSScriptRoot "tasks\$id.json"
    if (Test-Path $saved) { return (Get-Content $saved -Raw -Encoding UTF8 | ConvertFrom-Json) }
    # Tasks started before instructions were saved: take them from the session's own transcript.
    $line = Get-Content (Join-Path $PSScriptRoot "tasks.log") -Encoding UTF8 | Where-Object { ($_ -split "`t")[1] -eq $id } | Select-Object -Last 1
    if (-not $line) { return $null }
    $f = $line -split "`t"
    $file = Get-ChildItem $projDirs -Directory -Filter "C--Users-reals-Documents-Kingdom*" |
        ForEach-Object { Get-ChildItem $_.FullName -Filter "$id*.jsonl" -ErrorAction SilentlyContinue } | Select-Object -First 1
    if (-not $file) { return $null }
    $prompt = ""
    foreach ($l in (Get-Content $file.FullName -TotalCount 40 -Encoding UTF8)) {
        if ($l -notmatch '"type":"user"') { continue }
        try { $c = ($l | ConvertFrom-Json).message.content } catch { continue }
        $text = if ($c -is [string]) { $c } else { (@($c) | Where-Object { $_.type -eq "text" } | ForEach-Object { $_.text }) -join "`n" }
        if ($text -match "Task from the KINGDOM dashboard") { $prompt = $text; break }
    }
    $prompt = ($prompt -replace "(?s)^Task from the KINGDOM dashboard \(owner\)\. Follow CLAUDE\.md and KINGDOM_AGENT_WORKFLOW\.md\.\s*", "").Trim()
    if (-not $prompt) { return $null }
    return [pscustomobject]@{ title = $f[4]; prompt = $prompt; agent = $f[2]; mode = $f[3] }
}

function Retry-Task($body) {
    $id = "$($body.id)"
    $task = Get-SavedTask $id
    if (-not $task) { return @{ ok = $false; error = "Can't find the original instructions for session $id. Start it again from the New task form." } }
    if ($body.checkOnly) { return @{ ok = $true; task = $task } }   # shows what a retry would start, starts nothing
    return (Start-Task $task $id)
}

function Read-DashboardRuns {
    # Sessions started from this dashboard with an agent run that agent as the main session,
    # so they leave no subagent record: show them on the agent's card from tasks.log instead.
    $log = Join-Path $PSScriptRoot "tasks.log"
    if (-not (Test-Path $log)) { return @() }
    $byId = @{}
    foreach ($s in (Get-Sessions)) { if ($s.id) { $byId[$s.id] = $s } }
    $runs = @()
    $lines = @(Get-Content $log -Encoding UTF8 | Select-Object -Last 50)
    $retried = @{}
    foreach ($line in $lines) { $f = $line -split "`t"; if ($f.Count -ge 6 -and $f[5]) { $retried[$f[5]] = $f[1] } }
    foreach ($line in $lines) {
        $f = $line -split "`t"
        if ($f.Count -lt 5 -or -not $f[2]) { continue }
        $s = $byId[$f[1]]
        $info = Read-SessionTail $f[1]
        $last = if ($info.lastWrite) { $info.lastWrite } else { $f[0] }
        # A session counts as working only while Claude Code says it is busy. No process or no status = stopped.
        $waiting = $s -and $s.status -eq "waiting"
        $state = if ($info.text -match "hit your .*limit|out of usage credits") { "failed: usage limit" }
                 elseif ($waiting) { "needs you: " + $(if ($s.waitingFor) { $s.waitingFor } else { "an answer" }) }
                 elseif ($s -and $s.status -and $s.status -ne "idle") { "working" }
                 elseif ($s -and $s.status -eq "idle") { "finished" }
                 elseif ($info.assistantTurns -gt 0) { "stopped" }
                 else { "stopped before starting" }
        $runs += [pscustomobject]@{
            agent = $f[2]; task = $f[4]; model = ""; state = $state; depth = 0; startedBy = "the dashboard"
            session = "dashboard session $($f[1])"; started = $f[0]; lastActivity = $last; note = $info.text
            id = $f[1]; retriedAs = $retried[$f[1]]; needsYou = [bool]$waiting
            canOpen = [bool]($f[1] -and $s)
            canRetry = ($state -notin @("working", "finished")) -and -not $waiting -and -not $retried[$f[1]]
        }
    }
    return $runs
}

function Read-SessionTail([string]$shortId) {
    # The session's own transcript: its last message and when it last wrote anything.
    $result = @{ text = ""; lastWrite = ""; assistantTurns = 0 }
    if (-not $shortId) { return $result }
    $file = Get-ChildItem $projDirs -Directory -Filter "C--Users-reals-Documents-Kingdom*" |
        ForEach-Object { Get-ChildItem $_.FullName -Filter "$shortId*.jsonl" -ErrorAction SilentlyContinue } |
        Select-Object -First 1
    if (-not $file) { return $result }
    # Re-read a transcript only when it has changed since the last look (reading is the slow part).
    $key = "$($file.FullName)|$($file.LastWriteTimeUtc.Ticks)"
    if ($script:tailCache.ContainsKey($key)) { return $script:tailCache[$key] }
    $result.lastWrite = $file.LastWriteTime.ToString("s")
    $lines = @(Get-Content $file.FullName -Tail 60 -Encoding UTF8 | Where-Object { $_ -match '"type":"assistant"' })
    $result.assistantTurns = $lines.Count
    # Parse only the newest assistant lines (JSON parsing of big lines is slow in Windows PowerShell).
    for ($i = $lines.Count - 1; $i -ge 0 -and -not $result.text; $i--) {
        try { $msg = ($lines[$i] | ConvertFrom-Json).message } catch { continue }
        foreach ($c in @($msg.content)) {
            if ($c.type -eq "text" -and "$($c.text)".Trim()) { $result.text = "$($c.text)".Trim() }
        }
    }
    if ($result.text.Length -gt 300) { $result.text = $result.text.Substring(0, 300) + "…" }
    $script:tailCache[$key] = $result
    return $result
}

function Open-Session($body) {
    # Opens a new terminal window on this PC attached to a background session, so the owner
    # can answer its permission prompt or talk to it. Only ids Claude Code itself lists.
    $id = "$($body.id)"
    if ($id -notmatch "^[0-9a-f]{6,}$") { return @{ ok = $false; error = "Not a session id." } }
    $script:sessionCacheAt = [datetime]::MinValue
    $s = @(Get-Sessions) | Where-Object { $_.id -eq $id -and $_.kind -eq "background" } | Select-Object -First 1
    if (-not $s) { return @{ ok = $false; error = "Claude Code doesn't list a background session $id any more." } }
    $title = "KINGDOM task: $($s.name)" -replace "[`"'``$]", ""
    Start-Process powershell.exe -WorkingDirectory $root -ArgumentList @("-NoExit", "-Command", "`$Host.UI.RawUI.WindowTitle = '$title'; claude attach $id")
    return @{ ok = $true; output = "Opened a terminal window for '$($s.name)'. Answer it there; closing the window leaves the task running in the background." }
}

function Send-Response($ctx, [int]$status, [string]$type, [string]$text) {
    $bytes = [Text.Encoding]::UTF8.GetBytes($text)
    $ctx.Response.StatusCode = $status
    $ctx.Response.ContentType = $type
    $ctx.Response.Headers["Cache-Control"] = "no-store"
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $ctx.Response.OutputStream.Close()
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$Port/")
$listener.Prefixes.Add("http://127.0.0.1:$Port/")
$listener.Start()
Write-Host "KINGDOM dashboard running at http://localhost:$Port  (close this window to stop it)"
if (-not $env:KINGDOM_DASHBOARD_NO_BROWSER) { Start-Process "http://localhost:$Port/" }

while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    try {
        $req = $ctx.Request
        # Only this PC: reject other host names (DNS rebinding) and cross-site posts.
        $hostName = ($req.Headers["Host"] -split ":")[0]
        if ($hostName -ne "localhost" -and $hostName -ne "127.0.0.1") { Send-Response $ctx 403 "text/plain" "Forbidden"; continue }
        $path = $req.Url.AbsolutePath
        if ($req.HttpMethod -eq "GET" -and $path -eq "/") {
            $html = [IO.File]::ReadAllText($page).Replace("__TOKEN__", $token)
            Send-Response $ctx 200 "text/html; charset=utf-8" $html
        } elseif ($req.HttpMethod -eq "GET" -and $path -eq "/api/state") {
            if (-not $script:stateCache -or ((Get-Date) - $script:stateCacheAt).TotalSeconds -ge 4) {
                $state = [pscustomobject]@{
                    now = (Get-Date).ToString("s")
                    agents = @(Read-Agents)
                    runs = @(@(Read-DashboardRuns) + @(Read-Runs) | Sort-Object lastActivity -Descending)
                    sessions = @(Get-Sessions)
                }
                $script:stateCache = $state | ConvertTo-Json -Depth 5 -Compress
                $script:stateCacheAt = Get-Date
            }
            Send-Response $ctx 200 "application/json" $script:stateCache
        } elseif ($req.HttpMethod -eq "POST" -and ($path -eq "/api/task" -or $path -eq "/api/retry" -or $path -eq "/api/open")) {
            $origin = $req.Headers["Origin"]
            if ($req.Headers["X-Token"] -ne $token -or ($origin -and $origin -notmatch "^http://(localhost|127\.0\.0\.1):$Port$")) {
                Send-Response $ctx 403 "application/json" '{"ok":false,"error":"Not allowed. Reload the dashboard page."}'; continue
            }
            $reader = New-Object IO.StreamReader($req.InputStream, [Text.Encoding]::UTF8)
            $body = $reader.ReadToEnd() | ConvertFrom-Json
            $result = if ($path -eq "/api/retry") { Retry-Task $body } elseif ($path -eq "/api/open") { Open-Session $body } else { Start-Task $body }
            Send-Response $ctx 200 "application/json" ($result | ConvertTo-Json -Compress)
        } else {
            Send-Response $ctx 404 "text/plain" "Not found"
        }
    } catch {
        try { Send-Response $ctx 500 "application/json" (@{ ok = $false; error = "$_" } | ConvertTo-Json -Compress) } catch {}
    }
}
