# Run co-op, stealth and Arcane Surge locally. Print every RESULT and exit 1
# if any participant fails, times out or misses an expected outcome.
#   powershell -ExecutionPolicy Bypass -File tests\run_net_check.ps1
$ErrorActionPreference = 'Stop'
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
$project = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path $env:TEMP "kingdom_net_check"
New-Item -ItemType Directory -Force $outDir | Out-Null

# Check named outcomes, leaving variable health and timing data as diagnostics.
# Bryn must NOT be able to take Alda's item.
$checks = @(
    @{ Name = 'net_check'; Prefix = ''; Roles = 'host','a','b'
       All = 'players=3 roll_offered=true chat_seen=true camp_claimed=true raid_active=true raid_over=true raiders_left=0 weather_synced=true'
       host = 'sees_B_state=DOWNED sees_B_state_after_revive=MOVE drops_after_pickup=0 camp_claim=ok'
       a = 'starts_at_spawn=true got_won_item=true got_coins=true sees_bryn_pile=true kept_none_of_bryns_coins=true'
       b = 'starts_at_spawn=true stamina_used=true state=DOWNED state_after_revive=MOVE took_alda_item=false got_coins=true coins_back_after_alda_recovered=true' },
    @{ Name = 'net_stealth_check'; Prefix = 's_'; Roles = 'host','a'
       All = 'players=2'
       host = 'still_far_unnoticed=PASS sprint_heard_by_host_enemy=PASS crouch_still_unnoticed=PASS crouch_creep_unnoticed=PASS sneak_attack_multiplier=PASS coop_done=true'
       a = 'client_sees_suspicious=PASS client_eye_fighting=PASS' },
    @{ Name = 'net_surge_check'; Prefix = 'g_'; Roles = 'host','a'
       All = 'players=2'
       host = 'host_first_enemy_exact_primary=PASS host_second_enemy_exact_secondary=PASS host_player_in_lane_not_hit=PASS ' +
              'host_saw_channel_begin_once=PASS host_saw_hand_charge=PASS host_got_visual_wave_copy=PASS host_saw_release_end=PASS ' +
              'broken_no_damage=PASS broken_no_release_seen_by_host=PASS broken_host_sees_channel_cancel=PASS surge_done=true'
       a = 'client_nothing_paid_while_channelling=PASS client_cost_exactly_20_at_release=PASS client_cooldown_4s_at_release=PASS client_broken_cast_free=PASS' }
)

function Get-NetworkCheckErrors($check, $role, $results) {
    $fields = ($results -like "RESULT $role *") -split '\s+'
    if ($fields -contains 'timeout=true') { 'Godot timeout' }
    if ($fields -match '=FAIL$') { 'Failed assertion' }
    foreach ($expected in ($check.All + ' ' + $check[$role]) -split ' ') {
        if ($fields -notcontains $expected) { "Expected $expected" }
    }
}

$failed = $false
foreach ($check in $checks) {
    $procs = @{}
    foreach ($role in $check.Roles) {
        $log = Join-Path $outDir ($check.Prefix + $role)
        $arguments = @('--headless', '--path', "`"$project`"", '--script', 'res://tests/run.gd', '--', $check.Name, $role)
        $p = Start-Process -FilePath $godot -ArgumentList $arguments -WindowStyle Hidden -PassThru `
            -RedirectStandardOutput "$log.txt" -RedirectStandardError "$log.err"
        $null = $p.Handle  # Retain exit status even if a client finishes before the host.
        $procs[$role] = $p
        Start-Sleep -Seconds 2
    }
    foreach ($role in $check.Roles) {
        $log = Join-Path $outDir ($check.Prefix + $role)
        $p = $procs[$role]
        $issues = @()
        if (-not $p.WaitForExit(90000)) {
            $issues += 'Process timed out'
            $p.Kill()
        }
        $p.WaitForExit()  # Flush redirected output before reading either file.
        if ($p.ExitCode -ne 0) { $issues += "Exit code $($p.ExitCode)" }
        $p.Dispose()
        $results = @(Get-Content "$log.txt" | Where-Object { $_ -like 'RESULT *' })
        $results
        $issues += @(Get-NetworkCheckErrors $check $role $results)
        $issues += @(Get-Content "$log.err" | Where-Object { $_ -match 'ERROR|SCRIPT' } | Select-Object -First 10)
        if ($issues.Count) {
            $failed = $true
            foreach ($issue in $issues) { Write-Output "FAIL [$($check.Name) $role] $issue" }
        }
    }
}
if ($failed) { exit 1 }
