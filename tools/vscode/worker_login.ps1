# W2: sign in to your free Cloudflare account (opens the browser). No secrets are logged.
. "$PSScriptRoot\worker_common.ps1"
npx wrangler login
npx wrangler whoami 2>&1 | Tee-Object -FilePath "$LOGDIR\worker_whoami.log"
Read-Host "Done. Press Enter to close"
