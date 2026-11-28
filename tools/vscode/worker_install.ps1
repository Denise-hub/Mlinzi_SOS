# W1: install Wrangler (Cloudflare's free CLI) for backend/worker and run its tests. No account needed.
. "$PSScriptRoot\worker_common.ps1"
Start-Transcript -Path "$LOGDIR\worker_install.log" -Force | Out-Null
"=== $(Get-Date) ==="
npm install --no-audit --no-fund 2>&1 | ForEach-Object { "$_" }
"--- worker tests ---"
npm test 2>&1 | Select-String -Pattern '^# (pass|fail)|^not ok' | ForEach-Object { "$_" }
"--- wrangler ---"
npx wrangler --version 2>&1 | ForEach-Object { "$_" }
"--- bundle check (no upload) ---"
npx wrangler deploy --dry-run --outdir .wrangler\dry 2>&1 | ForEach-Object { "$_" }
"=== END ==="
Stop-Transcript | Out-Null
