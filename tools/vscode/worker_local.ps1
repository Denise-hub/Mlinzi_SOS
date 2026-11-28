# W3: run the Worker in Cloudflare's local runtime (workerd) on this PC for ~60 s and probe it.
# Free, no account, nothing uploaded, no SMS (no Africa's Talking key is given to it).
. "$PSScriptRoot\worker_common.ps1"
$out = "$LOGDIR\worker_local.log"
"=== $(Get-Date) ===" | Set-Content $out
$p = Start-Process -FilePath "cmd.exe" -ArgumentList "/c npx wrangler dev --port 8787 --ip 127.0.0.1 > `"$LOGDIR\worker_local_dev.log`" 2>&1" -PassThru -WindowStyle Hidden
$ok = $false
for ($i = 0; $i -lt 40; $i++) { Start-Sleep 2; try { $h = Invoke-WebRequest -UseBasicParsing http://127.0.0.1:8787/health -TimeoutSec 3; $ok = $true; break } catch {} }
if ($ok) {
  "health: $($h.Content)" | Add-Content $out
  foreach ($case in @(
      @{ name = 'no token'; headers = @{} },
      @{ name = 'forged token'; headers = @{ Authorization = 'Bearer eyJhbGciOiJSUzI1NiIsImtpZCI6ImZha2UifQ.eyJzdWIiOiJ4In0.c2ln' } })) {
    try { Invoke-WebRequest -UseBasicParsing -Method Post -ContentType 'application/json' -Headers $case.headers -Body '{"data":{"alertId":"local-check-0000"}}' http://127.0.0.1:8787/sendSosAlert | Out-Null; "$($case.name): UNEXPECTEDLY ACCEPTED" | Add-Content $out }
    catch { $r = $_.Exception.Response; $body = (New-Object IO.StreamReader($r.GetResponseStream())).ReadToEnd(); "$($case.name): HTTP $($r.StatusCode.value__) $body" | Add-Content $out }
  }
  try { Invoke-WebRequest -UseBasicParsing -Method Post -Body 'id=x&status=Success' "http://127.0.0.1:8787/atDeliveryReport?token=wrong" | Out-Null; "dlr wrong token: UNEXPECTEDLY ACCEPTED" | Add-Content $out }
  catch { "dlr wrong token: HTTP $($_.Exception.Response.StatusCode.value__)" | Add-Content $out }
} else { "local worker did not start; see worker_local_dev.log" | Add-Content $out }
Get-CimInstance Win32_Process -Filter "Name='node.exe' OR Name='workerd.exe'" | Where-Object { $_.CommandLine -like '*wrangler*' -or $_.Name -eq 'workerd.exe' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
"=== END ===" | Add-Content $out
