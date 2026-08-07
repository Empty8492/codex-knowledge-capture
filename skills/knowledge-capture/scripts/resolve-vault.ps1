[CmdletBinding()]
param(
    [string]$Profile,
    [string]$ConfigPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($ConfigPath)) {
    if (-not [string]::IsNullOrWhiteSpace($env:KNOWLEDGE_CAPTURE_CONFIG)) {
        $ConfigPath = $env:KNOWLEDGE_CAPTURE_CONFIG
    }
    else {
        $knowledgeCaptureHome = if (-not [string]::IsNullOrWhiteSpace($env:KNOWLEDGE_CAPTURE_HOME)) {
            $env:KNOWLEDGE_CAPTURE_HOME
        }
        else {
            Join-Path ([Environment]::GetFolderPath('UserProfile')) '.knowledge-capture'
        }

        $ConfigPath = Join-Path $knowledgeCaptureHome 'knowledge-capture.json'
    }
}

$resolvedConfigPath = [System.IO.Path]::GetFullPath(
    [Environment]::ExpandEnvironmentVariables($ConfigPath))
if (-not (Test-Path -LiteralPath $resolvedConfigPath -PathType Leaf)) {
    throw "Knowledge Capture machine config was not found: $resolvedConfigPath"
}

$config = Get-Content -LiteralPath $resolvedConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ($config.version -ne 1) {
    throw "Unsupported Knowledge Capture machine config version: $($config.version)"
}

$profileName = if (-not [string]::IsNullOrWhiteSpace($Profile)) {
    $Profile
}
else {
    [string]$config.activeProfile
}

if ([string]::IsNullOrWhiteSpace($profileName)) {
    throw 'No profile was requested and activeProfile is empty.'
}

$profileProperty = $config.profiles.PSObject.Properties[$profileName]
if ($null -eq $profileProperty) {
    throw "Knowledge Capture profile does not exist: $profileName"
}

$profileConfig = $profileProperty.Value
$writeMode = if ($null -ne $profileConfig.PSObject.Properties['writeMode']) {
    [string]$profileConfig.writeMode
}
else {
    'explicit_only'
}

$supportedWriteModes = @(
    'automatic_after_substantive_work',
    'explicit_only',
    'disabled'
)
if ($writeMode -notin $supportedWriteModes) {
    throw "Unsupported Knowledge Capture writeMode for profile '$profileName': $writeMode"
}

$expandedVaultPath = [Environment]::ExpandEnvironmentVariables([string]$profileConfig.vaultPath)
if (-not [System.IO.Path]::IsPathRooted($expandedVaultPath)) {
    throw "vaultPath must be absolute: $expandedVaultPath"
}

$vaultPath = [System.IO.Path]::GetFullPath($expandedVaultPath).TrimEnd(
    [System.IO.Path]::DirectorySeparatorChar,
    [System.IO.Path]::AltDirectorySeparatorChar)
if (-not (Test-Path -LiteralPath $vaultPath -PathType Container)) {
    throw "Obsidian vault directory does not exist: $vaultPath"
}
if (-not (Test-Path -LiteralPath (Join-Path $vaultPath '.obsidian') -PathType Container)) {
    throw "The configured directory is not an initialized Obsidian vault: $vaultPath"
}

function Resolve-PathInsideVault {
    param(
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [Parameter(Mandatory = $true)][string]$Label
    )

    if ([string]::IsNullOrWhiteSpace($RelativePath) -or [System.IO.Path]::IsPathRooted($RelativePath)) {
        throw "$Label must be a non-empty path relative to the vault."
    }

    $resolved = [System.IO.Path]::GetFullPath((Join-Path $vaultPath $RelativePath))
    $vaultPrefix = $vaultPath + [System.IO.Path]::DirectorySeparatorChar
    if (-not $resolved.StartsWith($vaultPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "$Label resolves outside the vault: $RelativePath"
    }

    return $resolved
}

$inboxRelativePath = [string]$profileConfig.inboxPath
$indexRelativePath = [string]$profileConfig.indexPath
$inboxPath = Resolve-PathInsideVault -RelativePath $inboxRelativePath -Label 'inboxPath'
$indexPath = Resolve-PathInsideVault -RelativePath $indexRelativePath -Label 'indexPath'

$defaultContentPaths = [ordered]@{
    project = '02_Projects_项目资料'
    technical = '03_Technical_技术资料'
    learning = '04_Learning_学习资料'
    business = '05_Business_业务知识'
    troubleshooting = '06_Troubleshooting_故障案例'
    decision = '07_Decisions_决策方案'
    agentWorkflow = '08_AI_Workflows_AI与工作流'
}
$contentRelativePaths = [ordered]@{}
$contentPaths = [ordered]@{}
foreach ($key in $defaultContentPaths.Keys) {
    $relativePath = if (
        $null -ne $profileConfig.PSObject.Properties['contentPaths'] -and
        $null -ne $profileConfig.contentPaths.PSObject.Properties[$key]
    ) {
        [string]$profileConfig.contentPaths.$key
    }
    else {
        [string]$defaultContentPaths[$key]
    }

    $contentRelativePaths[$key] = $relativePath
    $contentPaths[$key] = Resolve-PathInsideVault -RelativePath $relativePath -Label "contentPaths.$key"
}

$sourceRoots = @()
if ($null -ne $profileConfig.PSObject.Properties['sourceRoots']) {
    foreach ($sourceRoot in @($profileConfig.sourceRoots)) {
        $expandedSourceRoot = [Environment]::ExpandEnvironmentVariables([string]$sourceRoot)
        if (-not [System.IO.Path]::IsPathRooted($expandedSourceRoot)) {
            throw "sourceRoots entries must be absolute: $expandedSourceRoot"
        }
        $sourceRoots += [System.IO.Path]::GetFullPath($expandedSourceRoot).TrimEnd('\', '/')
    }
}

$rulesMirrorRelativePath = $null
$rulesMirrorPath = $null
if ($null -ne $profileConfig.PSObject.Properties['rulesMirrorPath']) {
    $rulesMirrorRelativePath = [string]$profileConfig.rulesMirrorPath
    $rulesMirrorPath = Resolve-PathInsideVault -RelativePath $rulesMirrorRelativePath -Label 'rulesMirrorPath'
}

[pscustomobject]@{
    configPath = $resolvedConfigPath
    profile = $profileName
    vaultPath = $vaultPath
    inboxRelativePath = $inboxRelativePath
    inboxPath = $inboxPath
    indexRelativePath = $indexRelativePath
    indexPath = $indexPath
    indexExists = Test-Path -LiteralPath $indexPath -PathType Leaf
    obsidianWriteMode = $writeMode
    sourceRoots = $sourceRoots
    contentRelativePaths = [pscustomobject]$contentRelativePaths
    contentPaths = [pscustomobject]$contentPaths
    rulesMirrorRelativePath = $rulesMirrorRelativePath
    rulesMirrorPath = $rulesMirrorPath
} | ConvertTo-Json -Depth 6
