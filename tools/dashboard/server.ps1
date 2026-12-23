# KINGDOM team dashboard: a small web server on this PC only (http://localhost:8765).
# Shows each agent and what it is working on, the Claude Code sessions in this project,
# and starts new background Claude Code sessions from the "New task" form.
# Start it with "Start dashboard.cmd" (double-click) or:
#   powershell -ExecutionPolicy Bypass -File tools/dashboard/server.ps1
# Stop it by closing its window (or Ctrl+C).
#
# Two Claude accounts (the orchestrator): accounts.json lists them. Each account is its own Claude Code
# folder (CLAUDE_CONFIG_DIR), so every `claude` call below runs with that account's folder. The page
# shows both accounts' sessions and agent runs together, and a task that stops on one account's usage
# limit is retried on the other account.
#
# Where the data comes from (Claude Code 2.1.33x; these are Claude Code's own files and may change):
#   agents   .claude/agents/*.md (name, model, description)
#   runs     <account folder>/projects/C--Users-reals-Documents-Kingdom*/<session>/subagents/agent-*.meta.json
#   sessions `claude agents --json --all` (once per account)
#   login    <account folder>/.claude.json (oauthAccount); the normal account keeps it in ~/.claude.json
#   new task `claude --bg -n <title> --agent <agent> --permission-mode <mode> <prompt>`
param([int]$Port = 8765)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$page = Join-Path $PSScriptRoot "index.html"
$token = [guid]::NewGuid().ToString("N")
$allowedModes = @("auto", "acceptEdits", "plan", "manual")
$script:sessionCache = $null
$script:sessionCacheAt = [datetime]::MinValue
$script:tailCache = @{}
# The whole /api/state answer is reused for a few seconds, so several open tabs don't queue up work.
$script:stateCache = $null
$script:stateCacheAt = [datetime]::MinValue

# ---- Accounts ----
$script:accounts = @()
foreach ($a in (Get-Content (Join-Path $PSScriptRoot "accounts.json") -Raw -Encoding UTF8 | ConvertFrom-Json).accounts) {
    $dir = "$($a.configDir)".Trim()
    if ($dir -like "~*") { $dir = Join-Path $env:USERPROFILE ($dir.Substring(1).TrimStart("/", "\")) }
    $folder = if ($dir) { $dir } else { Join-Path $env:USERPROFILE ".claude" }
    $loginFile = if ($dir) { Join-Path $dir ".claude.json" } else { Join-Path $env:USERPROFILE ".claude.json" }
    $script:accounts += [pscustomobject]@{ id = "$($a.id)"; label = "$($a.label)"; configDir = $dir; projects = Join-Path $folder "projects"; loginFile = $loginFile }
}
$defaultAccount = $script:accounts[0].id
$accountLabels = @{}
foreach ($a in $script:accounts) { $accountLabels[$a.id] = $a.label }

function Get-Account([string]$id) {
    if (-not $id) { $id = $defaultAccount }
    return ($script:accounts | Where-Object { $_.id -eq $id } | Select-Object -First 1)
}

function Set-AccountEnv($account) {
    # Points the next `claude` call at this account's folder.
    if ($account.configDir) { $env:CLAUDE_CONFIG_DIR = $account.configDir } else { Remove-Item Env:CLAUDE_CONFIG_DIR -ErrorAction SilentlyContinue }
}

function Invoke-Claude($account, [string[]]$cliArgs) {
    $oldEnv = $env:CLAUDE_CONFIG_DIR
    $oldPref = $ErrorActionPreference; $ErrorActionPreference = "Continue"
    try {
        Set-AccountEnv $account
        $out = (& claude @cliArgs 2>&1 | ForEach-Object { "$_" }) -join "`n"
        return @{ out = $out; code = $LASTEXITCODE }
    } finally {
        $ErrorActionPreference = $oldPref
        if ($oldEnv) { $env:CLAUDE_CONFIG_DIR = $oldEnv } else { Remove-Item Env:CLAUDE_CONFIG_DIR -ErrorAction SilentlyContinue }
    }
}

function Read-Login($account) {
    # Who this account's folder is signed in as (no network call; read from Claude Code's own file).
    try {
        $j = Get-Content $account.loginFile -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($j.oauthAccount -and $j.oauthAccount.accountUuid) { return "$($j.oauthAccount.displayName)" }
    } catch {}
    return $null
}

function Get-ProjectDirs {
    # This project's transcript folders in every account's folder, each tagged with its account.
    $list = @()
    foreach ($a in $script:accounts) {
        if (-not (Test-Path $a.projects)) { continue }
        foreach ($pd in Get-ChildItem $a.projects -Directory -Filter "C--Users-reals-Documents-Kingdom*") {
            $list += [pscustomobject]@{ dir = $pd; account = $a.id }
        }
    }
    return $list
}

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
    foreach ($p in Get-ProjectDirs) {
        foreach ($sd in Get-ChildItem $p.dir.FullName -Directory -ErrorAction SilentlyContinue) {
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
                    account = $p.account; accountLabel = $accountLabels[$p.account]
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
    foreach ($a in $script:accounts) {
        if (-not (Read-Login $a)) { continue }   # a signed-out account has no sessions to list
        try {
            $r = Invoke-Claude $a @("agents", "--json", "--all")
            foreach ($s in ($r.out | ConvertFrom-Json)) {
                if ("$($s.cwd)" -notmatch "Kingdom") { continue }
                $list += [pscustomobject]@{
                    sessionId = $s.sessionId; id = $s.id; name = $s.name; status = $s.status; kind = $s.kind
                    # "waiting" + waitingFor ("permission prompt", ...) = it is stuck until the owner answers it.
                    waitingFor = $s.waitingFor; state = $s.state
                    account = $a.id; accountLabel = $a.label
                    started = if ($s.startedAt) { [DateTimeOffset]::FromUnixTimeMilliseconds([int64]$s.startedAt).LocalDateTime.ToString("s") } else { "" }
                }
            }
        } catch {}
    }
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
    $account = Get-Account "$($body.account)"
    if (-not $title -or -not $prompt) { return @{ ok = $false; error = "Give the task a title and say what to do." } }
    if ($title.Length -gt 80) { return @{ ok = $false; error = "Title is too long (80 characters max)." } }
    if ($agent -and ($agents -notcontains $agent)) { return @{ ok = $false; error = "Unknown agent '$agent'." } }
    if ($allowedModes -notcontains $mode) { return @{ ok = $false; error = "Unknown permission mode '$mode'." } }
    if (-not $account) { return @{ ok = $false; error = "Unknown Claude account '$($body.account)'." } }
    if (-not (Read-Login $account)) { return @{ ok = $false; error = "$($account.label) isn't signed in to Claude Code on this PC yet. Press its Log in button at the top of the page first." } }

    # The orchestrator's note: which account this is, and what the other sessions are doing right now,
    # so two accounts working in the same folder don't edit the same files.
    $others = @(Get-Sessions | Where-Object { $_.status -and $_.status -ne "idle" } | ForEach-Object { "- $($_.name) (on $($_.accountLabel))" })
    $note = "You are running on the Claude account $($account.label). Both of the owner's Claude accounts work in this same folder at the same time, so check git status before editing, leave files you didn't change alone, and commit only your own files."
    if ($others.Count) { $note += "`nOther tasks running right now:`n" + ($others -join "`n") }
    $full = "Task from the KINGDOM dashboard (owner). Follow CLAUDE.md and KINGDOM_AGENT_WORKFLOW.md.`n$note`n`n$prompt"

    $cliArgs = @("--bg", "-n", $title, "--permission-mode", $mode)
    if ($agent) { $cliArgs += @("--agent", $agent) }
    $cliArgs += $full
    Push-Location $root
    try { $r = Invoke-Claude $account $cliArgs } finally { Pop-Location }
    $out = ($r.out -replace "\x1b\[[0-9;?]*[A-Za-z]", "" -replace "\s+", " ").Trim()
    $script:sessionCacheAt = [datetime]::MinValue
    $script:stateCacheAt = [datetime]::MinValue
    if ($r.code -ne 0) { return @{ ok = $false; error = "Claude Code ($($account.label)) said: $out" } }
    $m = [regex]::Match($out, "backgrounded\W+([0-9a-f]{6,})")
    $id = if ($m.Success) { $m.Groups[1].Value } else { "" }
    # tasks.log: one line per task started here (time, session id, agent, mode, title, retry of, account). Local only.
    Add-Content -Path (Join-Path $PSScriptRoot "tasks.log") -Encoding UTF8 -Value ("{0}`t{1}`t{2}`t{3}`t{4}`t{5}`t{6}" -f (Get-Date).ToString("s"), $id, $agent, $mode, $title, $retryOf, $account.id)
    # tasks/<id>.json keeps the full instructions so the task can be retried. Local only.
    if ($id) {
        $dir = Join-Path $PSScriptRoot "tasks"
        New-Item -ItemType Directory -Force $dir | Out-Null
        [IO.File]::WriteAllText((Join-Path $dir "$id.json"), (@{ title = $title; prompt = $prompt; agent = $agent; mode = $mode; retryOf = $retryOf; account = $account.id } | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))
    }
    $who = if ($agent) { $agent } else { "a normal session" }
    $what = if ($retryOf) { "Retry started as session $id" } else { "Session $id started" }
    return @{ ok = $true; output = "$what on $($account.label), led by $who. Open it from the page with its Open button." }
}

function Get-SavedTask([string]$id) {
    # The original title, instructions, agent, mode and account of a task started from this dashboard.
    if ($id -notmatch "^[0-9a-f]{6,}$") { return $null }
    $saved = Join-Path $PSScriptRoot "tasks\$id.json"
    if (Test-Path $saved) {
        $t = Get-Content $saved -Raw -Encoding UTF8 | ConvertFrom-Json
        if (-not $t.account) { $t | Add-Member -NotePropertyName account -NotePropertyValue $defaultAccount -Force }
        return $t
    }
    # Tasks started before instructions were saved: take them from the session's own transcript.
    $line = Get-Content (Join-Path $PSScriptRoot "tasks.log") -Encoding UTF8 | Where-Object { ($_ -split "`t")[1] -eq $id } | Select-Object -Last 1
    if (-not $line) { return $null }
    $f = $line -split "`t"
    $file = Get-ProjectDirs | ForEach-Object { Get-ChildItem $_.dir.FullName -Filter "$id*.jsonl" -ErrorAction SilentlyContinue } | Select-Object -First 1
    if (-not $file) { return $null }
    $prompt = ""
    foreach ($l in (Get-Content $file.FullName -TotalCount 40 -Encoding UTF8)) {
        if ($l -notmatch '"type":"user"') { continue }
        try { $c = ($l | ConvertFrom-Json).message.content } catch { continue }
        $text = if ($c -is [string]) { $c } else { (@($c) | Where-Object { $_.type -eq "text" } | ForEach-Object { $_.text }) -join "`n" }
        if ($text -match "Task from the KINGDOM dashboard") { $prompt = $text; break }
    }
    $prompt = ($prompt -replace "(?s)^Task from the KINGDOM dashboard \(owner\)\. Follow CLAUDE\.md and KINGDOM_AGENT_WORKFLOW\.md\.\s*", "" -replace "(?s)^You are running on the Claude account .*?(\r?\n\r?\n|$)", "").Trim()
    if (-not $prompt) { return $null }
    $acct = if ($f.Count -ge 7 -and $f[6]) { $f[6] } else { $defaultAccount }
    return [pscustomobject]@{ title = $f[4]; prompt = $prompt; agent = $f[2]; mode = $f[3]; account = $acct }
}

function Retry-Task($body) {
    $id = "$($body.id)"
    $task = Get-SavedTask $id
    if (-not $task) { return @{ ok = $false; error = "Can't find the original instructions for session $id. Start it again from the New task form." } }
    # The page says which account to retry on (the other one after a usage limit).
    if ($body.account) { $task.account = "$($body.account)" }
    if ($body.checkOnly) { return @{ ok = $true; task = $task } }   # shows what a retry would start, starts nothing
    return (Start-Task $task $id)
}

function Get-OtherAccount([string]$id) {
    # The first other account that is signed in; the same one if there is none.
    $other = $script:accounts | Where-Object { $_.id -ne $id -and (Read-Login $_) } | Select-Object -First 1
    if ($other) { return $other.id } else { return $id }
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
        $acct = if ($f.Count -ge 7 -and $f[6]) { $f[6] } else { $defaultAccount }
        $s = $byId[$f[1]]
        $info = Read-SessionTail $f[1]
        $last = if ($info.lastWrite) { $info.lastWrite } else { $f[0] }
        # A session counts as working only while Claude Code says it is busy. No process or no status = stopped.
        $waiting = $s -and $s.status -eq "waiting"
        $limited = $info.text -match "hit your .*limit|out of usage credits"
        $state = if ($limited) { "failed: usage limit" }
                 elseif ($waiting) { "needs you: " + $(if ($s.waitingFor) { $s.waitingFor } else { "an answer" }) }
                 elseif ($s -and $s.status -and $s.status -ne "idle") { "working" }
                 elseif ($s -and $s.status -eq "idle") { "finished" }
                 elseif ($info.assistantTurns -gt 0) { "stopped" }
                 else { "stopped before starting" }
        # Orchestrator: a task that ran out of usage on one account is retried on the other one.
        $retryOn = if ($limited) { Get-OtherAccount $acct } else { $acct }
        $runs += [pscustomobject]@{
            agent = $f[2]; task = $f[4]; model = ""; state = $state; depth = 0; startedBy = "the dashboard"
            session = "dashboard session $($f[1])"; started = $f[0]; lastActivity = $last; note = $info.text
            id = $f[1]; retriedAs = $retried[$f[1]]; needsYou = [bool]$waiting
            account = $acct; accountLabel = $accountLabels[$acct]; usageLimit = [bool]$limited
            retryAccount = $retryOn; retryAccountLabel = $accountLabels[$retryOn]
            canOpen = [bool]($f[1] -and $s)
            canRetry = ($state -notin @("working", "finished")) -and -not $waiting -and -not $retried[$f[1]]
        }
    }
    return $runs
}

function Get-AccountStatus($dashRuns, $sessions) {
    # One line per account for the top of the page: signed in, how many tasks are busy, last usage limit.
    $list = @()
    foreach ($a in $script:accounts) {
        $who = Read-Login $a
        $busy = @($sessions | Where-Object { $_.account -eq $a.id -and $_.status -and $_.status -ne "idle" }).Count
        $limit = $dashRuns | Where-Object { $_.account -eq $a.id -and $_.usageLimit } | Sort-Object lastActivity -Descending | Select-Object -First 1
        $limitedAt = ""
        # Claude's usage limits reset within about 5 hours, so an older limit no longer matters.
        if ($limit -and ((Get-Date) - [datetime]$limit.lastActivity).TotalHours -lt 5) { $limitedAt = $limit.lastActivity }
        $list += [pscustomobject]@{ id = $a.id; label = $a.label; signedIn = [bool]$who; signedInAs = "$who"; busy = $busy; limitedAt = $limitedAt }
    }
    return $list
}

function Read-SessionTail([string]$shortId) {
    # The session's own transcript: its last message and when it last wrote anything.
    $result = @{ text = ""; lastWrite = ""; assistantTurns = 0 }
    if (-not $shortId) { return $result }
    $file = Get-ProjectDirs | ForEach-Object { Get-ChildItem $_.dir.FullName -Filter "$shortId*.jsonl" -ErrorAction SilentlyContinue } |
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

function Open-Terminal($account, [string]$title, [string]$command) {
    # A new PowerShell window on this PC running a claude command as the given account.
    $title = $title -replace "[`"'``$]", ""
    $envPart = if ($account.configDir) { "`$env:CLAUDE_CONFIG_DIR = '$($account.configDir -replace "'", "''")'" } else { "Remove-Item Env:CLAUDE_CONFIG_DIR -ErrorAction SilentlyContinue" }
    Start-Process powershell.exe -WorkingDirectory $root -ArgumentList @("-NoExit", "-Command", "`$Host.UI.RawUI.WindowTitle = '$title'; $envPart; $command")
}

function Open-Session($body) {
    # Opens a new terminal window on this PC attached to a background session, so the owner
    # can answer its permission prompt or talk to it. Only ids Claude Code itself lists.
    $id = "$($body.id)"
    if ($id -notmatch "^[0-9a-f]{6,}$") { return @{ ok = $false; error = "Not a session id." } }
    $script:sessionCacheAt = [datetime]::MinValue
    $s = @(Get-Sessions) | Where-Object { $_.id -eq $id -and $_.kind -eq "background" } | Select-Object -First 1
    if (-not $s) { return @{ ok = $false; error = "Claude Code doesn't list a background session $id any more." } }
    Open-Terminal (Get-Account $s.account) "KINGDOM task: $($s.name) ($($s.accountLabel))" "claude attach $id"
    return @{ ok = $true; output = "Opened a terminal window for '$($s.name)' on $($s.accountLabel). Answer it there; closing the window leaves the task running in the background." }
}

function Start-Login($body) {
    # Opens a terminal where the owner signs this account in to Claude Code themselves (browser sign-in).
    $account = $script:accounts | Where-Object { $_.id -eq "$($body.account)" } | Select-Object -First 1
    if (-not $account) { return @{ ok = $false; error = "Unknown Claude account." } }
    Open-Terminal $account "Sign in: $($account.label)" "claude auth login"
    $script:stateCacheAt = [datetime]::MinValue
    return @{ ok = $true; output = "Opened a terminal to sign in $($account.label). Sign in there with that account's email; the page notices within a few seconds." }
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

# ---- Game wiki (tools/wiki) ----
# The wiki page is tools/wiki/index.html. Its data comes from tools/wiki/build_wiki_data.py, which reads
# the game's own files (data/enemies, data/classes...) each time, so the wiki is never out of date.
$wikiDir = Join-Path $root "tools\wiki"
$wikiPage = Join-Path $wikiDir "index.html"
$wikiProposals = Join-Path $wikiDir "proposals.json"
$script:wikiCache = $null
$script:wikiCacheAt = [datetime]::MinValue

function Get-WikiData {
    if ($script:wikiCache -and ((Get-Date) - $script:wikiCacheAt).TotalSeconds -lt 5) { return @{ ok = $true; json = $script:wikiCache } }
    $py = Get-Command python -ErrorAction SilentlyContinue
    if (-not $py) { $py = Get-Command py -ErrorAction SilentlyContinue }
    if (-not $py) { return @{ ok = $false; error = "Python isn't installed (or not on PATH), and the wiki needs it to read the game files." } }
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $py.Source
    $psi.Arguments = "-I `"$(Join-Path $wikiDir 'build_wiki_data.py')`""
    $psi.WorkingDirectory = $root
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
    $psi.CreateNoWindow = $true
    $p = [Diagnostics.Process]::Start($psi)
    $errTask = $p.StandardError.ReadToEndAsync()
    $outTask = $p.StandardOutput.ReadToEndAsync()
    # The server answers one request at a time, so never wait on Python for more than 30 s.
    if (-not $p.WaitForExit(30000)) { try { $p.Kill() } catch {}; return @{ ok = $false; error = "build_wiki_data.py took over 30 s and was stopped." } }
    $out = $outTask.Result
    if ($p.ExitCode -ne 0) { return @{ ok = $false; error = "build_wiki_data.py failed:`n$($errTask.Result)" } }
    $script:wikiCache = $out
    $script:wikiCacheAt = Get-Date
    return @{ ok = $true; json = $out }
}

$fileTypes = @{ ".png" = "image/png"; ".jpg" = "image/jpeg"; ".jpeg" = "image/jpeg"; ".webp" = "image/webp"; ".svg" = "image/svg+xml"; ".md" = "text/plain; charset=utf-8" }

function Send-ProjectFile($ctx, [string]$relPath) {
    # Pictures and .md documents from the project folder, read-only. Nothing outside the project,
    # nothing hidden (.git, .claude), and only the file types above.
    $ext = [IO.Path]::GetExtension($relPath).ToLowerInvariant()
    if (-not $fileTypes.ContainsKey($ext) -or $relPath -match '(^|[\\/])\.' ) { Send-Response $ctx 404 "text/plain" "Not found"; return }
    try { $full = [IO.Path]::GetFullPath((Join-Path $root $relPath)) } catch { Send-Response $ctx 404 "text/plain" "Not found"; return }
    if (-not $full.StartsWith($root + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $full -PathType Leaf)) {
        Send-Response $ctx 404 "text/plain" "Not found"; return
    }
    $bytes = [IO.File]::ReadAllBytes($full)
    $ctx.Response.StatusCode = 200
    $ctx.Response.ContentType = $fileTypes[$ext]
    $ctx.Response.Headers["Cache-Control"] = if ($ext -eq ".md") { "no-store" } else { "max-age=60" }
    $ctx.Response.Headers["X-Content-Type-Options"] = "nosniff"
    if ($ext -eq ".svg") { $ctx.Response.Headers["Content-Security-Policy"] = "script-src 'none'" }
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $ctx.Response.OutputStream.Close()
}

# ---- Video pipeline (tools/pipeline) ----
# The page is tools/pipeline/index.html and the board is tools/pipeline/pipeline.json.
# X-Rev is the file's save time: a page holding an older copy can't overwrite newer changes.
$videoPage = Join-Path $root "tools\pipeline\index.html"
$videoData = Join-Path $root "tools\pipeline\pipeline.json"

function Get-VideoRev { if (Test-Path $videoData) { "$((Get-Item $videoData).LastWriteTimeUtc.Ticks)" } else { "0" } }

function Save-Videos($ctx, [string]$text) {
    if ($ctx.Request.Headers["X-Rev"] -ne (Get-VideoRev)) { Send-Response $ctx 409 "text/plain" "The board changed since this page loaded it."; return }
    $parsed = $null
    try { $parsed = ConvertFrom-Json $text } catch {}
    if ($text.Length -gt 2000000 -or $null -eq $parsed -or $parsed.cards -isnot [array]) { Send-Response $ctx 400 "text/plain" "Not a video board."; return }
    $tmp = "$videoData.tmp"
    [IO.File]::WriteAllText($tmp, $text, (New-Object Text.UTF8Encoding $false))
    if (Test-Path $videoData) { [IO.File]::Replace($tmp, $videoData, [NullString]::Value) } else { [IO.File]::Move($tmp, $videoData) }
    $ctx.Response.Headers["X-Rev"] = Get-VideoRev
    Send-Response $ctx 200 "application/json" '{"ok":true}'
}

function Open-Video($ctx, [string]$text) {
    # Plays a card's video in the normal player. Only .mp4/.mov files on this PC's drives.
    $id = "$((ConvertFrom-Json $text).id)"
    $board = ConvertFrom-Json ([IO.File]::ReadAllText($videoData))
    $file = "$(($board.cards | Where-Object { $_.id -eq $id } | Select-Object -First 1).file)"
    if ($file -notmatch '^[A-Za-z]:[\\/].+\.(mp4|mov)$' -or -not (Test-Path -LiteralPath $file -PathType Leaf)) { Send-Response $ctx 404 "text/plain" "Can't find that video file."; return }
    Invoke-Item -LiteralPath $file
    Send-Response $ctx 200 "application/json" '{"ok":true}'
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$Port/")
$listener.Prefixes.Add("http://127.0.0.1:$Port/")
$listener.Start()
Write-Host "KINGDOM dashboard running at http://localhost:$Port  (close this window to stop it)"
Write-Host ("Accounts: " + (($script:accounts | ForEach-Object { "$($_.label) -> $(if ($_.configDir) { $_.configDir } else { '~\.claude' })" }) -join ";  "))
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
                $sessions = @(Get-Sessions)
                $dash = @(Read-DashboardRuns)
                $state = [pscustomobject]@{
                    now = (Get-Date).ToString("s")
                    accounts = @(Get-AccountStatus $dash $sessions)
                    agents = @(Read-Agents)
                    runs = @(@($dash) + @(Read-Runs) | Sort-Object lastActivity -Descending)
                    sessions = $sessions
                }
                $script:stateCache = $state | ConvertTo-Json -Depth 5 -Compress
                $script:stateCacheAt = Get-Date
            }
            Send-Response $ctx 200 "application/json" $script:stateCache
        } elseif ($req.HttpMethod -eq "GET" -and ($path -eq "/wiki" -or $path -eq "/wiki/")) {
            $html = [IO.File]::ReadAllText($wikiPage).Replace("__TOKEN__", $token)
            Send-Response $ctx 200 "text/html; charset=utf-8" $html
        } elseif ($req.HttpMethod -eq "GET" -and $path -eq "/api/wiki") {
            $w = Get-WikiData
            if ($w.ok) { Send-Response $ctx 200 "application/json; charset=utf-8" $w.json } else { Send-Response $ctx 500 "text/plain; charset=utf-8" $w.error }
        } elseif ($req.HttpMethod -eq "GET" -and $path -eq "/api/wiki/proposals") {
            $json = if (Test-Path $wikiProposals) { [IO.File]::ReadAllText($wikiProposals) } else { "[]" }
            Send-Response $ctx 200 "application/json; charset=utf-8" $json
        } elseif ($req.HttpMethod -eq "GET" -and ($path -eq "/videos" -or $path -eq "/videos/")) {
            Send-Response $ctx 200 "text/html; charset=utf-8" ([IO.File]::ReadAllText($videoPage).Replace("__TOKEN__", $token))
        } elseif ($req.HttpMethod -eq "GET" -and $path -eq "/api/videos") {
            $ctx.Response.Headers["X-Rev"] = Get-VideoRev
            $json = if (Test-Path $videoData) { [IO.File]::ReadAllText($videoData) } else { '{"cards":[]}' }
            Send-Response $ctx 200 "application/json; charset=utf-8" $json
        } elseif ($req.HttpMethod -eq "POST" -and ($path -in @("/api/videos", "/api/videos/open"))) {
            $origin = $req.Headers["Origin"]
            if ($req.Headers["X-Token"] -ne $token -or ($origin -and $origin -notmatch "^http://(localhost|127\.0\.0\.1):$Port$")) {
                Send-Response $ctx 403 "text/plain" "Not allowed. Reload the page."; continue
            }
            $text = (New-Object IO.StreamReader($req.InputStream, [Text.Encoding]::UTF8)).ReadToEnd()
            if ($path -eq "/api/videos") { Save-Videos $ctx $text } else { Open-Video $ctx $text }
        } elseif ($req.HttpMethod -eq "GET" -and $path.StartsWith("/files/")) {
            Send-ProjectFile $ctx ([Uri]::UnescapeDataString($path.Substring(7)))
        } elseif ($req.HttpMethod -eq "POST" -and $path -eq "/api/wiki/proposals") {
            $origin = $req.Headers["Origin"]
            if ($req.Headers["X-Token"] -ne $token -or ($origin -and $origin -notmatch "^http://(localhost|127\.0\.0\.1):$Port$")) {
                Send-Response $ctx 403 "text/plain" "Not allowed. Reload the wiki page."; continue
            }
            $reader = New-Object IO.StreamReader($req.InputStream, [Text.Encoding]::UTF8)
            $text = $reader.ReadToEnd()
            # Only a list of {id, field, from, to...} changes, kept small.
            $parsed = $null
            try { $parsed = ConvertFrom-Json $text } catch {}
            if ($text.Length -gt 200000 -or -not $text.TrimStart().StartsWith("[") -or ($null -eq $parsed -and $text.Trim() -ne "[]")) {
                Send-Response $ctx 400 "text/plain" "Not a list of changes."; continue
            }
            [IO.File]::WriteAllText($wikiProposals, $text, (New-Object Text.UTF8Encoding $false))
            Send-Response $ctx 200 "application/json" '{"ok":true}'
        } elseif ($req.HttpMethod -eq "POST" -and ($path -in @("/api/task", "/api/retry", "/api/open", "/api/login"))) {
            $origin = $req.Headers["Origin"]
            if ($req.Headers["X-Token"] -ne $token -or ($origin -and $origin -notmatch "^http://(localhost|127\.0\.0\.1):$Port$")) {
                Send-Response $ctx 403 "application/json" '{"ok":false,"error":"Not allowed. Reload the dashboard page."}'; continue
            }
            $reader = New-Object IO.StreamReader($req.InputStream, [Text.Encoding]::UTF8)
            $body = $reader.ReadToEnd() | ConvertFrom-Json
            $result = switch ($path) {
                "/api/retry" { Retry-Task $body }
                "/api/open"  { Open-Session $body }
                "/api/login" { Start-Login $body }
                default      { Start-Task $body }
            }
            Send-Response $ctx 200 "application/json" ($result | ConvertTo-Json -Compress)
        } else {
            Send-Response $ctx 404 "text/plain" "Not found"
        }
    } catch {
        try { Send-Response $ctx 500 "application/json" (@{ ok = $false; error = "$_" } | ConvertTo-Json -Compress) } catch {}
    }
}
