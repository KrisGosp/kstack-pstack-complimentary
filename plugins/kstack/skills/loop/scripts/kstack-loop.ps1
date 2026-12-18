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
  The most lead or plan sessions to start before stopping. Default 10.
#>
param(
  [int]$MaxSteps = 10,
  [string]$PermissionMode = "auto"
)

$ErrorActionPreference = "Stop"
$stateDir = ".kstack"
$nextFile = Join-Path $stateDir "next.json"
$logFile  = Join-Path $stateDir "loop.log"
New-Item -ItemType Directory -Force -Path $stateDir | Out-Null

# A headless session ends its turn while its subagents still run in the
# background, and claude -p wakes it when they finish. By default it only waits
# 10 minutes, then kills them, so a lead whose builder takes longer ends with
# no report. Wait up to 2 hours instead. Not 0 (forever): a dev server left
# running in the background would hang the loop.
if (-not $env:CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS) {
  $env:CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS = "7200000"
}

function Log($text) {
  $line = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $text"
  Write-Host $line
  Add-Content -Path $logFile -Value $line -Encoding UTF8
}

function Run-Claude($prompt) {
  # Each call is a new, top-level session, so leads can spawn their own subagents.
  # Out-Host sends claude's output to the screen. Without it, PowerShell would
  # return the printed text together with the exit code, and every run would
  # look like a failure.
  & claude -p $prompt --permission-mode $PermissionMode | Out-Host
  return $LASTEXITCODE
}

if (-not (Test-Path "docs/PROJECT.md")) {
  Log "No docs/PROJECT.md. Run /kstack:manager by hand first; intake needs you."
  exit 1
}

for ($step = 1; $step -le $MaxSteps; $step++) {
  Remove-Item -ErrorAction SilentlyContinue $nextFile

  Log "Step $step - manager"
  $code = Run-Claude "/kstack:manager auto"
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
  $code = Run-Claude $next.prompt
  if ($code -ne 0) { Log "$($next.kind) session failed (exit $code). Usage limit or error. Stopping."; exit 1 }
}

Log "Reached $MaxSteps steps without a stop. Stopping so you can look."
exit 0
