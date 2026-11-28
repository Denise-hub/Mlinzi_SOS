# Read-only: last-run config of Pixel_7 and Recycle Bin search
. "$PSScriptRoot\common.ps1"
Start-Transcript -Path "$LOGDIR\avd_diag2.log" -Force | Out-Null
$A = "$env:USERPROFILE\.android\avd\Pixel_7.avd"
"--- emu-launch-params.txt ---"; Get-Content "$A\emu-launch-params.txt" | Out-Host
"--- user-settings.ini ---"; Get-Content "$A\user-settings.ini" | Out-Host
"--- quickbootChoice.ini ---"; Get-Content "$A\quickbootChoice.ini" | Out-Host
"--- hardware-qemu.ini ---"; Get-Content "$A\hardware-qemu.ini" | Out-Host
"--- Medium_Phone.avd ---"; Get-ChildItem "$env:USERPROFILE\.android\avd\Medium_Phone.avd" -Force | Select-Object Name, Length, LastWriteTime | Out-String | Out-Host
"--- system images ---"; Get-ChildItem "$SDK\system-images" -Recurse -Depth 2 -Directory | Select-Object FullName | Out-String -Width 200 | Out-Host
"--- Recycle Bin ---"
$rb = (New-Object -ComObject Shell.Application).NameSpace(10)
$rb.Items() | Where-Object { $_.Name -match 'Pixel|config|Medium|\.ini|avd' } | ForEach-Object { "{0} | {1} | {2}" -f $_.Name, $rb.GetDetailsOf($_,1), $rb.GetDetailsOf($_,2) } | Out-Host
"=== END ==="
Stop-Transcript | Out-Null
