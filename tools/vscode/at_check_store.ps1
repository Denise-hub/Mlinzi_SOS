# W5c: FREE check of Africa's Talking live credentials, then (only if accepted) store them in Cloudflare.
# Calls the account-info endpoint (no SMS, no charge). Values are typed by you, kept only in memory,
# never written to a file or log, and sent to Wrangler without any added space or line break.
. "$PSScriptRoot\worker_common.ps1"
function Put-Secret($name, $value) {
  $psi = New-Object System.Diagnostics.ProcessStartInfo 'cmd.exe', "/c npx wrangler secret put $name"
  $psi.UseShellExecute = $false; $psi.RedirectStandardInput = $true; $psi.WorkingDirectory = (Get-Location).Path
  $p = [System.Diagnostics.Process]::Start($psi); $p.StandardInput.Write($value); $p.StandardInput.Close(); $p.WaitForExit()
  return $p.ExitCode
}
"Free credentials check (no SMS is sent)."
$u = (Read-Host "Africa's Talking username of the LIVE app").Trim()
$sec = Read-Host "Live API key (hidden)" -AsSecureString
$b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
$k = ([Runtime.InteropServices.Marshal]::PtrToStringBSTR($b)).Trim()
[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b)
if ($u -ieq 'sandbox') { "Note: 'sandbox' is the test username; a live key needs your live app's username." }
"Username: $($u.Length) characters. Key: $($k.Length) characters (value not shown)."
$code = 0; $body = ''
try {
  $r = Invoke-WebRequest -UseBasicParsing -Uri ("https://api.africastalking.com/version1/user?username=" + [uri]::EscapeDataString($u)) -Headers @{ apiKey = $k; Accept = 'application/json' }
  $code = [int]$r.StatusCode; $body = $r.Content
} catch {
  $resp = $_.Exception.Response
  if ($resp) { $code = [int]$resp.StatusCode; try { $body = (New-Object IO.StreamReader($resp.GetResponseStream())).ReadToEnd() } catch {} }
  else { "Could not reach Africa's Talking: $($_.Exception.Message)" }
}
"Africa's Talking answered: HTTP $code"
if ($code -eq 200) {
  try { $bal = ($body | ConvertFrom-Json).UserData.balance } catch { $bal = '?' }
  "ACCEPTED. Account balance: $bal"
  $ans = Read-Host "Store this username and key in Cloudflare now? (y/n)"
  if ($ans -match '^[yY]') {
    $e1 = Put-Secret 'AT_USERNAME' $u
    $e2 = Put-Secret 'AT_API_KEY' $k
    if ($e1 -eq 0 -and $e2 -eq 0) { "Both stored." } else { "Storing failed (exit $e1 / $e2)." }
  } else { "Nothing stored." }
} else {
  "REFUSED. Africa's Talking said: " + ($body -replace '\s+', ' ').Substring(0, [Math]::Min(200, ($body -replace '\s+', ' ').Length))
  "Nothing stored. Check: the username is the live app's username shown in the dashboard, and the key was generated in that same app (a new key cancels the old one)."
}
$k = $null; $u = $null
Read-Host "Press Enter to close"
