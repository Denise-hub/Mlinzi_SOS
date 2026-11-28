# Starts the existing Pixel_7 AVD in its own window with the chosen GPU mode, then waits for boot.
param([string]$Gpu = 'angle_indirect')
. "$PSScriptRoot\common.ps1"
Start-Transcript -Path "$LOGDIR\start_emulator.log" -Force | Out-Null
"=== $(Get-Date)  gpu=$Gpu ==="
if (Get-Process qemu-system-x86_64 -ErrorAction SilentlyContinue) { "An emulator is already running - run 'Mlinzi: Stop emulator' first."; adb devices -l; Stop-Transcript | Out-Null; exit 1 }
Start-Process -FilePath "$SDK\emulator\emulator.exe" -ArgumentList @('-avd','Pixel_7','-gpu',$Gpu,'-no-snapshot-load','-no-boot-anim') -RedirectStandardOutput "$LOGDIR\emulator_stdout.log" -RedirectStandardError "$LOGDIR\emulator_stderr.log"
"HOME=$env:HOME  ANDROID_AVD_HOME=$env:ANDROID_AVD_HOME"
Start-Sleep 8
if (-not (Get-Process qemu-system-x86_64 -ErrorAction SilentlyContinue)) { 'EMULATOR EXITED:'; Get-Content "$LOGDIR\emulator_stdout.log" | Out-Host; Stop-Transcript | Out-Null; exit 1 }
Exec-Native adb wait-for-device
$t0 = Get-Date
while ((adb shell getprop sys.boot_completed 2>$null | Out-String).Trim() -ne '1') {
  if (((Get-Date) - $t0).TotalSeconds -gt 300) { 'BOOT_TIMEOUT'; break }
  Start-Sleep 3
}
"BOOT_COMPLETED after $([int]((Get-Date)-$t0).TotalSeconds)s"
Exec-Native adb shell input keyevent KEYCODE_WAKEUP
Exec-Native adb shell wm dismiss-keyguard
Exec-Native adb shell svc power stayon true
Exec-Native adb shell input keyevent KEYCODE_HOME
Exec-Native adb devices -l
Exec-Native adb shell getprop ro.hardware.egl
adb shell dumpsys SurfaceFlinger 2>&1 | Select-String -Pattern 'GLES|EGL' | Select-Object -First 4 | Out-Host
"=== END ==="
Stop-Transcript | Out-Null
