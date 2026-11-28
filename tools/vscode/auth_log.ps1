# Read-only: Firebase / auth related logcat lines from the emulator.
. "$PSScriptRoot\common.ps1"
$out = "$LOGDIR\auth_logcat.log"
"=== $(Get-Date) ===" | Set-Content $out -Encoding UTF8
adb devices -l 2>&1 | Add-Content $out
adb shell getprop ro.product.model 2>&1 | Add-Content $out
"--- network on emulator ---" | Add-Content $out
adb shell "ping -c 2 -W 3 8.8.8.8" 2>&1 | Add-Content $out
adb shell "ping -c 2 -W 3 www.googleapis.com" 2>&1 | Add-Content $out
"--- logcat (filtered) ---" | Add-Content $out
adb logcat -d -v time 2>&1 | Select-String -Pattern 'Firebase|FirebaseApp|FirebaseAuth|FirebaseInit|flutter|GoogleApi|gms|Mlinzi|AndroidRuntime|CONFIGURATION_NOT_FOUND|initializeApp|PlatformException|E/' | Select-Object -Last 400 | ForEach-Object { "$_" } | Add-Content $out
"saved $out"
