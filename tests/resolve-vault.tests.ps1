[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$resolver = Join-Path $repoRoot 'skills\knowledge-capture\scripts\resolve-vault.ps1'
$tempBase = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath()).TrimEnd('\')
$testRoot = Join-Path $tempBase ('knowledge-capture-tests-' + [guid]::NewGuid().ToString('N'))
$vaultPath = Join-Path $testRoot 'Vault'
$configPath = Join-Path $testRoot 'knowledge-capture.json'
$previousConfigEnvironment = $env:KNOWLEDGE_CAPTURE_CONFIG

function Assert-Equal {
    param(
        [Parameter(Mandatory = $true)]$Expected,
        [Parameter(Mandatory = $true)]$Actual,
        [Parameter(Mandatory = $true)][string]$Label
    )

    if ($Expected -ne $Actual) {
        throw "$Label expected '$Expected' but got '$Actual'."
    }
}

function Write-TestConfig {
    param(
        [AllowNull()][string]$WriteMode,
        [switch]$OmitWriteMode,
        [switch]$UseEscapingContentPath
    )

    $contentPaths = [ordered]@{
        project = if ($UseEscapingContentPath) { '..\Outside' } else { 'Project' }
        technical = 'Technical'
        learning = 'Learning'
        business = 'Business'
        troubleshooting = 'Troubleshooting'
        decision = 'Decision'
        agentWorkflow = 'AgentWorkflow'
    }
    $profile = [ordered]@{
        vaultPath = $vaultPath
        inboxPath = 'Inbox'
        indexPath = 'Dashboard/index.md'
        sourceRoots = @($testRoot)
        contentPaths = $contentPaths
        rulesMirrorPath = 'AgentWorkflow/global-rules.md'
    }
    if (-not $OmitWriteMode) {
        $profile.writeMode = $WriteMode
    }

    $config = [ordered]@{
        version = 1
        activeProfile = 'default'
        profiles = [ordered]@{
            default = $profile
        }
    }

    $json = $config | ConvertTo-Json -Depth 8
    [System.IO.File]::WriteAllText($configPath, $json, [System.Text.UTF8Encoding]::new($false))
}

try {
    New-Item -ItemType Directory -Path (Join-Path $vaultPath '.obsidian') -Force | Out-Null

    Write-TestConfig -WriteMode 'automatic_after_substantive_work'
    $automatic = & $resolver -ConfigPath $configPath | ConvertFrom-Json
    Assert-Equal 'automatic_after_substantive_work' $automatic.obsidianWriteMode 'automatic mode'
    Assert-Equal (Join-Path $vaultPath 'Business') $automatic.contentPaths.business 'business path'
    Assert-Equal (Join-Path $vaultPath 'AgentWorkflow\global-rules.md') $automatic.rulesMirrorPath 'rules mirror path'
    Assert-Equal $testRoot $automatic.sourceRoots[0] 'source root'

    $env:KNOWLEDGE_CAPTURE_CONFIG = $configPath
    $fromEnvironment = & $resolver | ConvertFrom-Json
    Assert-Equal $configPath $fromEnvironment.configPath 'environment config discovery'

    Write-TestConfig -OmitWriteMode
    $legacy = & $resolver -ConfigPath $configPath | ConvertFrom-Json
    Assert-Equal 'explicit_only' $legacy.obsidianWriteMode 'legacy fallback mode'

    Write-TestConfig -WriteMode 'disabled'
    $disabled = & $resolver -ConfigPath $configPath | ConvertFrom-Json
    Assert-Equal 'disabled' $disabled.obsidianWriteMode 'disabled mode'

    Write-TestConfig -WriteMode 'unexpected'
    $invalidModeRejected = $false
    try {
        & $resolver -ConfigPath $configPath | Out-Null
    }
    catch {
        $invalidModeRejected = $_.Exception.Message -like '*Unsupported Knowledge Capture writeMode*'
    }
    Assert-Equal $true $invalidModeRejected 'invalid mode rejection'

    Write-TestConfig -WriteMode 'explicit_only' -UseEscapingContentPath
    $escapingPathRejected = $false
    try {
        & $resolver -ConfigPath $configPath | Out-Null
    }
    catch {
        $escapingPathRejected = $_.Exception.Message -like '*resolves outside the vault*'
    }
    Assert-Equal $true $escapingPathRejected 'escaping content path rejection'

    'All resolve-vault tests passed.'
}
finally {
    $env:KNOWLEDGE_CAPTURE_CONFIG = $previousConfigEnvironment
    $resolvedTestRoot = [System.IO.Path]::GetFullPath($testRoot)
    if ($resolvedTestRoot.StartsWith($tempBase + '\', [System.StringComparison]::OrdinalIgnoreCase) -and
        (Split-Path -Leaf $resolvedTestRoot) -like 'knowledge-capture-tests-*') {
        Remove-Item -LiteralPath $resolvedTestRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
