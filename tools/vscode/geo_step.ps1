# Moves the emulator's simulated GPS ~250 m (toggles between two points in Nairobi),
# so the app's live location sharing sees movement. Changes only the emulator's
# simulated position; no app data or code is touched and nothing is sent by it.
. "$PSScriptRoot\common.ps1"
$state = Join-Path $LOGDIR 'geo_step.txt'
$n = if (Test-Path $state) { [int](Get-Content $state) } else { 0 }
$points = @(@('36.82190','-1.29210'), @('36.82420','-1.29340'))
$p = $points[$n % 2]
($n + 1) | Set-Content $state
adb emu geo fix $p[0] $p[1] 2>&1 | ForEach-Object { "$_" }
"$(Get-Date -Format HH:mm:ss) emulator GPS set to lat=$($p[1]) lon=$($p[0])" | Tee-Object -FilePath "$LOGDIR\geo_step.log" -Append
