# Recreates ONLY the missing Pixel_7.ini and Pixel_7.avd\config.ini (approved by Denise, 27 Nov 2026).
# Values come from Pixel_7.avd\hardware-qemu.ini (last run 27 Nov 12:38). Never overwrites existing files.
. "$PSScriptRoot\common.ps1"
Start-Transcript -Path "$LOGDIR\repair_pixel7_config.log" -Force | Out-Null
$AVDROOT = "$env:USERPROFILE\.android\avd"
$AVD = "$AVDROOT\Pixel_7.avd"
$ini = "$AVDROOT\Pixel_7.ini"
$cfg = "$AVD\config.ini"
if (-not (Test-Path $ini)) {
@"
avd.ini.encoding=UTF-8
path=$AVD
path.rel=avd\Pixel_7.avd
target=android-36.1
"@ | Set-Content -Path $ini -Encoding ASCII
"created $ini" } else { "exists, left alone: $ini" }
if (-not (Test-Path $cfg)) {
@"
AvdId=Pixel_7
PlayStore.enabled=true
abi.type=x86_64
avd.ini.displayname=Pixel 7
avd.ini.encoding=UTF-8
disk.cachePartition=yes
disk.cachePartition.size=66MB
disk.dataPartition.size=6G
fastboot.forceColdBoot=no
fastboot.forceFastBoot=yes
hw.accelerometer=yes
hw.arc=false
hw.audioInput=yes
hw.battery=yes
hw.camera.back=virtualscene
hw.camera.front=emulated
hw.cpu.arch=x86_64
hw.cpu.ncore=4
hw.dPad=no
hw.device.manufacturer=Google
hw.device.name=pixel_7
hw.gps=yes
hw.gpu.enabled=yes
hw.gpu.mode=auto
hw.initialOrientation=portrait
hw.keyboard=yes
hw.lcd.density=420
hw.lcd.height=2400
hw.lcd.width=1080
hw.mainKeys=no
hw.ramSize=2048
hw.sdCard=yes
hw.sensors.orientation=yes
hw.sensors.proximity=yes
hw.trackBall=no
image.sysdir.1=system-images\android-36.1\google_apis_playstore\x86_64\
runtime.network.latency=none
runtime.network.speed=full
sdcard.size=512M
showDeviceFrame=no
skin.dynamic=yes
skin.name=1080x2400
skin.path=_no_skin
tag.display=Google Play
tag.id=google_apis_playstore
vm.heapSize=512
"@ | Set-Content -Path $cfg -Encoding ASCII
"created $cfg" } else { "exists, left alone: $cfg" }
"--- emulator -list-avds ---"; Exec-Native emulator -list-avds
"--- flutter emulators ---"; Exec-Native flutter emulators
"=== END ==="
Stop-Transcript | Out-Null
