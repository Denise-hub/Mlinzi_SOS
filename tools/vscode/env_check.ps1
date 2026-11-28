. "$PSScriptRoot\common.ps1"
Start-Transcript -Path "$LOGDIR\env_check.log" -Force | Out-Null
"=== $(Get-Date) ==="
"SDK=$SDK"; "FLUTTER=$FLUTTER"
"--- flutter ---"; Exec-Native flutter --version
"--- dart ---"; Exec-Native dart --version
"--- adb ---"; Exec-Native adb version
"--- emulator ---"; Exec-Native emulator -version
"--- avds ---"; Exec-Native emulator -list-avds
"--- cmdline-tools ---"; Get-ChildItem "$SDK\cmdline-tools" -ErrorAction SilentlyContinue | Select-Object Name
"--- adb devices ---"; Exec-Native adb devices -l
"--- emulator processes ---"
Get-Process qemu-system-x86_64, emulator, adb -ErrorAction SilentlyContinue | Select-Object Id, ProcessName, StartTime, Responding, @{n='MB';e={[int]($_.WorkingSet64/1MB)}} | Format-Table -AutoSize | Out-String
"--- cmd windows (old job runner?) ---"
Get-CimInstance Win32_Process -Filter "Name='cmd.exe'" | Select-Object ProcessId, CommandLine | Format-Table -AutoSize | Out-String
"--- Pixel_7 config ---"
"ANDROID_AVD_HOME=$env:ANDROID_AVD_HOME ANDROID_USER_HOME=$env:ANDROID_USER_HOME"
Get-ChildItem "$env:USERPROFILE\.android\avd" -ErrorAction SilentlyContinue | Select-Object Name | Out-String
Get-ChildItem "$env:USERPROFILE\.android\avd" -Filter config.ini -Recurse -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName; Get-Content $_.FullName | Select-String 'gpu|ramSize|lcd|skin|image.sysdir|tag|AvdId' | Out-String }
"--- display / GPU ---"
Get-CimInstance Win32_VideoController | Select-Object Name, DriverVersion, CurrentHorizontalResolution, CurrentVerticalResolution | Format-List | Out-String
Add-Type -AssemblyName System.Windows.Forms; [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
"--- VS Code extensions ---"; Exec-Native code --list-extensions
"--- flutter doctor ---"; Exec-Native flutter doctor -v
"=== END ==="
Stop-Transcript | Out-Null
