[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$resolver = Join-Path $repoRoot 'skills\knowledge-capture\scripts\resolve-vault.ps1'
$tempBase = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath()).TrimEnd('\')
$testRoot = Join-Path $tempBase ("knowledge-capture-tests-" + [guid]::NewGuid().ToString('N'))
$vaultPath = Join-Path $testRoot 'Vault'
$configPath = Join-Path $testRoot 'knowledge-capture.json'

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
        [switch]$OmitWriteMode
    )

    $profile = [ordered]@{
        vaultPath = $vaultPath
        inboxPath = 'Inbox'
        indexPath = 'Dashboard/index.md'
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

    $json = $config | ConvertTo-Json -Depth 6
    [System.IO.File]::WriteAllText($configPath, $json, [System.Text.UTF8Encoding]::new($false))
}

try {
    New-Item -ItemType Directory -Path (Join-Path $vaultPath '.obsidian') -Force | Out-Null

    Write-TestConfig -WriteMode 'automatic_after_substantive_work'
    $automatic = & $resolver -ConfigPath $configPath | ConvertFrom-Json
    Assert-Equal 'automatic_after_substantive_work' $automatic.obsidianWriteMode 'automatic mode'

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

    'All resolve-vault tests passed.'
}
finally {
    $resolvedTestRoot = [System.IO.Path]::GetFullPath($testRoot)
    if ($resolvedTestRoot.StartsWith($tempBase + '\', [System.StringComparison]::OrdinalIgnoreCase) -and
        (Split-Path -Leaf $resolvedTestRoot) -like 'knowledge-capture-tests-*') {
        Remove-Item -LiteralPath $resolvedTestRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
