. "$PSScriptRoot\common.ps1"
$WORKER = (Resolve-Path "$PSScriptRoot\..\..\backend\worker").Path
Set-Location $WORKER
