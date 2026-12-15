#requires -Version 7.4
[CmdletBinding()]
param([ValidateRange(0,23)][int]$Hour = 9)
$ErrorActionPreference = 'Stop'
$name = 'WebbWallpaper'
$app = "$env:LOCALAPPDATA\WebbWallpaper\bin"
$pwsh = Join-Path $PSHOME 'pwsh.exe'
$user = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$command = "-NoLogo -NoProfile -NonInteractive -WindowStyle Hidden -File `"$app\Webb.ps1`""
$existing = Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
if ($existing -and ($existing.Actions.Arguments -ne $command -or $existing.State -eq 'Running')) {
    throw 'Conflicting or running scheduled task'
}
[IO.Directory]::CreateDirectory($app) | Out-Null
foreach ($file in 'Webb.ps1','Desktop.cs') {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $file) -Destination $app
}
$action = New-ScheduledTaskAction -Execute $pwsh -Argument $command -WorkingDirectory $app
$trigger = New-ScheduledTaskTrigger -Daily -At ([datetime]::Today.AddHours($Hour))
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 25)
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Principal $principal `
    -Settings $settings -Description 'Rotate ESA Webb photos across the desktop.' -Force
