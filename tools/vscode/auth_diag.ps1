# Read-only login diagnosis. Creates no account and changes no configuration.
. "$PSScriptRoot\common.ps1"
$root = Resolve-Path "$PSScriptRoot\..\.."
$out = "$LOGDIR\auth_diag.log"
"=== $(Get-Date) ===" | Set-Content $out -Encoding UTF8
$gs = Get-Content "$root\android\app\google-services.json" -Raw | ConvertFrom-Json
$key = $gs.client[0].api_key[0].current_key
"project_id=$($gs.project_info.project_id) app=$($gs.client[0].client_info.mobilesdk_app_id)" | Add-Content $out
"--- Firebase Auth probe (sign-in with an email that does not exist) ---" | Add-Content $out
$body = '{"email":"probe-does-not-exist@mlinzi.invalid","password":"not-a-real-password-1","returnSecureToken":true}'
try {
  $r = Invoke-WebRequest -UseBasicParsing -Method Post -Uri "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$key" `
       -Headers @{ 'X-Android-Package' = 'com.mlinzi.mlinzi_sos' } -ContentType 'application/json' -Body $body
  "HTTP $($r.StatusCode) $($r.Content)" | Add-Content $out
} catch {
  $resp = $_.Exception.Response
  if ($resp) { $sr = New-Object IO.StreamReader($resp.GetResponseStream()); "HTTP $([int]$resp.StatusCode) $($sr.ReadToEnd())" | Add-Content $out }
  else { "request failed: $($_.Exception.Message)" | Add-Content $out }
}
"--- clean app start ---" | Add-Content $out
adb logcat -c 2>&1 | Out-Null
adb shell am force-stop com.mlinzi.mlinzi_sos 2>&1 | Add-Content $out
adb shell monkey -p com.mlinzi.mlinzi_sos -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Start-Sleep 25
$appPid = (adb shell pidof com.mlinzi.mlinzi_sos 2>$null | Out-String).Trim()
"pid=$appPid" | Add-Content $out
adb logcat -d -v time 2>&1 | Select-String -Pattern 'flutter|Firebase|FirebaseApp|FirebaseInit|FirebaseAuth|MlinziSms|MlinziQueue|AndroidRuntime|DynamiteModule|GoogleApiManager|com\.mlinzi' | ForEach-Object { "$_" } | Add-Content $out
"=== END ===" | Add-Content $out
