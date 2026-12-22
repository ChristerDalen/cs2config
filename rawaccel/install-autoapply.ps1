# Applies rawaccel/settings.json to the Raw Accel driver now and at every Windows sign-in.
#
# Usage (from the repo folder):
#   powershell -ExecutionPolicy Bypass -File .\rawaccel\install-autoapply.ps1 -RawAccelDir "C:\path\to\RawAccel"

param(
    [Parameter(Mandatory)] [string] $RawAccelDir
)

$ErrorActionPreference = 'Stop'

$writer = Join-Path $RawAccelDir 'writer.exe'
if (-not (Test-Path $writer)) { throw "writer.exe not found in $RawAccelDir. Install Raw Accel first." }

# Read-only copy, so changes in the Raw Accel app don't affect it.
$locked = Join-Path $RawAccelDir 'settings-locked.json'
if (Test-Path $locked) { Set-ItemProperty $locked -Name IsReadOnly -Value $false }
Copy-Item (Join-Path $PSScriptRoot 'settings.json') $locked -Force
Set-ItemProperty $locked -Name IsReadOnly -Value $true

$name      = 'Raw Accel - apply locked settings'
$user      = "$env:USERDOMAIN\$env:USERNAME"
$action    = New-ScheduledTaskAction -Execute $writer -Argument "`"$locked`"" -WorkingDirectory $RawAccelDir
$trigger   = New-ScheduledTaskTrigger -AtLogOn -User $user
$trigger.Delay = 'PT10S'
$settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 2)
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited

Register-ScheduledTask -TaskName $name -Description 'Applies settings-locked.json to the Raw Accel driver at every sign-in.' `
    -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Force | Out-Null

Start-ScheduledTask -TaskName $name
Write-Host 'Done: Raw Accel settings applied now and at every sign-in.'
