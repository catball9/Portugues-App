param(
    [Parameter(Position = 0)]
    [string]$TargetPath = (Join-Path $PSScriptRoot "..\data\exercises.json")
)

$ErrorActionPreference = "Stop"

function Normalize-PtText {
    param([string]$Text)
    if ($null -eq $Text) { return "" }
    return ($Text.Trim() -replace '\s+', ' ').ToLowerInvariant()
}

function Strip-EdgePunct {
    param([string]$Text)
    if ($null -eq $Text) { return "" }
    return ($Text -replace '^[.,!?;:()\[\]"''«»„“\-–—]+|[.,!?;:()\[\]"''«»„“\-–—]+$', '')
}

$FunctionWords = @('o','a','os','as','um','uma','de','do','da','em','no','na','que','se')
$ValidLevels   = @('A1','A2','B1','B2')
$ValidVariants = @('pt','br','both')
$SuspiciousRegex = '[ñÑßäöüÄÖÜ¿¡]'

$errors = [System.Collections.Generic.List[string]]::new()

function Add-Err {
    param([string]$Msg)
    $errors.Add($Msg)
}

function Validate-CategoryList {
    param(
        [object[]]$Categories,
        [string]$SourceLabel
    )

    if (-not $Categories -or $Categories.Count -eq 0) {
        Add-Err "$SourceLabel`: root array is empty."
        return
    }

    foreach ($cat in $Categories) {
        $catSlug = $cat.slug
        if (-not $cat.category -or -not $catSlug) {
            Add-Err "$SourceLabel`: category missing 'category' or 'slug'."
            continue
        }
        if (-not $cat.topics -or $cat.topics.Count -eq 0) {
            Add-Err "$SourceLabel [$catSlug]: category has no topics."
            continue
        }

        foreach ($topic in $cat.topics) {
            $topicSlug = $topic.slug
            $tCtx = "$SourceLabel [$catSlug/$topicSlug]"
            if (-not $topic.title -or -not $topicSlug) {
                Add-Err "$tCtx`: topic missing 'title' or 'slug'."
                continue
            }
            if (-not $topic.sheets -or $topic.sheets.Count -eq 0) {
                Add-Err "$tCtx`: topic has no sheets."
                continue
            }

            foreach ($sheet in $topic.sheets) {
                $sTitle = $sheet.title
                $sCtx = "$tCtx ($sTitle)"

                if ($null -ne $sheet.PSObject.Properties['url']) {
                    Add-Err "$sCtx`: forbidden 'url' property present on sheet."
                }
                if (-not $sTitle -or ($sTitle -notmatch '^Sheet \d+:\s+.+')) {
                    Add-Err "$sCtx`: sheet title must match '^Sheet N: ...'."
                }
                if (-not $sheet.questions -or $sheet.questions.Count -eq 0) {
                    Add-Err "$sCtx`: sheet has no questions."
                    continue
                }

                $expectedType = $sheet.questions[0].type
                $seenSentences = @{}

                foreach ($q in $sheet.questions) {
                    $qNum = $q.num
                    $qCtx = "$sCtx Q#$qNum"

                    if ($q.type -notin @('fill-in', 'multiple-choice')) {
                        Add-Err "$qCtx`: invalid type '$($q.type)'."
                        continue
                    }
                    if ($q.type -ne $expectedType) {
                        Add-Err "$qCtx`: mixed question type '$($q.type)' (expected '$expectedType')."
                    }

                    if (-not $q.sentence -or ($q.sentence -isnot [string])) {
                        Add-Err "$qCtx`: missing sentence."
                        continue
                    }

                    if ($q.sentence -match $SuspiciousRegex) {
                        Add-Err "$qCtx`: suspicious non-Portuguese character in sentence: '$($q.sentence)'."
                    }

                    $normSentence = Normalize-PtText $q.sentence
                    if ($seenSentences.ContainsKey($normSentence)) {
                        Add-Err "$qCtx`: duplicate sentence in sheet: '$($q.sentence)'."
                    } else {
                        $seenSentences[$normSentence] = $true
                    }

                    $blankMatches = [regex]::Matches($q.sentence, '___')
                    $blankCount = $blankMatches.Count
                    if ($blankCount -lt 1) {
                        Add-Err "$qCtx`: sentence has no '___' blank."
                        continue
                    }
                    if ($q.blanks -ne $blankCount) {
                        Add-Err "$qCtx`: blanks=$($q.blanks) does not match ___ count ($blankCount)."
                    }

                    $answers = @($q.answers)
                    if ($answers.Count -ne $blankCount) {
                        Add-Err "$qCtx`: answers.Count ($($answers.Count)) != blanks ($blankCount)."
                    }
                    foreach ($ans in $answers) {
                        $aStr = [string]$ans
                        if ([string]::IsNullOrWhiteSpace($aStr)) {
                            Add-Err "$qCtx`: empty answer."
                        }
                        if ($aStr -match $SuspiciousRegex) {
                            Add-Err "$qCtx`: suspicious non-Portuguese character in answer '$aStr'."
                        }
                    }

                    # Check answer leaked adjacent to ___
                    $parts = $q.sentence -split '___', -1
                    for ($bi = 0; $bi -lt [Math]::Min($blankCount, $answers.Count); $bi++) {
                        $beforePart = $parts[$bi].Trim()
                        $afterPart  = $parts[$bi + 1].Trim()
                        $beforeWord = if ($beforePart) { Strip-EdgePunct (($beforePart -split '\s+')[-1]) } else { '' }
                        $afterWord  = if ($afterPart)  { Strip-EdgePunct (($afterPart -split '\s+')[0])  } else { '' }
                        $ansTokens  = @(($answers[$bi] -split '\s+') | ForEach-Object { Normalize-PtText (Strip-EdgePunct $_) } | Where-Object { $_ })
                        $firstAns   = if ($ansTokens.Count -gt 0) { $ansTokens[0] } else { '' }
                        $lastAns    = if ($ansTokens.Count -gt 0) { $ansTokens[-1] } else { '' }

                        if ($afterWord -and $firstAns -and ((Normalize-PtText $afterWord) -eq $firstAns)) {
                            $hasClausePunctBefore = $beforePart -match '[,;]\s*$'
                            if (-not ($FunctionWords -contains $firstAns -and $hasClausePunctBefore)) {
                                Add-Err "$qCtx`: answer '$($answers[$bi])' leaked immediately after ___."
                            }
                        }
                        if ($beforeWord -and $lastAns -and ((Normalize-PtText $beforeWord) -eq $lastAns)) {
                            $hasClausePunctBefore = $beforePart -match '[,;.:!?]\s*$'
                            if (-not $hasClausePunctBefore) {
                                Add-Err "$qCtx`: answer '$($answers[$bi])' leaked immediately before ___."
                            }
                        }
                    }

                    if ($null -ne $q.PSObject.Properties['level'] -and ($q.level -notin $ValidLevels)) {
                        Add-Err "$qCtx`: invalid level '$($q.level)'."
                    }
                    if ($null -ne $q.PSObject.Properties['variant'] -and ($q.variant -notin $ValidVariants)) {
                        Add-Err "$qCtx`: invalid variant '$($q.variant)'."
                    }

                    if ($q.type -eq 'multiple-choice') {
                        $optsList = @($q.options)
                        if ($optsList.Count -ne $blankCount) {
                            Add-Err "$qCtx`: options.Count ($($optsList.Count)) != blanks ($blankCount)."
                        }
                        for ($bi = 0; $bi -lt [Math]::Min($optsList.Count, $answers.Count); $bi++) {
                            $entry = $optsList[$bi]
                            $rawOpts = @($entry.options)
                            $seenOpts = @{}
                            $distinct = [System.Collections.Generic.List[string]]::new()
                            foreach ($o in $rawOpts) {
                                $cleanO = ([string]$o).Trim()
                                $keyO = Normalize-PtText $cleanO
                                if ($cleanO -match $SuspiciousRegex) {
                                    Add-Err "$qCtx`: suspicious character in option '$cleanO'."
                                }
                                if ($seenOpts.ContainsKey($keyO)) {
                                    Add-Err "$qCtx`: duplicate option '$cleanO' in blank $bi."
                                } elseif ($cleanO) {
                                    $seenOpts[$keyO] = $true
                                    $distinct.Add($cleanO)
                                }
                            }
                            if ($distinct.Count -lt 3 -or $distinct.Count -gt 4) {
                                Add-Err "$qCtx`: multiple-choice blank $bi must have 3 or 4 distinct options (got $($distinct.Count))."
                            }
                            $ansExact = ([string]$answers[$bi]).Trim()
                            if (-not ($distinct -contains $ansExact)) {
                                Add-Err "$qCtx`: answer '$ansExact' not found identically in options [$($distinct -join ', ')]."
                            }
                        }
                    } else {
                        if ($null -ne $q.PSObject.Properties['alternatives']) {
                            $alts = @($q.alternatives)
                            if ($alts.Count -ne $blankCount) {
                                Add-Err "$qCtx`: alternatives.Count ($($alts.Count)) != blanks ($blankCount)."
                            }
                        }
                    }
                }
            }
        }
    }
}

if (-not (Test-Path $TargetPath)) {
    throw "Target path not found: $TargetPath"
}

$filesToCheck = if (Test-Path $TargetPath -PathType Container) {
    Get-ChildItem -Path $TargetPath -Filter "*.json" | Sort-Object Name | ForEach-Object { $_.FullName }
} else {
    @($TargetPath)
}

foreach ($f in $filesToCheck) {
    $raw = [System.IO.File]::ReadAllText($f, [System.Text.UTF8Encoding]::new($false))
    $parsed = $raw | ConvertFrom-Json
    $arr = if ($parsed -is [System.Array]) { $parsed } else { @($parsed) }
    Validate-CategoryList -Categories $arr -SourceLabel (Split-Path $f -Leaf)
}

if ($errors.Count -gt 0) {
    Write-Host "VALIDATION FAILED with $($errors.Count) error(s):" -ForegroundColor Red
    foreach ($e in $errors) {
        Write-Host "  - $e" -ForegroundColor Red
    }
    exit 1
}

Write-Host "VALIDATION PASSED ($($filesToCheck.Count) file(s) checked, 0 errors)." -ForegroundColor Green
exit 0
