# W9: live Worker logs for 10 minutes (no secrets or phone numbers are logged by the Worker).
. "$PSScriptRoot\worker_common.ps1"
$out = "$LOGDIR\worker_tail.log"
"=== $(Get-Date) ===" | Set-Content $out
$p = Start-Process -FilePath "cmd.exe" -ArgumentList "/c npx wrangler tail mlinzi-sos --format pretty >> `"$out`" 2>&1" -PassThru -NoNewWindow
Start-Sleep -Seconds 600
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
Get-CimInstance Win32_Process -Filter "Name='node.exe'" | Where-Object { $_.CommandLine -like '*wrangler*tail*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
"=== END ===" | Add-Content $out
