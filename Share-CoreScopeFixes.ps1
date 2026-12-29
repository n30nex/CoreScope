#requires -Version 5.1
<#
.SYNOPSIS
Post three tested patches to the existing CoreScope review conversations.
.DESCRIPTION
Requires gh signed in to github.com as the owner of the reviewed fork.
Without -Submit, print the follow-ups after read-only checks. With -Submit,
add one follow-up per reviewed PR and verify it. A rerun skips prior posts.
New activity, a changed source or a moved patch holds that item for review.
No local checkout, git remote or extra credential is needed.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-zA-Z0-9-]{1,39}$')]
    [string]$Account,
    [switch]$Submit
)
$ErrorActionPreference = 'Stop'
$cli = (Get-Command -Name gh -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$upstream = 'Kpa-clawbot/CoreScope'
$api = "repos/$upstream"
$site = "https://github.com/$upstream"
$utf8 = New-Object System.Text.UTF8Encoding($false)
$batch = @'
{
  "comments": [
    {
      "number": 2384,
      "sha": "d42c3fa41f166703da61f22a206b2982427d6a32",
      "draft": true,
      "updated": "2026-12-28T23:46:03Z",
      "comments": 3,
      "inline": 0,
      "prior": 8168166577,
      "patch": {
        "branch": "review/2384-optional-build-info",
        "sha": "353caccc513e4fc5b16094a45c5834005af5ccd4"
      },
      "marker": "353caccc513e4fc5b16094a45c5834005af5ccd4",
      "body": "I put the [drawer guard and Playwright regression](https://github.com/Kpa-clawbot/CoreScope/compare/d42c3fa41f166703da61f22a206b2982427d6a32...353caccc513e4fc5b16094a45c5834005af5ccd4) on top of `d42c3fa4` so you can pick it up without the unrelated rebase changes.\n\nBlocking just `build-info.js` failed the new test before the fix. The test now verifies that the global is absent, the drawer opens and its label stays \"CoreScope\". All 12 browser cases, 19 version checks, the JavaScript suite and lint passed. The normal version display is unchanged."
    },
    {
      "number": 2802,
      "sha": "1ad15a4974d5bd6210fd781abe33bcc0cd8f462e",
      "draft": false,
      "updated": "2026-12-28T23:45:37Z",
      "comments": 1,
      "inline": 0,
      "prior": 8168156573,
      "patch": {
        "branch": "review/2802-bounded-background-fill",
        "sha": "f202ae9ce537449959cea270413de7183214af97"
      },
      "marker": "f202ae9ce537449959cea270413de7183214af97",
      "body": "I put a [bounded-fill fix and regression tests](https://github.com/Kpa-clawbot/CoreScope/compare/1ad15a4974d5bd6210fd781abe33bcc0cd8f462e...f202ae9ce537449959cea270413de7183214af97) on top of `1ad15a49`. The distinction is whether the initial hot window loaded completely. The existing #1690 test still requires a failure if that window itself was cut short.\n\nWhen the background walk reaches the byte limit with low coverage, the patch checks only the interval it attempted, up to the highest transmission ID already loaded. The extra count runs outside the store lock. In the three-row fixture the fill finishes, coverage remains one third, and the wider SQL query returns all three rows. A missing row inside the attempted interval still fails. I also reproduced and covered an arrival between the initial scan and the next poll, on which the count must not depend."
    },
    {
      "number": 2804,
      "sha": "82585422e0e1bdebf59c19ffa58658e3720b6628",
      "draft": false,
      "updated": "2026-12-28T23:45:44Z",
      "comments": 1,
      "inline": 0,
      "prior": 8168159514,
      "patch": {
        "branch": "review/2804-mark-shortened-frames",
        "sha": "f0c08c8dc3ea9b24dd0b2aa840b7dee1108b4d82"
      },
      "marker": "f0c08c8dc3ea9b24dd0b2aa840b7dee1108b4d82",
      "body": "Here is a [patch and regression tests](https://github.com/Kpa-clawbot/CoreScope/compare/82585422e0e1bdebf59c19ffa58658e3720b6628...f0c08c8dc3ea9b24dd0b2aa840b7dee1108b4d82) against `82585422`. It uses the SQLite storage class as the marker. The ingestor and offline tool bind a shortened prefix as a BLOB of the original hex digits. Received frames stay TEXT. The server checks the marker before reconstruction, including late observations and packet details.\n\nIn the paired case, identical header digits now produce `observer_scan` for a truncated reception and `zero_hop` for a deliberately shortened one. The converter also leaves ambiguous input alone and a second conversion makes no changes.\n\nOne compatibility point for review: this reserves BLOB for shortened rows. Other importers must preserve the storage class. Bare TEXT prefixes from an experimental conversion are ambiguous, so the safe way to recover those is to reconvert a full-frame backup. No schema change is needed."
    }
  ]
}
'@ | ConvertFrom-Json

function Invoke-CoreScopeApi {
    param([string]$Route, [hashtable]$Data)
    $native = @('api', '--hostname', 'github.com', $Route)
    $tmp = $null
    try {
        if ($null -ne $Data) {
            if (-not $Submit) { throw 'Write refused in preview mode.' }
            if ($Route -notmatch '^repos/Kpa-clawbot/CoreScope/issues/(2384|2802|2804)/comments$') {
                throw 'Unexpected write endpoint.'
            }
            Assert-CoreScopeIdentity
            Assert-CoreScopeText ($Data.title + ' ' + $Data.body)
            $tmp = [IO.Path]::GetTempFileName()
            $json = ConvertTo-Json -InputObject $Data -Depth 8 -Compress
            [IO.File]::WriteAllText($tmp, $json, $utf8)
            $native += @('--method', 'POST', '--input', $tmp)
        }
        $lines = & $cli $native
        if ($LASTEXITCODE -ne 0) { throw "GitHub CLI failed on $Route. Check gh auth status before retrying." }
        if (-not $lines) { throw "GitHub returned no data for $Route." }
        # Windows PowerShell 5.1 can emit an entire JSON array as one pipeline object.
        $decoded = ConvertFrom-Json -InputObject ($lines -join [Environment]::NewLine)
        foreach ($entry in $decoded) { $entry }
    } finally {
        if ($tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    }
}

function Assert-CoreScopeIdentity {
    $actor = Invoke-CoreScopeApi 'user'
    if ($actor.login -ine $Account -or $actor.login -ine $fork.owner.login -or $fork.full_name -ine "$Account/CoreScope") {
        throw 'The active GitHub account must own the reviewed fork. Check gh auth status.'
    }
}

function Assert-CoreScopeText([string]$Value) {
    $pattern = '(?i)(?:[\w.+-]+@[\w.-]+\.\w+|\b\d{1,3}(?:\.\d{1,3}){3}\b|(?:^|\s)@[\w-]+|[A-Z]:\\|/(?:home|Users|root)/|\b(?:api[_-]?key|gh[pousr]_|github[_]pat[_]|bearer\s|pass(?:word|wd)|private\s+key)|\b\d{3}[- .]\d{3}[- .]\d{4}\b|[a-f0-9]{48,})'
    if ([string]::IsNullOrWhiteSpace($Value) -or $Value -match $pattern -or $Value -match ('(?i)\b' + [regex]::Escape($Account) + '\b')) {
        throw 'Public text check failed. Inspect the source before posting.'
    }
}

function Get-CoreScopePages([string]$Route) {
    $joiner = if ($Route.Contains('?')) { '&' } else { '?' }
    for ($page = 1; $page -le 20; $page++) {
        $rows = @(Invoke-CoreScopeApi ("{0}{1}per_page=100&page={2}" -f $Route, $joiner, $page))
        foreach ($row in $rows) { $row }
        if ($rows.Count -lt 100) { return }
    }
    throw 'Too many results to verify safely.'
}

$held = New-Object 'System.Collections.Generic.List[string]'
function Add-CoreScopeHold([string]$Reason) {
    $held.Add($Reason)
    Write-Warning $Reason
}

function Send-CoreScopeReview($Item) {
    $n = $Item.number
    $route = "$api/issues/$n/comments"
    $discussion = @(Get-CoreScopePages $route)
    $prior = @($discussion | Where-Object {
        $_.user.login -ieq $Account -and $_.body -and $_.body.Contains($Item.marker)
    })
    if ($prior.Count) { Write-Host "Already posted #$n $($prior[0].html_url)"; return }
    $previous = @($discussion | Where-Object { $_.id -eq $Item.prior -and $_.user.login -ieq $Account })
    if ($previous.Count -ne 1) { Add-CoreScopeHold "Check original review on #$n."; return }
    $pull = Invoke-CoreScopeApi "$api/pulls/$n"
    if ($pull.number -ne $n -or $pull.head.sha -ne $Item.sha -or $pull.base.ref -ne 'master' -or
        $pull.user.login -ieq $Account -or $pull.state -ne 'open' -or $pull.draft -ne $Item.draft) {
        Add-CoreScopeHold "Recheck #$n. The pull request changed."
        return
    }
    if ($discussion.Count -ne $Item.comments -or $pull.review_comments -ne $Item.inline -or
        $pull.comments -ne $Item.comments -or $pull.updated_at -ne $Item.updated) {
        Add-CoreScopeHold "Recheck #$n. GitHub reports new activity."
        return
    }
    if ($Item.patch) {
        $ref = Invoke-CoreScopeApi "repos/$($fork.full_name)/git/ref/heads/$($Item.patch.branch)"
        if ($ref.object.sha -ne $Item.patch.sha) {
            Add-CoreScopeHold "Recheck the linked fix for #$n. Its branch changed."
            return
        }
    }
    Assert-CoreScopeText $Item.body
    if (-not $Submit) { Write-Host "Would comment on $site/pull/$n"; Write-Host $Item.body; return }
    $posted = Invoke-CoreScopeApi $route @{ body = $Item.body }
    if (-not $posted.id) { throw "Missing comment ID for #$n. Check GitHub before retrying." }
    $check = Invoke-CoreScopeApi "$api/issues/comments/$($posted.id)"
    if ($check.user.login -ine $Account -or $check.issue_url -notlike "*/issues/$n" -or ($check.body -replace '\r','').Trim() -cne $Item.body.Trim()) {
        throw "Readback mismatch for #$n. Inspect the conversation."
    }
    Write-Host "Verified $($check.html_url)"
}

$fork = Invoke-CoreScopeApi 'repositories/1358347017'
if ($fork.id -ne 1358347017 -or $fork.fork -ne $true -or $fork.parent.id -ne 1185625342 -or
    $fork.parent.full_name -ine $upstream) { throw 'Repository identity or fork relationship changed.' }
Assert-CoreScopeIdentity
if ($Submit) { Write-Host "Submitting as $Account to $upstream" }
else { Write-Host "Read-only check as $Account. Add -Submit to publish." }

# Scan the complete batch before the first write, then each payload just before sending.
foreach ($comment in $batch.comments) { Assert-CoreScopeText $comment.body }

foreach ($comment in $batch.comments) { Send-CoreScopeReview $comment }
if ($held.Count) { throw "Held $($held.Count) item(s) for review. See the warnings above." }
if ($Submit) { Write-Host 'Review comments verified. No repository or branch updates requested.' }
else { Write-Host 'Preview complete. No GitHub changes made.' }
