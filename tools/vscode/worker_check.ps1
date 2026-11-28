# W0: is Node.js installed? (read-only)
. "$PSScriptRoot\worker_common.ps1"
Start-Transcript -Path "$LOGDIR\worker_check.log" -Force | Out-Null
"=== $(Get-Date) ==="
foreach ($c in 'node','npm','npx') { $p = Get-Command $c -ErrorAction SilentlyContinue; "$c : $(if ($p) { $p.Source } else { 'NOT FOUND' })" }
if (Get-Command node -ErrorAction SilentlyContinue) { node --version; npm --version }
"=== END ==="
Stop-Transcript | Out-Null
