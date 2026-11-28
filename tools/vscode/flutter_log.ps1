# Read-only: dump the recent flutter log lines from the emulator
. "$PSScriptRoot\common.ps1"
adb logcat -d -s flutter:* 2>&1 | Select-Object -Last 120 | Set-Content "$LOGDIR\flutter_logcat.log" -Encoding UTF8
"saved $LOGDIR\flutter_logcat.log"
