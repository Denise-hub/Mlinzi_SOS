# Read-only: records Flutter + Firebase Auth log lines for 8 minutes while login / registration are tested.
. "$PSScriptRoot\common.ps1"
$out = "$LOGDIR\auth_record.log"
"=== recording started $(Get-Date) ===" | Set-Content $out -Encoding UTF8
$p = Start-Process -FilePath "$SDK\platform-tools\adb.exe" -NoNewWindow -PassThru `
  -ArgumentList @('logcat','-v','time','-T','1','flutter:I','FirebaseAuth:*','RecaptchaCallWrapper:*','FirebaseApp:*','FirebaseInitProvider:*','*:S') `
  -RedirectStandardOutput "$LOGDIR\auth_record_raw.log"
"recording for 8 minutes (pid $($p.Id))"
Start-Sleep 480
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
Get-Content "$LOGDIR\auth_record_raw.log" | Add-Content $out
"=== recording stopped $(Get-Date) ===" | Add-Content $out
"saved $out"
