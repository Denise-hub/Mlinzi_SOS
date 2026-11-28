# Read-only: locate the Pixel_7 AVD files
. "$PSScriptRoot\common.ps1"
Start-Transcript -Path "$LOGDIR\avd_diag.log" -Force | Out-Null
"--- env (process/user/machine) ---"
foreach ($v in 'HOME','ANDROID_AVD_HOME','ANDROID_SDK_HOME','ANDROID_USER_HOME','ANDROID_EMULATOR_HOME','ANDROID_HOME','ANDROID_SDK_ROOT') {
  "{0}: proc=[{1}] user=[{2}] machine=[{3}]" -f $v, [Environment]::GetEnvironmentVariable($v,'Process'), [Environment]::GetEnvironmentVariable($v,'User'), [Environment]::GetEnvironmentVariable($v,'Machine')
}
"--- ~/.android/avd (all items, hidden too) ---"
Get-ChildItem "$env:USERPROFILE\.android\avd" -Force | Select-Object Mode, LastWriteTime, Length, Name | Format-Table -AutoSize | Out-String -Width 200
"--- Pixel_7.avd contents ---"
Get-ChildItem "$env:USERPROFILE\.android\avd\Pixel_7.avd" -Force | Select-Object Mode, LastWriteTime, Length, Name | Format-Table -AutoSize | Out-String -Width 200
"--- search Pixel_7.ini / Pixel_7.avd elsewhere ---"
foreach ($root in "$env:USERPROFILE\.android", "$env:LOCALAPPDATA\Android", "$env:USERPROFILE\AppData\Roaming", "C:\Android", "D:\") {
  if (Test-Path $root) { Get-ChildItem $root -Recurse -Force -Depth 4 -ErrorAction SilentlyContinue -Include 'Pixel_7.ini','Pixel_7.avd','*.avd' | Select-Object FullName, LastWriteTime | Out-String -Width 250 }
}
"--- .android top ---"
Get-ChildItem "$env:USERPROFILE\.android" -Force | Select-Object Mode, LastWriteTime, Name | Format-Table -AutoSize | Out-String -Width 200
"=== END ==="
Stop-Transcript | Out-Null
