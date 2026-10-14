Function keep-awake {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Minutes
    )

    Clear-Host

    $endTime = if ($PSBoundParameters.ContainsKey('Minutes')) { (Get-Date).AddMinutes($Minutes) } else { $null }

    if ($endTime) {
        Write-Host "System is now being kept awake until $($endTime.ToString('HH:mm:ss')). Press Ctrl+C to stop." -ForegroundColor Green
    }
    else {
        Write-Host "System is now being kept awake. Press Ctrl+C to stop." -ForegroundColor Green
    }

    # Create a Windows Shell object to simulate keystrokes
    $WShell = New-Object -ComObject "Wscript.Shell"

    while (-not $endTime -or (Get-Date) -lt $endTime) {
        $WShell.SendKeys("{NumLock}")

        Start-Sleep -Seconds 60
    }

    if ($endTime) {
        Write-Host "Keep-awake finished after $Minutes minute(s)." -ForegroundColor Yellow
    }
}