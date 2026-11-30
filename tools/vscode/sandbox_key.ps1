# S2: Sandbox API key -> FREE check against the Sandbox account endpoint -> store ONLY in the Sandbox gateway.
# Username is always "sandbox". The live gateway and its key are never touched. Nothing is written to files or logs.
. "$PSScriptRoot\worker_common.ps1"
"Sandbox key check (no SMS, no charge, Sandbox only)."
"A Windows password box is opening: paste the SANDBOX API key into the Password field (Ctrl+V), then OK."
$cred = Get-Credential -UserName 'sandbox' -Message "Africa's Talking SANDBOX API key (paste with Ctrl+V into Password). Sandbox only."
if (-not $cred) { "Cancelled. Nothing stored."; Read-Host "Press Enter to close"; exit }
$sec = $cred.Password
$b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
$k = ([Runtime.InteropServices.Marshal]::PtrToStringBSTR($b)).Trim()
[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b)
"Key: $($k.Length) characters (value not shown)."
$code = 0; $body = ''
try {
  $r = Invoke-WebRequest -UseBasicParsing -Uri "https://api.sandbox.africastalking.com/version1/user?username=sandbox" -Headers @{ apiKey = $k; Accept = 'application/json' }
  $code = [int]$r.StatusCode; $body = $r.Content
} catch {
  $resp = $_.Exception.Response
  if ($resp) { $code = [int]$resp.StatusCode; try { $body = (New-Object IO.StreamReader($resp.GetResponseStream())).ReadToEnd() } catch {} }
  else { "Could not reach the Sandbox: $($_.Exception.Message)" }
}
"Sandbox answered: HTTP $code"
$store = $false
if ($code -eq 200) { "ACCEPTED (Sandbox)."; $store = $true }
else {
  $flat = ($body -replace '\s+', ' '); "The account check did not accept it (HTTP $code). " + $flat.Substring(0, [Math]::Min(200, $flat.Length))
  "The Sandbox cannot text real phones or charge money, so the real Sandbox send can decide instead."
  $ans = Read-Host "Store it in the SANDBOX gateway anyway? Type y then Enter (n = store nothing)"
  if ($ans -match '^[yY]') { $store = $true }
}
if ($store) {
  "Storing it in the Sandbox gateway only..."
  $psi = New-Object System.Diagnostics.ProcessStartInfo 'cmd.exe', '/c npx wrangler secret put AT_API_KEY --env sandbox'
  $psi.UseShellExecute = $false; $psi.RedirectStandardInput = $true; $psi.WorkingDirectory = (Get-Location).Path
  $p = [System.Diagnostics.Process]::Start($psi); $p.StandardInput.Write($k); $p.StandardInput.Close(); $p.WaitForExit()
  if ($p.ExitCode -eq 0) { "Stored in mlinzi-sos-sandbox." } else { "Storing failed (exit $($p.ExitCode))." }
} else { "Nothing stored." }
$k = $null
Read-Host "Press Enter to close"
