[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$readmePath = Join-Path $repoRoot 'README.md'
$skillPath = Join-Path $repoRoot 'skills\knowledge-capture\SKILL.md'
$lifecyclePath = Join-Path $repoRoot 'skills\knowledge-capture\references\project-lifecycle.md'
$configurationPath = Join-Path $repoRoot 'skills\knowledge-capture\references\configuration.md'
$usagePath = Join-Path $repoRoot 'docs\usage.md'
$templatesPath = Join-Path $repoRoot 'docs\templates.md'

$requiredFiles = @(
    $readmePath,
    $skillPath,
    $lifecyclePath,
    $configurationPath,
    $usagePath,
    $templatesPath,
    (Join-Path $repoRoot 'skills\knowledge-capture\scripts\sync-rules-mirror.ps1'),
    (Join-Path $repoRoot 'skills\knowledge-capture\scripts\register-rules-sync.ps1')
)
foreach ($file in $requiredFiles) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {
        throw "Required repository file is missing: $file"
    }
}

$datedMarkdownName = '(?m)`(?:YYYY-MM-DD|\d{4}-\d{2}-\d{2}) [^`\r\n]+\.md`'
foreach ($file in @($readmePath, $skillPath, $lifecyclePath)) {
    $content = Get-Content -LiteralPath $file -Raw -Encoding UTF8
    if ($content -match $datedMarkdownName) {
        throw "Dated Markdown filename example found in ${file}: $($Matches[0])"
    }
}

$skill = Get-Content -LiteralPath $skillPath -Raw -Encoding UTF8
if ($skill -notmatch 'MyApp [^`\r\n]+\.md' -and $skill -notmatch '稳定主题名') {
    throw 'The stable semantic filename rule is missing from SKILL.md.'
}
if ($skill -notmatch '`created`' -or $skill -notmatch '`updated`') {
    throw 'SKILL.md must keep dates in YAML created and updated properties.'
}
if ($skill -notmatch '审查.*子 Agent' -or $skill -notmatch 'explicit_only') {
    throw 'SKILL.md must preserve review-agent capture with explicit approval boundaries.'
}

$machineConfigPath = Join-Path $repoRoot 'skills\knowledge-capture\assets\machine-config.example.json'
$machineConfig = Get-Content -LiteralPath $machineConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ($machineConfig.profiles.default.writeMode -ne 'explicit_only') {
    throw 'New machine configurations must default to explicit_only.'
}
if ($null -eq $machineConfig.profiles.default.contentPaths.business -or
    $null -eq $machineConfig.profiles.default.contentPaths.agentWorkflow) {
    throw 'Machine configuration must expose all extended content paths.'
}
if ([string]::IsNullOrWhiteSpace([string]$machineConfig.profiles.default.rulesMirrorPath)) {
    throw 'Machine configuration must demonstrate the managed rules mirror.'
}

$readme = Get-Content -LiteralPath $readmePath -Raw -Encoding UTF8
$configuration = Get-Content -LiteralPath $configurationPath -Raw -Encoding UTF8
foreach ($content in @($readme, $configuration)) {
    if ($content -notmatch '"writeMode": "explicit_only"') {
        throw 'User-facing configuration examples must default to explicit_only.'
    }
    if ($content -notmatch 'KNOWLEDGE_CAPTURE_CONFIG' -or $content -notmatch '\.knowledge-capture') {
        throw 'User-facing configuration must use the tool-neutral discovery mechanism.'
    }
}

$usage = Get-Content -LiteralPath $usagePath -Raw -Encoding UTF8
$templateGuide = Get-Content -LiteralPath $templatesPath -Raw -Encoding UTF8
if ($usage -notmatch '人工审核' -or $usage -notmatch '规则镜像' -or $usage -notmatch '迁移 Vault') {
    throw 'The usage guide must cover approval, mirroring, and migration.'
}
foreach ($template in @(
    'troubleshooting.md',
    'decision.md',
    'data-api-contract.md',
    'operations.md',
    'project-handoff.md',
    'code-command.md',
    'learning-concept.md',
    'business-domain.md',
    'agent-workflow.md',
    'source-digest.md',
    'source-conversion.md'
)) {
    if ($templateGuide -notmatch [regex]::Escape($template)) {
        throw "Template guide is missing: $template"
    }
}

$legacyBrand = -join @([char]99, [char]111, [char]100, [char]101, [char]120)
$legacyPatterns = @(
    $legacyBrand,
    ($legacyBrand.ToUpper() + '_HOME'),
    ('.' + $legacyBrand),
    ($legacyBrand + '_runtime'),
    ($legacyBrand + '-knowledge-capture')
)
$textExtensions = @('.md', '.ps1', '.json', '.yaml', '.yml')
$repositoryFiles = @(Get-ChildItem -LiteralPath $repoRoot -Recurse -Force -File | Where-Object {
    $_.FullName -notlike "$repoRoot\.git\*" -and $_.Extension -in $textExtensions
})
foreach ($file in $repositoryFiles) {
    $content = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
    foreach ($pattern in $legacyPatterns) {
        if ($content.IndexOf($pattern, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
            throw "Tool-specific legacy branding remains in $($file.FullName)."
        }
    }
}

'All skill contract tests passed.'
