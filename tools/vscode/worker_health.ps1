# W8: read-only checks of the deployed Worker: /health and an unauthenticated call (must be refused).
param([string]$Url = $env:MLINZI_WORKER_URL)
. "$PSScriptRoot\worker_common.ps1"
Start-Transcript -Path "$LOGDIR\worker_health.log" -Force | Out-Null
"=== $(Get-Date) ==="
if (-not $Url) { $m = Select-String -Path "$LOGDIR\worker_deploy.log" -Pattern 'https://[a-z0-9.-]+\.workers\.dev' | Select-Object -Last 1; if ($m) { $Url = $m.Matches[0].Value } }
"url: $Url"
try { (Invoke-WebRequest -UseBasicParsing "$Url/health").Content } catch { "health failed: $_" }
try { Invoke-WebRequest -UseBasicParsing -Method Post -ContentType 'application/json' -Body '{"data":{"alertId":"health-check-000000"}}' "$Url/sendSosAlert" | Out-Null; "UNEXPECTED: unauthenticated call accepted" } catch { "unauthenticated call refused: $($_.Exception.Response.StatusCode.value__)" }
"=== END ==="
Stop-Transcript | Out-Null
