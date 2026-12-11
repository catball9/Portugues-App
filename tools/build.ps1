param(
    [string]$SrcDir = (Join-Path $PSScriptRoot "..\data\src"),
    [string]$OutFile = (Join-Path $PSScriptRoot "..\data\exercises.json"),
    [string]$CurriculumPath = (Join-Path $PSScriptRoot "curriculum.json")
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $SrcDir)) {
    throw "Source directory not found: $SrcDir"
}

# Validate source files first
& (Join-Path $PSScriptRoot "validate.ps1") $SrcDir
if ($LASTEXITCODE -ne 0) {
    throw "Build aborted: source validation failed."
}

$curriculum = ([System.IO.File]::ReadAllText($CurriculumPath, [System.Text.UTF8Encoding]::new($false))) | ConvertFrom-Json
$orderMap = @{}
for ($i = 0; $i -lt $curriculum.Count; $i++) {
    $orderMap[$curriculum[$i].slug] = $i
}

$srcFiles = Get-ChildItem -Path $SrcDir -Filter "*.json"
$categories = [System.Collections.Generic.List[object]]::new()

foreach ($f in $srcFiles) {
    $raw = [System.IO.File]::ReadAllText($f.FullName, [System.Text.UTF8Encoding]::new($false))
    $parsed = $raw | ConvertFrom-Json
    $items = if ($parsed -is [System.Array]) { $parsed } else { @($parsed) }
    foreach ($cat in $items) {
        # Strip authoring-only 'meta' property from questions before bundling
        foreach ($topic in $cat.topics) {
            foreach ($sheet in $topic.sheets) {
                $cleanQuestions = [System.Collections.Generic.List[object]]::new()
                foreach ($q in $sheet.questions) {
                    if ($null -ne $q.PSObject.Properties['meta']) {
                        $q.PSObject.Properties.Remove('meta')
                    }
                    $cleanQuestions.Add($q)
                }
                $sheet.questions = $cleanQuestions.ToArray()
            }
        }
        $categories.Add($cat)
    }
}

$sorted = $categories | Sort-Object {
    if ($orderMap.ContainsKey($_.slug)) { $orderMap[$_.slug] } else { 999 }
}

$outDir = Split-Path $OutFile -Parent
if (-not (Test-Path $outDir)) {
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null
}

$json = ConvertTo-Json -InputObject @($sorted) -Depth 12
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText($OutFile, $json, $utf8NoBom)

# Final validation on built output
& (Join-Path $PSScriptRoot "validate.ps1") $OutFile
if ($LASTEXITCODE -ne 0) {
    throw "Build produced invalid exercises.json."
}

$totalTopics = 0
$totalSheets = 0
$totalQuestions = 0
foreach ($c in $sorted) {
    $totalTopics += $c.topics.Count
    foreach ($t in $c.topics) {
        $totalSheets += $t.sheets.Count
        foreach ($s in $t.sheets) {
            $totalQuestions += $s.questions.Count
        }
    }
}

Write-Host "Built $OutFile`: $($sorted.Count) categories, $totalTopics topics, $totalSheets sheets, $totalQuestions questions." -ForegroundColor Green
