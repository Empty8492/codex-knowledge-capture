[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$SourcePath,
    [string]$TaskName = 'KnowledgeCapture-SyncRules',
    [ValidateRange(1, 60)][int]$IntervalMinutes = 1,
    [string]$Profile,
    [string]$ConfigPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$resolvedSourcePath = [System.IO.Path]::GetFullPath(
    [Environment]::ExpandEnvironmentVariables($SourcePath))
if (-not (Test-Path -LiteralPath $resolvedSourcePath -PathType Leaf)) {
    throw "Rules source file was not found: $resolvedSourcePath"
}

$syncScript = Join-Path $PSScriptRoot 'sync-rules-mirror.ps1'
$arguments = @(
    '-NoProfile',
    '-ExecutionPolicy Bypass',
    "-File `"$syncScript`"",
    "-SourcePath `"$resolvedSourcePath`""
)
if (-not [string]::IsNullOrWhiteSpace($Profile)) {
    $arguments += "-Profile `"$Profile`""
}
if (-not [string]::IsNullOrWhiteSpace($ConfigPath)) {
    $resolvedConfigPath = [System.IO.Path]::GetFullPath(
        [Environment]::ExpandEnvironmentVariables($ConfigPath))
    $arguments += "-ConfigPath `"$resolvedConfigPath`""
}
$taskCommand = 'powershell.exe ' + ($arguments -join ' ')

& schtasks.exe /Create /TN $TaskName /TR $taskCommand /SC MINUTE /MO $IntervalMinutes /F | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Failed to register scheduled task '$TaskName' (exit code $LASTEXITCODE)."
}

[pscustomobject]@{
    taskName = $TaskName
    intervalMinutes = $IntervalMinutes
    sourcePath = $resolvedSourcePath
    command = $taskCommand
} | ConvertTo-Json -Depth 3
