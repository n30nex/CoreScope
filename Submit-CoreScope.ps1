#requires -Version 5.1
<#
.SYNOPSIS
Submit the reviewed CoreScope batch using the signed-in GitHub CLI.
.DESCRIPTION
Use -Account followed by your GitHub login. Run without -Submit for read-only
checks. With -Submit the only writes are the three comments, marking 2792
ready, and separate pull requests from the pinned fork branches. No checkout
or git remote is needed. Rerun safely after a partial failure. A changed PR
is held for review while independent items proceed. Authentication and API
failures stop the script. Check the printed results before a retry.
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
  "base": "e4add9b8cfd915a3dd17ce4b374d34127f777cfc",
  "ready": {
    "number": 2792,
    "sha": "908e7888a35d8dae505e2e7c09b3d9271489025c",
    "run": 52342411255
  },
  "comments": [
    {
      "number": 2761,
      "marker": "b3449dbd",
      "sha": "1d919c3e77bbdfcc576f62c29f065b61729bb915",
      "run": 52385290790,
      "body": "Review feedback addressed (commit [`1d919c3e`](https://github.com/Kpa-clawbot/CoreScope/commit/1d919c3e77bbdfcc576f62c29f065b61729bb915))\n\n1. [`b3449dbd`](https://github.com/Kpa-clawbot/CoreScope/commit/b3449dbdb765df4e725e4b85bad1edf7072638e0) holds the All Regions page at offset 500, switches regions, then releases the old page with either a success or a 500. Both cases check the table and the downloaded JSON for exactly the selected contact and rule out a request at offset 1000.\n2. [`2969e504`](https://github.com/Kpa-clawbot/CoreScope/commit/2969e5044562c9ad7db393dc4ca45c701b3ec786) and [`1d919c3e`](https://github.com/Kpa-clawbot/CoreScope/commit/1d919c3e77bbdfcc576f62c29f065b61729bb915) cover a pending or failed area switch and adverts arriving during pagination. Export stays disabled until the new list is valid. Adverts now trigger one follow-up refresh after the current load finishes.\n\n[Upstream CI](https://github.com/Kpa-clawbot/CoreScope/actions/runs/52385290790/job/162043073180) passed 2,208 Playwright checks across 157 suite runs."
    },
    {
      "number": 2777,
      "marker": "2e6c8399",
      "sha": "a7ebd1614a99c0fdbc96159b7677254bf3d26549",
      "run": 52384555248,
      "body": "Review feedback addressed (commit [`a7ebd161`](https://github.com/Kpa-clawbot/CoreScope/commit/a7ebd1614a99c0fdbc96159b7677254bf3d26549))\n\n1. [`2e6c8399`](https://github.com/Kpa-clawbot/CoreScope/commit/2e6c83992a413dc6e752dc5805972affcbd1394b) updates only the Neighbor Rank snapshot when timestamp preferences change. The unit case emits `theme-refresh` with `timestampsChanged: true`. The [Chromium regression](https://github.com/Kpa-clawbot/CoreScope/commit/c3fecf0097ed861624bec848991d98242b3f5eca) switches from local time to UTC and checks the displayed time, search text, focus and request count.\n2. [`cebe1c47`](https://github.com/Kpa-clawbot/CoreScope/commit/cebe1c47f30b315f51f2636dd1e130cf81a61010) and [`a7ebd161`](https://github.com/Kpa-clawbot/CoreScope/commit/a7ebd1614a99c0fdbc96159b7677254bf3d26549) also keep the Scopes timer on the window selected by its buttons across a theme refresh.\n\n[Upstream CI](https://github.com/Kpa-clawbot/CoreScope/actions/runs/52384555248/job/162041407449) passed 2,205 Playwright checks across 157 suite runs."
    },
    {
      "number": 2396,
      "marker": "retry expiries",
      "sha": "2f69b157c0399931a5f86dc974ba03811a99d501",
      "run": 52164443985,
      "body": "I tested `2f69b157` in isolation with PostgreSQL 17 and synthetic data. The round trip from SQLite through PostgreSQL to a fresh SQLite file matched across all 27 tables, including a direct comparison with the original 30,000 transmissions and 90,000 observations. The harness and results are in PR 32 on my fork.\n\nA 3 s writer connection cut retained 20/20 writes. During a 60 s cut, queue capacity changed the outcome.\n\n| Pending slots | Insert hold | Persisted | Retry expiries | Queue drops |\n| --- | --- | --- | --- | --- |\n| 391 | 30 s | 388/389 | 1 | 0 |\n| 391 | 75 s | 389/389 | 0 | 0 |\n| 128 | 30 s | 129/389 | 1 | 259 |\n| 128 | 75 s | 129/389 | 0 | 260 |\n\nThe recovery write succeeded in every case and is excluded above. These were single runs with a local proxy. The 75 s hold was a test-only change and 128 slots deliberately forced saturation. The default queue has 50,000 slots.\n\nI'd keep the current hold while measuring peak arrival rate and queue headroom. The [ingestor records `insert_retry_giveups`](https://github.com/Kpa-clawbot/CoreScope/blob/2f69b157c0399931a5f86dc974ba03811a99d501/cmd/ingestor/stats_file.go#L43-L45), but [the server omits it from `/api/perf/write-sources`](https://github.com/Kpa-clawbot/CoreScope/blob/2f69b157c0399931a5f86dc974ba03811a99d501/cmd/server/perf_io.go#L613-L632). Could we expose that counter so operators can distinguish retry expiries from queue drops after recovery?"
    }
  ],
  "proposals": [
    {
      "branch": "fix/issue-2806",
      "sha": "003beb891a584c36c4f7655b364057b93dc34b0f",
      "red": "9a90c2b2ccebd3be4ea66c8fed13d5ecdc769bc4",
      "count": 2,
      "files": 2,
      "issue": 2806,
      "topic": "blacklist.*(topic|normaliz|observer|clean)|observer.*blacklist",
      "title": "Check the stored observer ID against the blacklist before ingest",
      "body": "Red commit: `9a90c2b2ccebd3be4ea66c8fed13d5ecdc769bc4` (CI run: 52338478771, isolated runner)\n\nFixes #2806.\n\nKeep the exact topic check, then check the ID that would actually be stored if cleaning or truncation changes it. Both observer and client topics use this check before any writes. A client still has to pass the linked-companion check with its original topic key.\n\nAn empty blacklist returns immediately. With a configured list there is at most one extra scan of the ID and one additional set lookup. No change to the database or configuration.\n\n## Verification\n\n- The test-only revision failed both ingestion tests against `e4add9b8`. The fix passed the control-byte, DEL, truncation, exact-match and allowed-ID cases. A malformed linked ID was still rejected.\n- All Go modules passed `make test`. The combined browser smoke with the benchmark-only change passed 157 checks with three skips. The allocation change in #1877 was also tested separately with this fix.\n\n## Preflight overrides\n\nThe regression ran on a private runner. The test-only commit above is public and reproducible with `go -C cmd/ingestor test -count=1 -run 'TestHandleMessage(ObserverBlacklistStoredID|ClientBlacklistBeforeLinkedFilter)' .`."
    },
    {
      "branch": "fix/issue-2807",
      "sha": "64057eba9797ddb44199ae99f7b5b2d0aea8ad91",
      "red": "023e0b92921e2ae9638c833371232b621fe6d25a",
      "count": 2,
      "files": 2,
      "issue": 2807,
      "topic": "graceful shutdown|http drain|shutdown.*(drain|server|http|cleanup)|server.*shutdown",
      "title": "Wait for HTTP drain and shutdown cleanup before returning from main",
      "body": "Red commit: `023e0b92921e2ae9638c833371232b621fe6d25a` (CI run: 52236050527, isolated runner)\n\nFixes #2807.\n\n`ListenAndServe` returns as soon as shutdown closes the listener. Register the signal handler before serving and wait for the shutdown goroutine to finish before deferred cleanup and process exit. The 15-second drain limit and startup error handling stay the same.\n\nThe Unix regression holds a real HTTP request open after 100 Continue, sends SIGTERM, then finishes the request after the listener closes. It checks both the response and the cleanup log before main returns. The original process cut the request short with an unexpected EOF. The fix passed five consecutive runs and `make test`.\n\nChromium received WebSocket close code 1001 and the shutdown reason on the published branch. The main Playwright suite passed 157 checks with three skips.\n\n## Preflight overrides\n\nThe regression ran on a private runner. The test-only commit is public and reproducible with `go -C cmd/server test -count=5 -run '^TestSIGTERMDrainsHTTP$' .`."
    },
    {
      "branch": "fix/issue-2808",
      "sha": "315f9fe6e43c39ecae786383ed4425a81ed6950a",
      "red": "351cb0ac3782be8985cd6d6265be8e78b73b3166",
      "count": 2,
      "files": 23,
      "issue": 2808,
      "topic": "damaged packets?|packet damage|suspect live routes|damaged.*live",
      "title": "Flag damaged packets and hide suspect Live routes by default",
      "body": "Red commit: `351cb0ac3782be8985cd6d6265be8e78b73b3166` (CI run: 52236870585, isolated runner)\n\nFixes #2808. Adapted from the approach in Oklahoma-Mesh/corescope#9 and Oklahoma-Mesh/corescope#12 for the current SQLite implementation.\n\n- Keep the transmission. Record impossible lengths and matching tail variants in the decoded payload. Exclude invalid path boundaries from hop evidence. Tail changes leave the hop boundary intact.\n- Keep the Live feed visible and require `?damaged=1` to draw the flagged routes. The Packets list, detail view and filter distinguish length damage from tail variants. Perf counts new flagged transmissions by kind.\n- Reuse the existing content hash. The tail lookup compares the bounded payload prefix, then does a map lookup with at most one ring slot recycled per insertion. Each store retains at most 4,096 entries, eligible for 30 seconds. No schema change or historical rewrite.\n\nFirst arrival is a heuristic. If the damaged copy arrives first it can be treated as the original. Valid-length damage outside the tail comparison can go undetected.\n\nThe Go and frontend regressions failed before the change. Ingestor and server tests, frontend tests and ESLint passed after it. The main Chromium suite passed 159 checks with three skips. I also checked the published Live toggle, reset and packet filter with and without #2807.\n\nBrowser verified: `http://localhost:13581/#/live` on an isolated fixture.\n\nE2E assertion added: `tests/e2e/test-e2e-playwright.js:1482` and `:1535`.\n\n## Preflight overrides\n\nThe regression ran on a private runner. The test-only commit is public and reproducible with `go -C cmd/ingestor test -run '^TestDamage' .`.\n\n`<img` occurs in a negative assertion about escaping an invalid identifier. No display asset was added."
    },
    {
      "branch": "fix/api-bench-observation-count",
      "sha": "a472ba2c6239c2333bfdc978487c87795d61504d",
      "red": "85f2f360a8bba22a3aa9a92e905520d24dad916b",
      "count": 2,
      "files": 3,
      "issue": null,
      "topic": "(?:api.bench|benchmark).*observation|observation.*benchmark",
      "title": "Verify the generated observation count before timing API requests",
      "body": "Red commit: `85f2f360a8bba22a3aa9a92e905520d24dad916b` (CI run: 52338478771, isolated runner)\n\nFollow-up to #2771. A server can have every transmission in memory while missing observations. That would make a benchmark run look faster because it served less data.\n\nOnce the background load completes, compare the integer `packetStore.totalObservations` with the generated count. Reject missing, malformed, smaller or larger values. Keep the packet count and load-failure checks. This adds no requests to the timed path.\n\nNine assertions failed on the test-only revision. Both runs of the 30-test Python suite passed with the fix. Five alternating rounds against a synthetic dataset of 30,000 transmissions and 90,000 observations completed with no failed measurements. A combined browser smoke including the separate observer filter fix passed 157 checks with three skips.\n\n## Preflight overrides\n\nThe regression ran on a private runner. The test-only commit is public and reproducible with `python3 -B -m unittest discover -s scripts/api-bench -p 'test_*.py'`."
    },
    {
      "branch": "perf/reuse-hop-confidence-costs",
      "sha": "14e74042c90148673bcb2749913f5ed3769119a3",
      "red": "196333c080938e628b5857f4ccd9eb2f43ab40cc",
      "count": 2,
      "files": 2,
      "issue": null,
      "topic": "(?:hop|path).*(?:confidence|duplicate solve|reuse.*cost)|confidence.*(?:solve|hop)",
      "title": "Reuse hop resolution costs when confidence adds no exclusions",
      "body": "Red commit: `196333c080938e628b5857f4ccd9eb2f43ab40cc` (CI run: 52384835688, isolated runner)\n\nThe final confidence calculation used to solve the path again even when the exclusion sets had not changed. Reuse the existing forward and backward costs in that case. If any additional candidate is excluded, run the original solve. This adds one linear check over the hops with no new path cache.\n\nTwo solve-count assertions failed on the original resolver. Both the disjoint-prefix case and the TRACE revisit case now use one solve instead of two.\n\nThe 64-hop, 16-candidate test went from 11.9 to 6.8 ms using the median of five paired trial medians on one runner. The timings varied between trials. The serialized results, including confidence values, matched for 1,000 synthetic paths with revisits, unknown hops and missing coordinates.\n\nAll 45 inference assertions, the frontend suite, ESLint and seven focused browser checks passed. The main Playwright suite passed 157 checks with three skips.\n\nBrowser verified: `http://localhost:13581/#/packets` on an isolated fixture.\n\nThe performance change preserves visible behavior. Existing browser coverage in `tests/e2e/test-hop-path-inference-e2e.js:89` checks the ranked popover. The new regression counts solver calls in `tests/unit/test-hop-path-inference.js`.\n\n## Preflight overrides\n\nThe regression ran on a private runner. The test-only commit is public and reproducible with `node tests/unit/test-hop-path-inference.js`."
    },
    {
      "branch": "perf/issue-1877-observer-fields",
      "sha": "69f2c0195b373928ad0947aa9898785d62972f64",
      "red": "8567f6a2bac21862d13958b36643ff82d4408f92",
      "count": 2,
      "files": 2,
      "issue": null,
      "topic": "(?:observer|printable).*(?:alloc|sanitize|copy|ascii|clean)|copy.*observer",
      "title": "Avoid copying clean printable observer IDs in the ingestor",
      "body": "Red commit: `8567f6a2bac21862d13958b36643ff82d4408f92` (CI run: 52384345646, isolated runner)\n\nPart of #1877. Reuse an already printable ASCII string. At the first other byte, copy the clean prefix and use the existing rune filter for the remainder. This keeps control-character handling, permitted whitespace and malformed UTF-8 replacement intact.\n\nThe allocation test failed before the change. In the same runner, the median of three 400 ms runs of `BenchmarkClampObserverID` for a clean 64-byte ID went from 276.0 to 60.77 ns/op. Allocations fell from one (64 bytes) to zero. The scan stays linear. These figures measure the field helper only.\n\nThe sanitizer cases, all Go modules, frontend tests, lint and Chromium passed (157 checks, three skips). A separate combined check passed the observer and client blacklist cases from the proposed #2806 fix as well.\n\nReproduce the timing with `go -C cmd/ingestor test -run '^$' -bench '^BenchmarkClampObserverID$' -count=3 -benchtime=400ms -benchmem .`\n\n## Preflight overrides\n\nThe regression ran on a private runner. The test-only commit is public and reproducible with `go -C cmd/ingestor test -run '^TestCleanObserverIDAllocs$' .`."
    },
    {
      "branch": "fix/perf-write-source-history",
      "sha": "3eeee38907583665db335e04d5d50536488a6667",
      "red": "c498af40cf9878fceed15202edd4f578ba66d019",
      "count": 3,
      "files": 3,
      "issue": null,
      "topic": "(?:perf|write).*(?:history|write samples|write rates)|(?:sample|ingestor).*rate history",
      "title": "Keep repeated and late write samples out of the Performance rate history",
      "body": "Red commit: `c498af40cf9878fceed15202edd4f578ba66d019` (CI run: 52403117432, isolated runner)\n\nThe Performance page polls every five seconds, even if a stopped ingestor leaves the same statistics file behind. Twenty repeat polls grew the history from 2 entries to 22. A late response also changed the next displayed rate from 5.00 to 5.47 writes/s.\n\nOnly advance the history on a valid new ingestor timestamp. After a backward clock adjustment, two increasing timestamps behind the existing history start a fresh baseline. A single delayed response cannot replace the previous rate sample.\n\nKeep the existing five-minute anomaly window and six-minute retention. At the writer's one-second cadence, six minutes including both endpoints needs at most 361 entries. The scan and one prefix removal are bounded by that cap. No new request, API field or setting.\n\n## Verification\n\nThe original dashboard failed the history assertion and the Chromium rate check. The corrected tree passed all 16 focused Node checks, all three Performance browser checks, the frontend test suite and lint. Coverage includes invalid times, repeated polls, out-of-order replies, expiry, subsecond samples and clock recovery.\n\nBrowser verified: `http://localhost:13581/#/perf` on a synthetic SQLite database.\n\nE2E assertion added: `tests/e2e/test-e2e-playwright.js:1984`.\n\n## Preflight overrides\n\nThe CI runner is private. The test-only revision is public. Reproduce the history failure with `node tests/unit/test-perf-disk-io-1120.js`."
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
            if ($Route -eq 'graphql') {
                if ($Data.query -notmatch '^query\s*\{') { throw 'Only the review read query is permitted.' }
            } else {
                if (-not $Submit) { throw 'Write refused in preview mode.' }
                if ($Route -notin @("$api/pulls", "$api/issues/2761/comments", "$api/issues/2777/comments", "$api/issues/2396/comments")) {
                    throw 'Unexpected write endpoint.'
                }
                Assert-CoreScopeIdentity
                Assert-CoreScopeText ($Data.title + ' ' + $Data.body)
            }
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

function Get-CoreScopeReviewedPull($Item) {
    $n = $Item.number
    $pull = Invoke-CoreScopeApi "$api/pulls/$n"
    if ($pull.number -ne $n -or $pull.head.sha -ne $Item.sha -or $pull.base.ref -ne 'master' -or $pull.state -ne 'open') {
        Add-CoreScopeHold "Recheck #$n. Its revision, base or state changed."
        return
    }
    if ($n -ne 2396 -and $pull.user.login -ine $Account) { throw "Unexpected author for #$n." }
    $run = Invoke-CoreScopeApi "$api/actions/runs/$($Item.run)"
    if ($run.id -ne $Item.run -or $run.head_sha -ne $Item.sha -or $run.conclusion -ne 'success') {
        Add-CoreScopeHold "No matching successful CI run for #$n."
        return
    }
    return $pull
}

function Send-CoreScopeFollowUp($Item) {
    $n = $Item.number
    $pull = Get-CoreScopeReviewedPull $Item
    if (-not $pull) { return }
    $route = "$api/issues/$n/comments"
    $prior = @(Get-CoreScopePages $route | Where-Object {
        $_.user.login -ieq $Account -and ($_.body -like ('*' + $Item.sha.Substring(0,8) + '*') -or $_.body -like ('*' + $Item.marker + '*'))
    })
    if ($prior.Count) { Write-Host "Already addressed #$n $($prior[0].html_url)"; return }
    Assert-CoreScopeText $Item.body
    if (-not $Submit) { Write-Host "Would post on $site/pull/$n"; return }
    $posted = Invoke-CoreScopeApi $route @{ body = $Item.body }
    if (-not $posted.id) { throw "Missing comment ID for #$n. Check GitHub before retrying." }
    $check = Invoke-CoreScopeApi "$api/issues/comments/$($posted.id)"
    if ($check.user.login -ine $Account -or $check.issue_url -notlike "*/issues/$n" -or ($check.body -replace '\r','').Trim() -cne $Item.body.Trim()) {
        throw "Readback mismatch for #$n. Inspect the conversation."
    }
    Write-Host "Verified $($check.html_url)"
}

function Set-CoreScopeCopyReady {
    $pull = Get-CoreScopeReviewedPull $batch.ready
    if (-not $pull) { return }
    if ($pull.draft -eq $false) { Write-Host 'Already ready #2792'; return }
    $query = 'query { repository(owner:"{OWNER}",name:"CoreScope") { pullRequest(number:2792) { headRefOid mergeable reviewDecision reviewThreads(first:100) { pageInfo { hasNextPage } nodes { isResolved } } } } }'
    $query = $query.Replace('{OWNER}', $upstream.Split('/')[0])
    $reviews = Invoke-CoreScopeApi 'graphql' @{ query = $query }
    $pr = $reviews.data.repository.pullRequest
    if ($reviews.errors -or $pr.headRefOid -ne $batch.ready.sha -or $pr.mergeable -ne 'MERGEABLE' -or
        $pr.reviewDecision -eq 'CHANGES_REQUESTED' -or $pr.reviewThreads.pageInfo.hasNextPage -ne $false -or
        @($pr.reviewThreads.nodes | Where-Object { $_.isResolved -ne $true }).Count) {
        Add-CoreScopeHold 'Check mergeability and review threads on #2792.'
        return
    }
    $runs = Invoke-CoreScopeApi "$api/actions/runs?head_sha=$($batch.ready.sha)&event=pull_request&per_page=100"
    if ($runs.total_count -ne 1 -or $runs.workflow_runs[0].id -ne $batch.ready.run -or $runs.workflow_runs[0].conclusion -ne 'success') {
        Add-CoreScopeHold 'The CI checks for #2792 have changed. Review the latest results.'
        return
    }
    if (-not $Submit) { Write-Host 'Would mark #2792 ready for review'; return }
    Assert-CoreScopeIdentity
    & $cli pr ready 2792 --repo "github.com/$upstream"
    if ($LASTEXITCODE -ne 0) { throw 'Could not mark #2792 ready.' }
    $check = Get-CoreScopeReviewedPull $batch.ready
    if (-not $check -or $check.draft -ne $false) { throw 'GitHub still reports #2792 as a draft.' }
    Write-Host "Verified $site/pull/2792 is ready for review"
}

function New-CoreScopePull($Item) {
    $branch = $Item.branch
    $head = "$Account" + ':' + $branch
    $filter = [Uri]::EscapeDataString($head)
    $existing = @(Get-CoreScopePages "$api/pulls?state=all&head=$filter")
    if ($existing.Count) {
        Write-Host "Already submitted $branch $($existing[0].html_url) ($($existing[0].state))"
        return
    }
    $ref = Invoke-CoreScopeApi "repos/$($fork.full_name)/git/ref/heads/$branch"
    if ($ref.object.sha -ne $Item.sha) { Add-CoreScopeHold "Fork revision changed for $branch."; return }
    $base = Invoke-CoreScopeApi "$api/git/ref/heads/master"
    if ($base.object.sha -ne $batch.base) { throw 'Upstream master moved. Compare and retest before submitting.' }
    $range = Invoke-CoreScopeApi "repos/$($fork.full_name)/compare/$($batch.base)...$($Item.sha)"
    if ($range.status -ne 'ahead' -or $range.behind_by -ne 0 -or $range.ahead_by -ne $Item.count -or
        $range.merge_base_commit.sha -ne $batch.base -or $range.commits[0].sha -ne $Item.red -or
        $range.files.Count -ne $Item.files) { throw "Unexpected comparison for $branch." }
    if ($Item.issue) {
        $issue = Invoke-CoreScopeApi "$api/issues/$($Item.issue)"
        if ($issue.state -ne 'open' -or $issue.pull_request) { Add-CoreScopeHold "Check issue #$($Item.issue) before continuing."; return }
    }
    $matches = @(Get-CoreScopePages "$api/pulls?state=open&base=master" | Where-Object {
        $_.head.sha -eq $Item.sha -or $_.title -eq $Item.title -or $_.title -match $Item.topic -or
        ($Item.issue -and $_.body -match ('(?im)\b(?:fix(?:es|ed)?|clos(?:e|es|ed)|resolv(?:e|es|ed))\s+#' + $Item.issue + '\b'))
    })
    if ($matches.Count) { Add-CoreScopeHold "Possible duplicate for $branch. Check $($matches[0].html_url)"; return }
    Assert-CoreScopeText ($Item.title + ' ' + $Item.body)
    if (-not $Submit) { Write-Host "Would open $branch - $($Item.title)"; return }
    # Use a JSON file with an explicit head so gh cannot push a local branch.
    $made = Invoke-CoreScopeApi "$api/pulls" @{
        base = 'master'
        head = $head
        title = $Item.title
        body = $Item.body
        draft = $false
        maintainer_can_modify = $false
    }
    if (-not $made.number) { throw "No PR number returned for $branch. Inspect GitHub." }
    $result = Invoke-CoreScopeApi "$api/pulls/$($made.number)"
    if ($result.head.sha -ne $Item.sha -or $result.head.repo.id -ne $fork.id -or $result.base.sha -ne $batch.base -or
        $result.head.ref -ne $branch -or $result.base.ref -ne 'master' -or $result.user.login -ine $Account -or
        $result.state -ne 'open' -or $result.draft -ne $false -or $result.title -cne $Item.title -or
        ($result.body -replace '\r','').Trim() -cne $Item.body.Trim()) {
        throw "Readback mismatch. Inspect $site/pull/$($made.number)"
    }
    Write-Host "Verified $($result.html_url)"
    Write-Host "Check CI at $($result.html_url)/checks"
}

$fork = Invoke-CoreScopeApi 'repositories/1358347017'
if ($fork.id -ne 1358347017 -or $fork.fork -ne $true -or $fork.parent.id -ne 1185625342 -or
    $fork.parent.full_name -ine $upstream) { throw 'Repository identity or fork relationship changed.' }
Assert-CoreScopeIdentity
if ($Submit) { Write-Host "Submitting as $Account to $upstream" }
else { Write-Host "Read-only check as $Account. Add -Submit to publish." }

# Scan the complete batch before the first write, then each payload just before sending.
foreach ($comment in $batch.comments) { Assert-CoreScopeText $comment.body }
foreach ($proposal in $batch.proposals) { Assert-CoreScopeText ($proposal.title + ' ' + $proposal.body) }

Set-CoreScopeCopyReady
foreach ($comment in $batch.comments) { Send-CoreScopeFollowUp $comment }
foreach ($proposal in $batch.proposals) { New-CoreScopePull $proposal }
if ($held.Count) { throw "Held $($held.Count) item(s) for review. See the warnings above." }
if ($Submit) { Write-Host 'Submission checks complete. No merges, deployment or branch updates requested.' }
else { Write-Host 'Preview complete. No GitHub changes made.' }
