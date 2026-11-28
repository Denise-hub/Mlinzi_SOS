# Ends emulator processes only. The Pixel_7 AVD and its data are kept.
. "$PSScriptRoot\common.ps1"
Start-Transcript -Path "$LOGDIR\stop_emulator.log" -Force | Out-Null
"=== $(Get-Date) ==="
Get-CimInstance Win32_Process -Filter "Name='cmd.exe'" | Where-Object { $_.CommandLine -like '*mlinzi_sos\tools\claude\*' } | ForEach-Object { "closing old job-runner cmd $($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
# graceful shutdown first when the device answers
if ((adb devices 2>$null | Out-String) -match 'emulator-\d+\s+device') {
  'graceful: adb emu kill'; $j = Start-Job { adb emu kill }; Wait-Job $j -Timeout 15 | Out-Null; Remove-Job $j -Force
  for ($i=0; $i -lt 20 -and (Get-Process qemu-system-x86_64 -ErrorAction SilentlyContinue); $i++) { Start-Sleep 1 }
}
Get-Process qemu-system-x86_64, emulator -ErrorAction SilentlyContinue | ForEach-Object { "stopping $($_.ProcessName) $($_.Id)"; Stop-Process -Id $_.Id -Force }
Start-Sleep 3
Exec-Native adb kill-server; Exec-Native adb start-server
"--- remaining ---"
Get-Process qemu-system-x86_64, emulator -ErrorAction SilentlyContinue
Exec-Native adb devices -l
"=== END ==="
Stop-Transcript | Out-Null
