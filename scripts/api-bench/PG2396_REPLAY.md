# PostgreSQL qualification for CoreScope #2396

The target is zfouts/CoreScope at `2f69b157c0399931a5f86dc974ba03811a99d501`.
This branch adds only test code and a branch-scoped GitHub Actions job.
Use disposable databases and synthetic data. The writer, reader and local
test database credentials in the job are for its ephemeral service only.

## What the checks cover

* A reproducible synthetic mesh with 30,000 transmissions and 90,000
  observations, matching the size of the #2152 smoke profile. It spans seven
  days with 1,000 nodes, 48 observers, three region labels, TX, RX, absent
  signal and measured zero. The generator sets its clock at run time.
* The real migration CLI against PostgreSQL 17, first from SQLite and
  then to a fresh SQLite file. Verify each leg and compare the SQLite
  source and destination. The initial seed uses the same explicit allowance
  for unrun async migrations as the upstream test fixture. No dropped-data
  override is allowed. This is a test of synthetic data, not a measurement
  of production migration time or the account database.
* The existing two-backend ingest comparison and the partial-write retry
  regression, followed by independent real-time network cuts at a local
  proxy for 3 and 60 seconds. The queue accepts 20 and 389 jobs respectively.
  Each has a unique synthetic hash, with a separate post-reconnect probe.
  Inspect the REPLAY lines for actual counts. The test asserts every stored
  row belongs to the intended observer, accounts for every job and rejects
  any loss, even an explicitly counted retry expiry. The recovery probe
  is excluded from the reported traffic count. A failed lossless assertion
  after the 30-second retry budget is a measured result, not a reason to
  relax that assertion.

The proxy affects only the test writer. The exercise does not stop an
actual database process, use a broker, or replay any live packet payload.
It does not measure multi-server throughput, API latency or account migration.

## Reproduction

On the fork, select **PostgreSQL paired benchmark** and choose branch
`codex/pg2396-replay-20261228` with candidate
`2f69b157c0399931a5f86dc974ba03811a99d501`.
This branch uses its own read-only workflow. It has no publishing or deployment step.
The replay job only accepts this pinned candidate for manual runs.
The independent readiness job runs the API benchmark suite on the observation-count
fix at `3a226a2d076a05a15f83146f4cd34d3ddc4116e7`.

The steps in `.github/workflows/postgres-benchmark.yml` also work in an isolated
Linux environment with Go, cgo, Docker, Python 3 and the disposable PostgreSQL 17
service described in the workflow. Never point the role bootstrap or test DSN
at an existing deployment.
