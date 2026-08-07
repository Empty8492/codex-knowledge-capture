[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$skillPath = Join-Path $repoRoot 'skills\knowledge-capture\SKILL.md'
$baseTemplatePath = Join-Path $repoRoot 'skills\knowledge-capture\assets\note-template.md'
$templateRoot = Join-Path $repoRoot 'skills\knowledge-capture\assets\note-templates'
$skill = Get-Content -LiteralPath $skillPath -Raw -Encoding UTF8
$baseTemplate = Get-Content -LiteralPath $baseTemplatePath -Raw -Encoding UTF8

$requiredFields = @(
    'title',
    'created',
    'updated',
    'source',
    'origin_type',
    'capture_mode',
    'project',
    'project_path',
    'status',
    'knowledge_type',
    'validity',
    'confidentiality',
    'tags',
    'keywords',
    'source_paths'
)
foreach ($field in $requiredFields) {
    if ($baseTemplate -notmatch "(?m)^${field}:") {
        throw "Base note template is missing required YAML field: ${field}"
    }
}

$templates = @(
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
)
foreach ($template in $templates) {
    $templatePath = Join-Path $templateRoot $template
    if (-not (Test-Path -LiteralPath $templatePath -PathType Leaf)) {
        throw "Required note template is missing: ${templatePath}"
    }

    $reference = "assets/note-templates/${template}"
    if ($skill -notmatch [regex]::Escape($reference)) {
        throw "SKILL.md does not route to template: ${reference}"
    }

    $content = Get-Content -LiteralPath $templatePath -Raw -Encoding UTF8
    if ($content -match '(?m)^---\s*$') {
        throw "Body template must reuse the base YAML instead of defining its own frontmatter: ${template}"
    }
    if ($content -notmatch '(?m)^## ') {
        throw "Body template has no section headings: ${template}"
    }
}

if ($skill -notmatch 'PDF' -or $skill -notmatch 'Word' -or $skill -notmatch 'PPT') {
    throw 'SKILL.md must describe imported document handling.'
}
if ($skill -notmatch 'source-digest\.md' -or $skill -notmatch 'source-conversion\.md') {
    throw 'SKILL.md must distinguish digest and near-verbatim conversion.'
}
if ($skill -notmatch 'learning-concept\.md' -or $skill -notmatch '教材' -or $skill -notmatch '课程' -or $skill -notmatch '书籍') {
    throw 'SKILL.md must route learning materials to the learning template.'
}
if ($skill -notmatch 'business-domain\.md' -or $skill -notmatch 'agent-workflow\.md') {
    throw 'SKILL.md must route business and Agent workflow knowledge.'
}

$directories = @(
    '02_Projects_项目资料',
    '03_Technical_技术资料',
    '04_Learning_学习资料',
    '05_Business_业务知识',
    '06_Troubleshooting_故障案例',
    '07_Decisions_决策方案',
    '08_AI_Workflows_AI与工作流'
)
foreach ($directory in $directories) {
    if ($skill -notmatch [regex]::Escape($directory)) {
        throw "SKILL.md does not route to content directory: ${directory}"
    }
}

if ($skill -notmatch 'user_document' -or $skill -notmatch 'agent_runtime') {
    throw 'SKILL.md must define both origin_type values.'
}
if ($skill -notmatch '交接.*tags' -and $skill -notmatch 'tags.*交接') {
    throw 'SKILL.md must tag notes derived from a handoff directory.'
}

$sourceDigest = Get-Content -LiteralPath (Join-Path $templateRoot 'source-digest.md') -Raw -Encoding UTF8
if ($sourceDigest -notmatch 'OCR' -or $sourceDigest -notmatch '\.\./note-template\.md') {
    throw 'The source digest template must preserve OCR risk and reuse the base note template.'
}

$sourceConversion = Get-Content -LiteralPath (Join-Path $templateRoot 'source-conversion.md') -Raw -Encoding UTF8
if (([regex]::Matches($sourceConversion, '(?m)^## ')).Count -lt 5 -or $sourceConversion -notmatch '\.\./note-template\.md') {
    throw 'The source conversion template must preserve near-verbatim content, redaction boundaries, and reuse the base note template.'
}

'All template routing tests passed.'
