[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$SourcePath,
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

$resolver = Join-Path $PSScriptRoot 'resolve-vault.ps1'
$resolverArguments = @{}
if (-not [string]::IsNullOrWhiteSpace($Profile)) {
    $resolverArguments.Profile = $Profile
}
if (-not [string]::IsNullOrWhiteSpace($ConfigPath)) {
    $resolverArguments.ConfigPath = $ConfigPath
}
$resolved = & $resolver @resolverArguments | ConvertFrom-Json
if ([string]::IsNullOrWhiteSpace([string]$resolved.rulesMirrorPath)) {
    throw "Profile '$($resolved.profile)' does not define rulesMirrorPath."
}

$targetPath = [System.IO.Path]::GetFullPath([string]$resolved.rulesMirrorPath)
$targetDirectory = Split-Path -Parent $targetPath
if (-not (Test-Path -LiteralPath $targetDirectory -PathType Container)) {
    New-Item -ItemType Directory -Path $targetDirectory | Out-Null
}

$sourceHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $resolvedSourcePath).Hash
$targetHash = if (Test-Path -LiteralPath $targetPath -PathType Leaf) {
    (Get-FileHash -Algorithm SHA256 -LiteralPath $targetPath).Hash
}
else {
    $null
}

$status = 'unchanged'
if ($sourceHash -ne $targetHash) {
    $temporaryPath = Join-Path $targetDirectory ('.rules-mirror-' + [guid]::NewGuid().ToString('N') + '.tmp')
    try {
        Copy-Item -LiteralPath $resolvedSourcePath -Destination $temporaryPath
        if ((Get-FileHash -Algorithm SHA256 -LiteralPath $temporaryPath).Hash -ne $sourceHash) {
            throw 'Temporary rules mirror failed SHA-256 verification.'
        }
        Move-Item -LiteralPath $temporaryPath -Destination $targetPath -Force
    }
    finally {
        if (Test-Path -LiteralPath $temporaryPath) {
            Remove-Item -LiteralPath $temporaryPath -Force
        }
    }
    $status = if ($null -eq $targetHash) { 'created' } else { 'updated' }
}

$finalHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $targetPath).Hash
if ($finalHash -ne $sourceHash) {
    throw 'Rules mirror SHA-256 does not match the source after synchronization.'
}

[pscustomobject]@{
    status = $status
    sourcePath = $resolvedSourcePath
    targetPath = $targetPath
    sha256 = $sourceHash
    profile = [string]$resolved.profile
} | ConvertTo-Json -Depth 3
