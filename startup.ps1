#Requires -Version 5.1
<#
.SYNOPSIS
    Run presence.ps1 at Windows startup.

.EXAMPLE
    .\startup.ps1

.EXAMPLE
    .\startup.ps1 -Remove
#>
[CmdletBinding()]
param(
    [switch] $Remove,
    [string] $Args = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$TaskName = 'presence'
$ScriptPath = Join-Path $PSScriptRoot 'presence.ps1' | Resolve-Path

if ($Remove) {
    $existing = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
    if ($existing) {
        Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
        Write-Host "Removed '$TaskName' from startup."
    }
    else {
        Write-Host "Nothing to remove."
    }
    return
}

$actionArgs = @(
    '-NoProfile'
    '-WindowStyle', 'Hidden'
    '-ExecutionPolicy', 'Bypass'
    '-File', "`"$ScriptPath`""
)

if ($Args) {
    $actionArgs += $Args.Split(' ', [System.StringSplitOptions]::RemoveEmptyEntries)
}

$taskAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ($actionArgs -join ' ')
$taskTrigger = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$taskSettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable

$existing = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
if ($existing) {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
}

Register-ScheduledTask `
    -TaskName $TaskName `
    -Action $taskAction `
    -Trigger $taskTrigger `
    -Settings $taskSettings `
    -Description 'Keeps your PC awake when idle' | Out-Null

Write-Host "Added '$TaskName' to startup."
