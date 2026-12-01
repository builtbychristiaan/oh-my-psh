Function caffeinate {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Minutes
    )

    Clear-Host

    $endTime = if ($PSBoundParameters.ContainsKey('Minutes')) { (Get-Date).AddMinutes($Minutes) } else { $null }

    if ($endTime) {
        Write-Host "System is now being caffeinated until $($endTime.ToString('HH:mm:ss')). Press Ctrl+C to stop." -ForegroundColor Green
    }
    else {
        Write-Host "System is now being caffeinated. Press Ctrl+C to stop." -ForegroundColor Green
    }

    # NumLock via SendKeys resets the idle timer, but it also trips Discord's keyboard hook
    # and can dismiss notification toasts. A one-pixel mouse move updates the same Windows
    # idle timestamp (GetLastInputInfo) without sending a key, so Discord and Teams stay
    # active and desktop notifications still show.
    if (-not ('Caffeinate.Native' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

namespace Caffeinate {
    public static class Native {
        const uint INPUT_MOUSE = 0;
        const uint MOUSEEVENTF_MOVE = 0x0001;

        [StructLayout(LayoutKind.Sequential)]
        public struct POINT { public int X; public int Y; }

        [StructLayout(LayoutKind.Sequential)]
        struct MOUSEINPUT {
            public int dx, dy;
            public uint mouseData, dwFlags, time;
            public IntPtr dwExtraInfo;
        }

        // INPUT is a union. FieldOffset keeps the mouse fields aligned with the native layout
        // on both 32-bit and 64-bit PowerShell.
        [StructLayout(LayoutKind.Explicit)]
        struct INPUTUNION {
            [FieldOffset(0)] public MOUSEINPUT mi;
        }

        [StructLayout(LayoutKind.Sequential)]
        struct INPUT {
            public uint type;
            public INPUTUNION u;
        }

        [StructLayout(LayoutKind.Sequential)]
        struct LASTINPUTINFO {
            public uint cbSize;
            public uint dwTime;
        }

        [DllImport("user32.dll", SetLastError = true)]
        static extern uint SendInput(uint nInputs, INPUT[] pInputs, int cbSize);

        [DllImport("user32.dll")]
        static extern bool GetCursorPos(out POINT lpPoint);

        [DllImport("user32.dll")]
        static extern bool SetCursorPos(int x, int y);

        [DllImport("user32.dll")]
        static extern bool GetLastInputInfo(ref LASTINPUTINFO plii);

        // Seconds since the last real keyboard or mouse input in this session.
        public static uint IdleSeconds() {
            var info = new LASTINPUTINFO { cbSize = (uint)Marshal.SizeOf(typeof(LASTINPUTINFO)) };
            if (!GetLastInputInfo(ref info)) return 0;
            // Tick counts wrap. Unsigned subtraction stays correct across the wrap.
            return (unchecked((uint)Environment.TickCount) - info.dwTime) / 1000;
        }

        // Move one pixel, then put the cursor back so it does not drift.
        public static void Nudge() {
            POINT p;
            GetCursorPos(out p);

            var input = new INPUT[1];
            input[0].type = INPUT_MOUSE;
            input[0].u.mi.dx = 1;
            input[0].u.mi.dwFlags = MOUSEEVENTF_MOVE;
            SendInput(1, input, Marshal.SizeOf(typeof(INPUT)));

            SetCursorPos(p.X, p.Y);
        }
    }
}
'@
    }

    # Check every 30 seconds. Nudge only after 60 seconds of real inactivity, so the cursor
    # is left alone while you are actually using the PC. The nudge itself counts as input,
    # which restarts the idle clock. The next check that sees 60 seconds idle nudges again,
    # so the gap between nudges is about 60 seconds and at most about 90.
    # Teams goes Away after ~5 minutes and Discord goes Idle after ~10, so this stays under both.
    # Windows also treats the move as activity, which keeps the PC and the display caffeinated.
    while (-not $endTime -or (Get-Date) -lt $endTime) {
        if ([Caffeinate.Native]::IdleSeconds() -ge 60) {
            [Caffeinate.Native]::Nudge()
        }

        Start-Sleep -Seconds 30
    }

    if ($endTime) {
        Write-Host "Caffeinate finished after $Minutes minute(s)." -ForegroundColor Yellow
    }
}
