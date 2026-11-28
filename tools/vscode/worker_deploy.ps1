# W4: DEPLOY the Worker to Cloudflare (free plan). Run only after Denise approves.
. "$PSScriptRoot\worker_common.ps1"
Start-Transcript -Path "$LOGDIR\worker_deploy.log" -Force | Out-Null
"=== $(Get-Date) ==="
npm test 2>&1 | Select-String -Pattern '^# (pass|fail)|^not ok' | ForEach-Object { "$_" }
npx wrangler deploy 2>&1 | ForEach-Object { "$_" }
"=== END ==="
Stop-Transcript | Out-Null
Read-Host "Press Enter to close"
