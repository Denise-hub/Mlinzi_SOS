# Read-only: copy of the app database + SOS-related logcat lines, for tracing an alert's status.
# Nothing is sent and nothing on the emulator is changed.
. "$PSScriptRoot\common.ps1"
$out = "$LOGDIR\sos_trace.log"
$pkg = 'com.mlinzi.mlinzi_sos'
$dbdir = Join-Path $LOGDIR 'db_copy'
New-Item -ItemType Directory -Force -Path $dbdir | Out-Null
"=== $(Get-Date) ===" | Set-Content $out -Encoding UTF8
foreach ($f in @('mlinzi_sos.db','mlinzi_sos.db-wal','mlinzi_sos.db-shm','mlinzi_sos.db-journal')) {
  cmd /c "adb exec-out run-as $pkg cat databases/$f > `"$dbdir\$f`" 2>nul"
}
cmd /c "adb exec-out run-as $pkg cat shared_prefs/FlutterSharedPreferences.xml > `"$dbdir\prefs.xml`" 2>nul"
"--- databases dir ---" | Add-Content $out
adb shell "run-as $pkg ls -la databases" 2>&1 | ForEach-Object { "$_" } | Add-Content $out
"--- WorkManager jobs ---" | Add-Content $out
adb shell "dumpsys jobscheduler $pkg" 2>&1 | Select-String -Pattern 'JOB #|Satisfied|Unsatisfied|run time|Pending|RUNNING' | ForEach-Object { "$_" } | Select-Object -First 40 | Add-Content $out
"--- logcat (app + SMS + WorkManager) ---" | Add-Content $out
adb logcat -d -v time 2>&1 | Select-String -Pattern 'flutter|Mlinzi|SmsKit|SmsManager|WM-|SosQueue|cloud_functions|FirebaseFunctions|AndroidRuntime' | ForEach-Object { "$_" } | Select-Object -Last 1500 | Add-Content $out
"saved $out"
