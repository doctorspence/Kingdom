# Run from Windows PowerShell. Isolate every profile in the ignored build folder.
# Logs and disposable saves remain there for inspection.
param([string]$Godot = 'Godot_v4.7.2-stable_win64_console.exe')
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$work = Join-Path $project 'build\save-checks'
$originalProfile = $env:APPDATA
$engine = (Get-Command $Godot -CommandType Application).Source

function Start-SaveCheck([string]$profile, [string]$name, [string[]]$options) {
    $env:APPDATA = Join-Path $work $profile
    New-Item -ItemType Directory -Force -Path $env:APPDATA | Out-Null
    $log = Join-Path $work "$profile-$name"
    $arguments = @('--headless', '--path', "`"$project`"", '--script', 'res://tests/run.gd', '--', $name) + $options
    $proc = Start-Process -FilePath $engine -WindowStyle Hidden -ArgumentList $arguments -PassThru `
        -RedirectStandardOutput "$log.log" -RedirectStandardError "$log.err"
    $null = $proc.Handle
    return @{ Process = $proc; Log = $log }
}

function Complete-SaveCheck($run) {
    $proc = $run.Process
    $log = $run.Log
    if (-not $proc.WaitForExit(300000)) {
        $proc.Kill()
        throw "Timed out at $log"
    }
    $proc.WaitForExit()
    Get-Content "$log.log" | Select-String '^(PASS|FAIL|Realm save check complete)'
    if ($proc.ExitCode -ne 0 -or (Select-String -Path "$log.err" -Pattern '^(SCRIPT )?ERROR:')) {
        throw "Check failed. Inspect $log.log and $log.err"
    }
    $proc.Dispose()
}

try {
    Complete-SaveCheck (Start-SaveCheck solo save_check @())
    foreach ($scenario in 'leave', 'disconnect', 'travel') {
        $server = Start-SaveCheck "host-$scenario" guest_save_check @('host', $scenario)
        Start-Sleep -Seconds 2
        $client = Start-SaveCheck "guest-$scenario" guest_save_check @('guest', $scenario)
        Complete-SaveCheck $server
        Complete-SaveCheck $client
    }
    Complete-SaveCheck (Start-SaveCheck solo realm_save_check @('--nointro'))
} finally {
    $env:APPDATA = $originalProfile
}
