#requires -Version 5.1
<#
.SYNOPSIS
Post reviewed CoreScope feedback and submit the two independent fixes.
.DESCRIPTION
Requires gh signed in to github.com as the owner of the reviewed fork.
Without -Submit, print the proposals after read-only checks. With -Submit,
write only the listed review comments and two pull requests. A rerun skips
prior submissions, including closed PRs. Changed items are held for review.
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
  "base": "e4add9b8cfd915a3dd17ce4b374d34127f777cfc",
  "comments": [
    {
      "number": 2800,
      "sha": "9d46053bf2f02cbadae23e676c04f885cec127c6",
      "draft": false,
      "updated": "2026-12-26T09:40:53Z",
      "comments": 0,
      "inline": 0,
      "patch": {
        "branch": "review/2800-generated-compression",
        "sha": "8ef72778a61f40defc479b53a354f7a96368ae3d"
      },
      "marker": "8ef72778a61f40defc479b53a354f7a96368ae3d",
      "body": "I tested fresh setup at `9d46053b`. Both Compose variants mount `caddy-config/Caddyfile` over the image file, so the new compression directive disappears on a normal install. The HTTPS, HTTP and fallback paths all generated a proxy without `encode zstd gzip`.\n\n[Setup patch and regression tests](https://github.com/Kpa-clawbot/CoreScope/compare/9d46053bf2f02cbadae23e676c04f885cec127c6...8ef72778a61f40defc479b53a354f7a96368ae3d) cover those paths and staging. All 18 management checks passed with Docker and external commands stubbed, including preserving an operator-edited Caddyfile.\n\nOne separate qualification on the 64 MiB claim. [The Alpine 3.24 broker build](https://github.com/alpinelinux/aports/blob/6ba438917400ad99077054a5bc71637cf6a0fb07/main/mosquitto/APKBUILD#L64-L76) sets `WITH_MEMORY_TRACKING=no`. The [non-tracking allocator](https://github.com/eclipse-mosquitto/mosquitto/blob/99fa50f30e325609394c324c8ff71cfbbe95d8ab/libcommon/memory_common.c#L244-L261) calls the system allocator directly. The 70 KB publish tests the packet-size limit. I'd qualify the heap-limit claim unless it's measured on a tracking-enabled build."
    },
    {
      "number": 2801,
      "sha": "5dad2a1f76955f140a1dd3137f774d331fe9afc2",
      "draft": false,
      "updated": "2026-12-26T09:40:55Z",
      "comments": 0,
      "inline": 0,
      "patch": {
        "branch": "review/2801-keep-unique-hash",
        "sha": "6f1d4b8d645e229ee0fb52f0a070c9901954c63a"
      },
      "marker": "6f1d4b8d645e229ee0fb52f0a070c9901954c63a",
      "body": "I reproduced two index-coverage failures at `5dad2a1f` in temporary SQLite databases.\n\n- On a legacy table with only `CREATE UNIQUE INDEX idx_transmissions_hash ON transmissions(hash)`, the index counts as its own replacement. Startup drops it, then a duplicate hash can be inserted.\n- A unique index on `(lower(hash), hash)` also passed the single-column check. The expression has a NULL column name, which `group_concat` skips.\n\n[Regression tests and fix](https://github.com/Kpa-clawbot/CoreScope/compare/5dad2a1f76955f140a1dd3137f774d331fe9afc2...6f1d4b8d645e229ee0fb52f0a070c9901954c63a) exclude the candidate index by name and count every key column, including expressions. The dbschema and ingestor suites passed. The tests also exercise repeated startup and keep the existing case where an independent unique hash index really does cover the lookup."
    },
    {
      "number": 2802,
      "sha": "1ad15a4974d5bd6210fd781abe33bcc0cd8f462e",
      "draft": false,
      "updated": "2026-12-26T09:40:56Z",
      "comments": 0,
      "inline": 0,
      "patch": null,
      "marker": "cap=true complete=false failed=true ratio=0.33",
      "body": "I isolated a startup status problem at `1ad15a49` in [loadBackgroundChunks](https://github.com/Kpa-clawbot/CoreScope/blob/1ad15a4974d5bd6210fd781abe33bcc0cd8f462e/cmd/server/store.go#L1662-L1679). My synthetic fixture had 168 h retention, a 1 h hot window and three retained rows. With one row loaded and tracked bytes set to exactly the 1 MiB cap, I got `cap=true complete=false failed=true ratio=0.33`. There was no chunk error.\n\nThe new cap check ends the loop, then [the coverage check](https://github.com/Kpa-clawbot/CoreScope/blob/1ad15a4974d5bd6210fd781abe33bcc0cd8f462e/cmd/server/store.go#L1743-L1778) compares the partial cache against all retained rows. Could the intentional cap use the same completion semantics as `hotStartupHours=0` while keeping the measured coverage and SQL fallback? A genuine short read or failed chunk should still fail. I'd add this as a paired test with the same retention and memory settings, toggling the hot window."
    },
    {
      "number": 2803,
      "sha": "7bb317bd92bb468b4b6fa6507bb2e43badd6c150",
      "draft": false,
      "updated": "2026-12-26T09:40:58Z",
      "comments": 0,
      "inline": 0,
      "patch": {
        "branch": "review/2803-live-teardown-clock",
        "sha": "934a860d3081fb07f31466cf3aa53a0463d37730"
      },
      "marker": "934a860d3081fb07f31466cf3aa53a0463d37730",
      "body": "I traced the three Live failures in [the downstream CI run](https://github.com/Kpa-clawbot/CoreScope/actions/runs/51929596484/job/160661095952) back to `7bb317bd`. The teardown harness evaluates Live without app.js, so it has no `setVisibleInterval`. The mount fails before the zoom and listener assertions.\n\n[Harness patch and regression](https://github.com/Kpa-clawbot/CoreScope/compare/7bb317bd92bb468b4b6fa6507bb2e43badd6c150...934a860d3081fb07f31466cf3aa53a0463d37730) use the existing test clock and return a real cancellation function. Ten mount/destroy cycles now check that the interval count returns to baseline. All 19 teardown checks passed with the Live and roles files from this head and from both downstream PRs (2804 and 2805). The 10 idle/cache checks and the Chromium graph test passed too. No production fallback needed."
    },
    {
      "number": 2804,
      "sha": "82585422e0e1bdebf59c19ffa58658e3720b6628",
      "draft": false,
      "updated": "2026-12-26T09:40:59Z",
      "comments": 0,
      "inline": 0,
      "patch": null,
      "marker": "The incomplete frame is exactly as long as its header",
      "body": "I reproduced a change in region placement at `82585422` with compact reads enabled. In [TestNodeRegionPlacementIncompleteFrames](https://github.com/Kpa-clawbot/CoreScope/blob/82585422e0e1bdebf59c19ffa58658e3720b6628/cmd/server/region_reception_test.go#L232-L284), set `db.compactStorage = true` just after `db.hasObsRawHex = true` and run `go -C cmd/server test -count=1 -run '^TestNodeRegionPlacementIncompleteFrames$' .`.\n\nThe existing synthetic `received-truncated` case switches from `observer_scan` to `zero_hop`. The incomplete frame is exactly as long as its header. [ReconstructRawHex](https://github.com/Kpa-clawbot/CoreScope/blob/82585422e0e1bdebf59c19ffa58658e3720b6628/internal/packetpath/path.go#L147-L155) therefore fills in a payload the receiver never supplied. This also affects a mixed database where compaction deliberately left that row untouched.\n\nCould we mark only rows that were actually shortened, use that marker in both the Go and offline conversion paths, and run the placement test in both modes? That would keep genuine truncation distinct from a compact row even when the two have identical header bytes."
    },
    {
      "number": 2805,
      "sha": "ea734337a8b39a8049526503c4678a2aef62abc1",
      "draft": false,
      "updated": "2026-12-26T09:41:01Z",
      "comments": 0,
      "inline": 0,
      "patch": {
        "branch": "review/2805-window-prefixes",
        "sha": "e5259935891085079d8104cebe916df2b16a5878"
      },
      "marker": "e5259935891085079d8104cebe916df2b16a5878",
      "body": "At `ea734337` I folded two synthetic observations of one relay into separate ten-minute buckets. The earlier bucket used a two-byte prefix and the later one used one byte. Querying only the later bucket returned the longer prefix. Pruning the earlier bucket still left the wrong prefix in the result.\n\n[Regression and fix](https://github.com/Kpa-clawbot/CoreScope/compare/ea734337a8b39a8049526503c4678a2aef62abc1...e5259935891085079d8104cebe916df2b16a5878) keep the interned prefix ID alongside each bucket's relay count. That adds one uint32 to the existing value. Only buckets selected for the query contribute to the longest prefix. The combined window, narrow window and post-prune assertions now pass, along with the focused topology and rollup tests.\n\nSeparately, the intern tables still retain identifiers after the last bucket using them expires. A long-running churn test would help quantify that retained state."
    },
    {
      "number": 2809,
      "sha": "eb23fa64ae9debeaf24413c805a2d1327c0d9941",
      "draft": false,
      "updated": "2026-12-28T14:28:19Z",
      "comments": 0,
      "inline": 0,
      "patch": {
        "branch": "review/2809-ranges-and-tests",
        "sha": "4032d605507c2474adfddd2216a6cd920dfe4dbd"
      },
      "marker": "4032d605507c2474adfddd2216a6cd920dfe4dbd",
      "body": "Two tests need updating at `eb23fa64`. I reproduced both using the server test harness.\n\n- `TestViewshedCellKm` still expects 0.667 km at 100 km. The new cap returns 0.5.\n- With the harness's normal zero fast-wait budget, `TestPlannerConfigCustomRangesKm` receives a valid queued HTTP 202 for 150 km and fails before the result is ready.\n\n[Tests and documentation patch](https://github.com/Kpa-clawbot/CoreScope/compare/eb23fa64ae9debeaf24413c805a2d1327c0d9941...4032d605507c2474adfddd2216a6cd920dfe4dbd) poll for completion, check the actual range and cell width, and cover the 75 km boundary through 200 km. It also documents `planner.rangesKm` in the example config and API guide. The example keeps the built-in defaults. `go -C cmd/server test -count=1 -run 'Planner|Viewshed' .` passed."
    },
    {
      "number": 2396,
      "sha": "2f69b157c0399931a5f86dc974ba03811a99d501",
      "draft": false,
      "updated": "2026-12-28T23:10:08Z",
      "comments": 45,
      "inline": 0,
      "patch": {
        "branch": "review/2396-schema-wait-deadline",
        "sha": "42426394fb062e06f65386179f3bfc66e73f94b2"
      },
      "marker": "42426394fb062e06f65386179f3bfc66e73f94b2",
      "body": "I reproduced a startup timeout at `2f69b157` on an isolated PostgreSQL 18.7 instance. I temporarily removed the latest version number from a disposable schema for 31 seconds, then restored the current version. The reader reached schema detection after about 32 seconds and returned `schema detection: acquire connection: context deadline exceeded`.\n\n[OpenPostgresDB](https://github.com/Kpa-clawbot/CoreScope/blob/2f69b157c0399931a5f86dc974ba03811a99d501/cmd/server/db_postgres.go#L178-L209) starts its 30-second context before the schema wait, which can take 30 minutes. After that wait succeeds, the connection acquisition still uses the expired context.\n\n[Regression and fix](https://github.com/Kpa-clawbot/CoreScope/compare/2f69b157c0399931a5f86dc974ba03811a99d501...42426394fb062e06f65386179f3bfc66e73f94b2) end the precheck deadline before waiting and give detection and control setup a fresh budget. The reader then opened and prepared statements successfully. All six focused startup and schema-wait checks passed. The patch leaves production SQL, migrations and queue policy unchanged."
    },
    {
      "number": 2365,
      "sha": "d5bd854c25370e1f5a7046c22315636c138cf499",
      "draft": false,
      "updated": "2026-12-19T22:19:18Z",
      "comments": 2,
      "inline": 0,
      "patch": {
        "branch": "fix/live-region-feed-rebuild",
        "sha": "3104b0865052789572445de72f8ef0d63b5cb6fb"
      },
      "marker": "3104b0865052789572445de72f8ef0d63b5cb6fb",
      "body": "One interaction with the Radio picker at `d5bd854c` that is separate from the earlier picker and lint feedback. The picker calls `rebuildFeedList()`. Incoming groups pass through `packetMatchesRegion`, but rebuilding the feed can bring back a group heard only outside the selected region.\n\nI reproduced the underlying issue on current master in Chromium with local-only, remote-only and mixed groups. [The standalone fix](https://github.com/Kpa-clawbot/CoreScope/compare/e4add9b8cfd915a3dd17ce4b374d34127f777cfc...3104b0865052789572445de72f8ef0d63b5cb6fb) applies the region selection to the whole group before the row limit and refreshes on switch or clear. When rebasing the picker, please keep the radio check alongside that group check. A useful case is two groups on the same radio, only one heard in the selected region."
    },
    {
      "number": 2384,
      "sha": "d42c3fa41f166703da61f22a206b2982427d6a32",
      "draft": true,
      "updated": "2026-12-19T22:10:21Z",
      "comments": 2,
      "inline": 0,
      "patch": null,
      "marker": "kept the drawer usable with its neutral label",
      "body": "I checked one failure mode on the draft at `d42c3fa4` in Chromium at 1280 px. With `build-info.js` loaded, the navigation drawer opened. Blocking just that script made `BuildInfo.health()` throw before the drawer could open.\n\nIn [nav-drawer.js](https://github.com/Kpa-clawbot/CoreScope/blob/d42c3fa41f166703da61f22a206b2982427d6a32/public/nav-drawer.js#L254-L262), changing the call to `if (versionEl && window.BuildInfo) fillVersion(versionEl);` kept the drawer usable with its neutral label. I verified the normal, missing-script and guarded cases against the same build."
    }
  ],
  "proposals": [
    {
      "branch": "fix/live-region-feed-rebuild",
      "base": "e4add9b8cfd915a3dd17ce4b374d34127f777cfc",
      "sha": "3104b0865052789572445de72f8ef0d63b5cb6fb",
      "red": "385a8b1a076dc1e6e6fb15e628a017de985b5eea",
      "count": 5,
      "files": 3,
      "run": 52409787794,
      "topic": "(?:region.*(?:feed|rebuild)|(?:feed|rebuild).*region|live.*region filter)",
      "title": "Keep the Live feed in the selected region when rebuilding buffered packets",
      "body": "Red commit: `385a8b1a076dc1e6e6fb15e628a017de985b5eea` (CI run: 52407794748, isolated runner)\n\nA region selection filtered new packets, but already visible rows stayed on screen. Rebuilding from the buffer could then restore packets heard entirely outside the selected region. This affects current master independently of the Radio picker in #2365.\n\n- Rebuild on region changes and when the observer roster arrives for the current visit. Test the whole group before counting it against the row limit. A group heard in both regions remains visible.\n- Let the propagation timer render pending observations exactly once. During pause, keep the buffer boundary at the last visible arrival, including when an older timestamp arrives late. Replay pages retain their existing time cutoff.\n\nThe rebuild computes the selected codes and pending packet identities once. The extra work is linear in the selected codes, pending observations and retained buffer. The existing sort is unchanged. No additional requests or settings.\n\n## Verification\n\nThe original unit and Chromium regressions failed. A second test-only commit `81f5a003f8f92b631e91587c45f2982f3d435b6f` reproduced double counting during propagation and the paused-feed issue (run 52408343547). A test-only follow-up loads the shared packet helpers in the region fixture for compatibility with #2812. The final tree passed 14 region unit cases, all eight Chromium region cases, 19 map teardown checks, the frontend suite and ESLint.\n\nBrowser verified: `http://localhost:13581/#/live` with synthetic API responses.\n\nE2E assertions added: `tests/e2e/test-issue-1136-live-region-e2e.js:130`, `:158` and `:174`.\n\n## Preflight overrides\n\nThe runner is private. On the first public red commit, use `node tests/unit/test-live-region-filter.js`. The browser cases use the existing region E2E suite."
    },
    {
      "branch": "fix/channel-preview-fields",
      "base": "e4add9b8cfd915a3dd17ce4b374d34127f777cfc",
      "sha": "9905f7189d9f0dcecbb079ec1ed989aa3597cc51",
      "red": "de964b6e30ecbfdc25a40efd1cf4b3f051abdbd7",
      "count": 2,
      "files": 2,
      "run": 52408048190,
      "topic": "(?:channel.*preview|(?:senderless|stale sender|previous sender).*channel|channel.*(?:senderless|stale sender|previous sender))",
      "title": "Keep the channel preview sender and text on the same message",
      "body": "Red commit: `de964b6e30ecbfdc25a40efd1cf4b3f051abdbd7` (CI run: 52407397798, isolated runner)\n\nIn the in-memory channel list, a senderless message could display under the previous author's name. If its text was empty, both fields could come from the earlier message. The SQL path already builds the preview from a single row.\n\nClear both preview fields when a newer row wins, then fill only what that row supplies. This keeps activity, message counts and the existing tie rule intact. It adds two assignments to the existing pass with no new allocation, query or setting.\n\nThe problem occurs with ordinary text messages on master. I found it while reviewing #2715. This patch only changes existing text previews.\n\n## Verification\n\nThe omitted-sender and empty-text cases failed before the change. Both insertion orders and a named-sender control now pass, as do the focused channel tests and `make test`. In Chromium the synthetic senderless channel displayed the message count, while the named control still displayed its author and text.\n\nBrowser verified: `http://localhost:13581/#/channels` with responses generated by the patched packet store.\n\n## Preflight overrides\n\nThe runner is private. Reproduce on the public red commit with `go -C cmd/server test -count=1 -run '^TestChannelPreviewUsesOnlyLatestMessage$' .`."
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
            if ($Route -ne "$api/pulls" -and $Route -notmatch '^repos/Kpa-clawbot/CoreScope/issues/(2365|2384|2396|2800|2801|2802|2803|2804|2805|2809)/comments$') {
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
    $matches = @(Get-CoreScopePages "$api/pulls?state=open&base=master" | Where-Object {
        $_.head.sha -eq $Item.sha -or $_.title -eq $Item.title -or $_.title -match $Item.topic
    })
    if ($matches.Count) { Add-CoreScopeHold "Possible duplicate for $branch. Check $($matches[0].html_url)"; return }
    Assert-CoreScopeText ($Item.title + ' ' + $Item.body)
    if (-not $Submit) { Write-Host "Would open $branch - $($Item.title)"; Write-Host $Item.body; return }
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

foreach ($comment in $batch.comments) { Send-CoreScopeReview $comment }
foreach ($proposal in $batch.proposals) { New-CoreScopePull $proposal }
if ($held.Count) { throw "Held $($held.Count) item(s) for review. See the warnings above." }
if ($Submit) { Write-Host 'Submission checks complete. No merges, deployment or branch updates requested.' }
else { Write-Host 'Preview complete. No GitHub changes made.' }
