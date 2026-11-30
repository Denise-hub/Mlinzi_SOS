# W6b: replace ONLY the live AT_API_KEY in the live gateway (mlinzi-sos), via a Windows password box
# (pasting works there). The live username is kept. Nothing is written to files or logs.
. "$PSScriptRoot\worker_common.ps1"
"A Windows password box is opening: paste your CURRENT LIVE API key into Password (Ctrl+V), then OK."
$cred = Get-Credential -UserName 'live-key' -Message "Africa's Talking LIVE API key (paste with Ctrl+V into Password). Stored only in the live gateway."
if (-not $cred) { "Cancelled. Nothing stored."; Read-Host "Press Enter to close"; exit }
$b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($cred.Password)
$k = ([Runtime.InteropServices.Marshal]::PtrToStringBSTR($b)).Trim()
[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b)
"Key: $($k.Length) characters (value not shown)."
if ($k.Length -lt 40) { "That is too short for an API key. Nothing stored."; Read-Host "Press Enter to close"; exit }
$psi = New-Object System.Diagnostics.ProcessStartInfo 'cmd.exe', '/c npx wrangler secret put AT_API_KEY --env=""'
$psi.UseShellExecute = $false; $psi.RedirectStandardInput = $true; $psi.WorkingDirectory = (Get-Location).Path
$p = [System.Diagnostics.Process]::Start($psi); $p.StandardInput.Write($k); $p.StandardInput.Close(); $p.WaitForExit()
if ($p.ExitCode -eq 0) { "Stored in the live gateway (mlinzi-sos)." } else { "Storing failed (exit $($p.ExitCode))." }
$k = $null
Read-Host "Press Enter to close"
