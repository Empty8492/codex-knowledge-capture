[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$files = @(
    (Join-Path $repoRoot 'README.md'),
    (Join-Path $repoRoot 'skills\knowledge-capture\SKILL.md'),
    (Join-Path $repoRoot 'skills\knowledge-capture\references\project-lifecycle.md')
)

$datedMarkdownName = '(?m)`(?:YYYY-MM-DD|\d{4}-\d{2}-\d{2}) [^`\r\n]+\.md`'
foreach ($file in $files) {
    $content = Get-Content -LiteralPath $file -Raw -Encoding UTF8
    if ($content -match $datedMarkdownName) {
        throw "Dated Markdown filename example found in ${file}: $($Matches[0])"
    }
}

$skill = Get-Content -LiteralPath $files[1] -Raw -Encoding UTF8
if ($skill -notmatch 'MyApp [^`\r\n]+\.md') {
    throw 'The stable semantic filename example is missing from SKILL.md.'
}
if ($skill -notmatch '`created`' -or $skill -notmatch '`updated`') {
    throw 'SKILL.md must keep dates in YAML created and updated properties.'
}

'All skill contract tests passed.'
