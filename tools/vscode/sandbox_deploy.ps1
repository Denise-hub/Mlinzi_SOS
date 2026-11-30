# S1: deploy the SEPARATE Sandbox gateway (mlinzi-sos-sandbox). The live gateway is not touched.
. "$PSScriptRoot\worker_common.ps1"
$out = "$LOGDIR\sandbox_deploy.log"
"=== $(Get-Date) ===" | Out-File $out -Encoding utf8
cmd /c "npx wrangler deploy --env sandbox 2>&1" | Tee-Object -FilePath $out -Append
"=== END ===" | Out-File $out -Append -Encoding utf8
Read-Host "Press Enter to close"
