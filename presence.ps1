#Requires -Version 5.1
<#
.SYNOPSIS
    Keeps your Windows PC awake when you step away.

.EXAMPLE
    .\presence.ps1

.EXAMPLE
    .\presence.ps1 -s 180 -c

.EXAMPLE
    .\presence.ps1 -m both -r 3 10
#>
[CmdletBinding()]
param(
    [Alias('s')]
    [ValidateRange(1, [int]::MaxValue)]
    [int] $Seconds = 300,

    [Alias('p')]
    [ValidateRange(1, 100)]
    [int] $Pixels = 1,

    [Alias('c')]
    [switch] $Circular,

    [Alias('m')]
    [ValidateSet('Mouse', 'Keyboard', 'Both', 'Scroll')]
    [string] $Mode = 'Mouse',

    [Alias('r')]
    [int[]] $Random,

    [Alias('a')]
    [switch] $Awake = $true,

    [Alias('t')]
    [int] $Timeout = 0
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Windows.Forms

Add-Type @"
using System;
using System.Runtime.InteropServices;

public static class PresenceNative
{
    [StructLayout(LayoutKind.Sequential)]
    private struct LASTINPUTINFO
    {
        public uint cbSize;
        public uint dwTime;
    }

    [DllImport("user32.dll")]
    private static extern bool GetLastInputInfo(ref LASTINPUTINFO plii);

    [DllImport("kernel32.dll", CharSet = CharSet.Auto, SetLastError = true)]
    public static extern uint SetThreadExecutionState(uint esFlags);

    [DllImport("user32.dll")]
    public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, UIntPtr dwExtraInfo);

    public const uint ES_CONTINUOUS = 0x80000000;
    public const uint ES_SYSTEM_REQUIRED = 0x00000001;
    public const uint ES_DISPLAY_REQUIRED = 0x00000002;
    public const uint MOUSEEVENTF_WHEEL = 0x0800;

    public static uint GetIdleTimeMs()
    {
        var info = new LASTINPUTINFO { cbSize = (uint)Marshal.SizeOf(typeof(LASTINPUTINFO)) };
        if (!GetLastInputInfo(ref info))
        {
            return 0;
        }

        return unchecked((uint)Environment.TickCount - info.dwTime);
    }

    public static void ScrollWheel(int amount)
    {
        mouse_event(MOUSEEVENTF_WHEEL, 0, 0, unchecked((uint)amount), UIntPtr.Zero);
    }
}
"@

function Get-Timestamp {
    (Get-Date).ToString('HH:mm:ss')
}

function Write-Status {
    param([string] $Message)
    Write-Host "$(Get-Timestamp) $Message"
}

function Test-RandomInterval {
    if (-not $Random -or $Random.Count -eq 0) {
        $script:RandomMin = 0
        $script:RandomMax = 0
        return $false
    }

    if ($Random.Count -ne 2) {
        throw 'Use -r with two numbers, e.g. -r 3,10'
    }

    $script:RandomMin = $Random[0]
    $script:RandomMax = $Random[1]

    if ($RandomMin -le 0 -or $RandomMax -le 0) {
        throw 'Both random numbers must be positive.'
    }

    if ($RandomMin -gt $RandomMax) {
        throw 'First number must be less than or equal to the second.'
    }

    return $true
}

function Get-CheckInterval {
    param([bool] $UseRandom)

    if ($UseRandom) {
        return Get-Random -Minimum $RandomMin -Maximum ($RandomMax + 1)
    }

    return $Seconds
}

function Invoke-KeepAwakeAction {
    param(
        [bool] $MoveMouse,
        [bool] $PressKeyboard,
        [bool] $Scroll,
        [int] $PixelCount,
        [bool] $UseCircular,
        [ref] $Direction
    )

    Write-Status 'Idle - keeping presence'

    if ($MoveMouse) {
        $position = [System.Windows.Forms.Cursor]::Position

        if ($UseCircular) {
            $deltaX = switch ($Direction.Value) { 0 { $PixelCount } 1 { 0 } 2 { -$PixelCount } 3 { 0 } }
            $deltaY = switch ($Direction.Value) { 0 { 0 } 1 { $PixelCount } 2 { 0 } 3 { -$PixelCount } }
            $Direction.Value = ($Direction.Value + 1) % 4
        }
        else {
            $deltaX = $PixelCount
            $deltaY = $PixelCount
        }

        $newPosition = [System.Drawing.Point]::new(
            $position.X + $deltaX,
            $position.Y + $deltaY
        )

        [System.Windows.Forms.Cursor]::Position = $newPosition
        Write-Status "Mouse -> ($($newPosition.X), $($newPosition.Y))"
    }

    if ($Scroll) {
        [PresenceNative]::ScrollWheel(-120)
        Write-Status 'Scrolled'
    }

    if ($PressKeyboard) {
        [System.Windows.Forms.SendKeys]::SendWait('+')
        Write-Status 'Shift pressed'
    }
}

function Set-ExecutionState {
    param([bool] $Enable)

    if (-not $Awake) {
        return
    }

    if ($Enable) {
        $flags = [PresenceNative]::ES_CONTINUOUS -bor
                 [PresenceNative]::ES_SYSTEM_REQUIRED -bor
                 [PresenceNative]::ES_DISPLAY_REQUIRED
        [void][PresenceNative]::SetThreadExecutionState($flags)
    }
    else {
        [void][PresenceNative]::SetThreadExecutionState([PresenceNative]::ES_CONTINUOUS)
    }
}

$useRandom = Test-RandomInterval
$moveMouse = $Mode -in @('Mouse', 'Both')
$pressKeyboard = $Mode -in @('Keyboard', 'Both')
$scroll = $Mode -eq 'Scroll'
$mouseDirection = 0
$startTime = Get-Date
$wasAway = $false

Write-Status '--------'
Write-Status 'presence running'

if ($moveMouse) {
    $pattern = if ($Circular) { ' (circle)' } else { '' }
    Write-Status "mouse$pattern, $Pixels px"
}

if ($scroll) { Write-Status 'scroll mode' }
if ($pressKeyboard) { Write-Status 'keyboard mode' }

if ($useRandom) {
    Write-Status "every $RandomMin-$RandomMax sec (random)"
}
else {
    Write-Status "every $Seconds sec when idle"
}

if ($Awake) { Write-Status 'sleep blocked' }
if ($Timeout -gt 0) { Write-Status "stops after $Timeout sec" }

Write-Status 'Ctrl+C to stop'
Write-Status '--------'

Set-ExecutionState -Enable $true

try {
    while ($true) {
        if ($Timeout -gt 0) {
            $elapsed = ((Get-Date) - $startTime).TotalSeconds
            if ($elapsed -ge $Timeout) {
                Write-Status "Stopped after $Timeout sec"
                break
            }
        }

        $idleSeconds = [math]::Floor([PresenceNative]::GetIdleTimeMs() / 1000)
        $isAway = $idleSeconds -ge $Seconds

        if ($isAway) {
            Invoke-KeepAwakeAction `
                -MoveMouse $moveMouse `
                -PressKeyboard $pressKeyboard `
                -Scroll $scroll `
                -PixelCount $Pixels `
                -UseCircular $Circular.IsPresent `
                -Direction ([ref]$mouseDirection)

            $wasAway = $true
        }
        elseif ($wasAway) {
            Write-Status 'You are back'
            $wasAway = $false
        }

        $delay = Get-CheckInterval -UseRandom $useRandom
        if ($useRandom) { Write-Status "wait $delay sec" }
        Start-Sleep -Seconds $delay
    }
}
finally {
    Set-ExecutionState -Enable $false
    Write-Status 'bye'
}
