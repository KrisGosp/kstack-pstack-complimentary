<#
.SYNOPSIS
  Runs the kstack manager and poteto-mode leads in turns, each in a fresh
  Claude Code session, until the manager says stop.

.DESCRIPTION
  Usually started by /kstack:loop. To run it by hand, from your project folder:
    & "<kstack plugin>\skills\loop\scripts\kstack-loop.ps1"

  Each step:
    1. Runs "/kstack:manager auto". The manager writes .kstack/next.json.
    2. If next.json says "run", starts a fresh session with its prompt.
    3. Goes back to 1. If it says "stop", prints why and exits.

  Logs go to .kstack/loop.log.

.PARAMETER MaxSteps
  The most plan, lead, fix or tester sessions to start before stopping. Default 30.

.PARAMETER MaxMinutes
  The longest one session may run. Then it is stopped and the manager decides
  how to go on. Default 45.
#>
param(
  [int]$MaxSteps = 30,
  [int]$MaxMinutes = 45,
  [string]$PermissionMode = "auto"
)

$ErrorActionPreference = "Stop"
$stateDir = ".kstack"
$nextFile = Join-Path $stateDir "next.json"
$logFile  = Join-Path $stateDir "loop.log"
$promptFile  = Join-Path $stateDir "prompt.txt"
$timeoutFile = Join-Path $stateDir "timeout.txt"
$sessionFile = Join-Path $stateDir "session.json"
$timedOut = 124
New-Item -ItemType Directory -Force -Path $stateDir | Out-Null

# A headless session ends its turn while its subagents still run in the
# background, and claude -p wakes it when they finish. By default it only waits
# 10 minutes, then kills them, so a lead whose builder takes longer ends with
# no report. Wait up to the session's time limit instead.
if (-not $env:CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS) {
  $env:CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS = "$($MaxMinutes * 60000)"
}

function Log($text) {
  $line = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $text"
  Write-Host $line
  Add-Content -Path $logFile -Value $line -Encoding UTF8
}

$env:KSTACK_MAX_MINUTES = "$MaxMinutes"
$claude = (Get-Command claude -CommandType Application | Select-Object -First 1).Source

# Tells the dashboard which session runs now, so it can follow the right log.
function Save-Session($state, $id, $kind, $pr) {
  $json = @{ state = $state; id = $id; kind = $kind; pr = $pr; pid = $PID; minutes = $MaxMinutes
    started = [DateTime]::UtcNow.ToString("o") } | ConvertTo-Json
  [IO.File]::WriteAllText((Join-Path (Get-Location).Path $sessionFile), $json)
}

function Run-Claude($prompt, $kind, $pr) {
  $id = [guid]::NewGuid().ToString()
  Save-Session "running" $id $kind $pr
  # Each call is a new, top-level session, so leads can spawn their own subagents.
  # The prompt goes in through a file (UTF-8, no BOM), and claude runs as its own
  # process, so it can be stopped with everything it started.
  $path = Join-Path (Get-Location).Path $promptFile
  [IO.File]::WriteAllText($path, $prompt, (New-Object Text.UTF8Encoding $false))
  $p = Start-Process -FilePath $claude -ArgumentList "-p", "--session-id", $id, "--permission-mode", $PermissionMode `
    -RedirectStandardInput $path -NoNewWindow -PassThru
  $null = $p.Handle  # without this, Windows PowerShell loses the exit code
  if (-not $p.WaitForExit($MaxMinutes * 60000)) {
    # cmd hides taskkill's messages: a child that is already gone is not an error.
    cmd /c "taskkill /PID $($p.Id) /T /F >nul 2>&1"
    $p.WaitForExit()
    return $timedOut
  }
  $p.WaitForExit()
  return $p.ExitCode
}

if (-not (Test-Path "docs/PROJECT.md")) {
  Log "No docs/PROJECT.md. Run /kstack:manager by hand first; intake needs you."
  exit 1
}

try {
for ($step = 1; $step -le $MaxSteps; $step++) {
  Remove-Item -ErrorAction SilentlyContinue $nextFile

  Log "Step $step - manager"
  $code = Run-Claude "/kstack:manager auto" "manager" ""
  if ($code -eq $timedOut) { Log "Manager session stopped after $MaxMinutes minutes. Stopping."; exit 1 }
  if ($code -ne 0) { Log "Manager session failed (exit $code). Usage limit or error. Stopping."; exit 1 }

  if (-not (Test-Path $nextFile)) { Log "Manager wrote no .kstack/next.json. Stopping."; exit 1 }
  try {
    $next = Get-Content -Raw -Encoding UTF8 $nextFile | ConvertFrom-Json
  } catch {
    Log "next.json is not valid JSON. Stopping."; exit 1
  }

  if ($next.status -eq "stop") {
    Log "STOP ($($next.reason)): $($next.summary)"
    foreach ($item in $next.for_user) { Log "  - $item" }
    exit 0
  }

  if ($next.status -ne "run" -or -not $next.prompt) {
    Log "next.json has no valid status or prompt. Stopping."; exit 1
  }

  Log "Step $step - $($next.kind) $($next.pr): $($next.why)"
  $code = Run-Claude $next.prompt $next.kind $next.pr
  if ($code -eq $timedOut) {
    Log "$($next.kind) $($next.pr) stopped after $MaxMinutes minutes. The manager decides how to go on."
    Set-Content -Path $timeoutFile -Encoding UTF8 -Value "$($next.kind) $($next.pr) stopped after $MaxMinutes minutes"
    continue
  }
  if ($code -ne 0) { Log "$($next.kind) session failed (exit $code). Usage limit or error. Stopping."; exit 1 }
}

Log "Reached $MaxSteps steps without a stop. Stopping so you can look."
exit 0
} finally { Save-Session "stopped" "" "" "" }
