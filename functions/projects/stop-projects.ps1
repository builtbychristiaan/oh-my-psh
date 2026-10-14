function stop {
    param(
        [Parameter(Mandatory)]
        [ArgumentCompleter({
            param($commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters)
            $global:Projects.Keys | Where-Object { $_ -like "$wordToComplete*" } | Sort-Object
        })]
        [string]$ProjectName
    )

    if (-not (Test-ProjectAlias $ProjectName)) {
        Write-Host "Error: Invalid project alias '$ProjectName'" -ForegroundColor Red
        return
    }

    $projectPath = Expand-ProjectPath (Get-ProjectPath $ProjectName)
    if (-not (Test-Path $projectPath)) {
        Write-Error "Project path not found: $projectPath"
        return
    }

    $stopCommands = Get-ProjectStopCommands $ProjectName
    if ($stopCommands.Count -eq 0) {
        Write-Host "Error: No stop commands configured for '$ProjectName'" -ForegroundColor Red
        return
    }

    Set-Location $projectPath

    foreach ($command in $stopCommands) {
        Write-Host "Executing: $command" -ForegroundColor Magenta
        Invoke-Expression $command
        if ($LASTEXITCODE -ne 0) { return $LASTEXITCODE }
    }
}