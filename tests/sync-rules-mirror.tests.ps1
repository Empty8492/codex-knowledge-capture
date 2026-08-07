[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$syncScript = Join-Path $repoRoot 'skills\knowledge-capture\scripts\sync-rules-mirror.ps1'
$tempBase = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath()).TrimEnd('\')
$testRoot = Join-Path $tempBase ('knowledge-capture-sync-tests-' + [guid]::NewGuid().ToString('N'))
$vaultPath = Join-Path $testRoot 'Vault'
$configPath = Join-Path $testRoot 'knowledge-capture.json'
$sourcePath = Join-Path $testRoot 'AGENTS.md'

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

try {
    New-Item -ItemType Directory -Path (Join-Path $vaultPath '.obsidian') -Force | Out-Null
    [System.IO.File]::WriteAllText($sourcePath, "# Global rules`n`nVersion 1`n", [System.Text.UTF8Encoding]::new($false))

    $config = [ordered]@{
        version = 1
        activeProfile = 'default'
        profiles = [ordered]@{
            default = [ordered]@{
                vaultPath = $vaultPath
                inboxPath = 'Inbox'
                indexPath = 'Dashboard/index.md'
                writeMode = 'explicit_only'
                rulesMirrorPath = 'AgentWorkflow/global-rules.md'
            }
        }
    }
    [System.IO.File]::WriteAllText(
        $configPath,
        ($config | ConvertTo-Json -Depth 6),
        [System.Text.UTF8Encoding]::new($false))

    $created = & $syncScript -SourcePath $sourcePath -ConfigPath $configPath | ConvertFrom-Json
    Assert-Equal 'created' $created.status 'first synchronization'
    Assert-Equal (Get-FileHash -Algorithm SHA256 -LiteralPath $sourcePath).Hash $created.sha256 'created hash'

    $unchanged = & $syncScript -SourcePath $sourcePath -ConfigPath $configPath | ConvertFrom-Json
    Assert-Equal 'unchanged' $unchanged.status 'unchanged synchronization'

    [System.IO.File]::WriteAllText($sourcePath, "# Global rules`n`nVersion 2`n", [System.Text.UTF8Encoding]::new($false))
    $updated = & $syncScript -SourcePath $sourcePath -ConfigPath $configPath | ConvertFrom-Json
    Assert-Equal 'updated' $updated.status 'updated synchronization'
    Assert-Equal (Get-FileHash -Algorithm SHA256 -LiteralPath $sourcePath).Hash (Get-FileHash -Algorithm SHA256 -LiteralPath $updated.targetPath).Hash 'final hash'
    Assert-Equal 0 @(Get-ChildItem -LiteralPath (Split-Path -Parent $updated.targetPath) -Filter '.rules-mirror-*.tmp').Count 'temporary file cleanup'

    'All rules mirror tests passed.'
}
finally {
    $resolvedTestRoot = [System.IO.Path]::GetFullPath($testRoot)
    if ($resolvedTestRoot.StartsWith($tempBase + '\', [System.StringComparison]::OrdinalIgnoreCase) -and
        (Split-Path -Leaf $resolvedTestRoot) -like 'knowledge-capture-sync-tests-*') {
        Remove-Item -LiteralPath $resolvedTestRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
