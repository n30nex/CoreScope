package main

import (
	"context"
	"errors"
	"strings"
	"testing"
	"time"

	"github.com/meshcore-analyzer/dbschema/pgschema"
	"github.com/meshcore-analyzer/dbx/dbxtest"
)

// TestWaitForSchemaWaitsForTheIngestor: a server started beside an ingestor
// that is still migrating (the Docker image starts both at once) waits for
// the schema instead of exiting, and starts once the ingestor is done.
func TestWaitForSchemaWaitsForTheIngestor(t *testing.T) {
	db := dbxtest.OpenPostgres(t)
	applied := make(chan error, 1)
	go func() {
		time.Sleep(300 * time.Millisecond)
		applied <- pgschema.Apply(context.Background(), db, nil)
	}()
	start := time.Now()
	if err := waitForSchema(db, time.Minute, 20*time.Millisecond); err != nil {
		t.Fatalf("waitForSchema: %v", err)
	}
	if err := <-applied; err != nil {
		t.Fatalf("Apply: %v", err)
	}
	if time.Since(start) < 300*time.Millisecond {
		t.Error("waitForSchema returned before the schema was applied")
	}
}

// TestWaitForSchemaGivesUp: with no ingestor the wait is bounded and the
// error still tells the operator to start the ingestor.
func TestWaitForSchemaGivesUp(t *testing.T) {
	db := dbxtest.OpenPostgres(t)
	err := waitForSchema(db, 150*time.Millisecond, 20*time.Millisecond)
	if !errors.Is(err, pgschema.ErrSchemaBehind) || !strings.Contains(err.Error(), "start the ingestor first") || !strings.Contains(err.Error(), "waited") {
		t.Fatalf("waitForSchema with no ingestor = %v, want ErrSchemaBehind after the wait", err)
	}
}

// TestWaitForSchemaOtherErrorsReturnAtOnce: only a schema that is behind is
// waited for; a database that cannot be read fails startup at once.
func TestWaitForSchemaOtherErrorsReturnAtOnce(t *testing.T) {
	db := dbxtest.OpenPostgres(t)
	db.Close()
	start := time.Now()
	err := waitForSchema(db, time.Minute, 20*time.Millisecond)
	if err == nil || errors.Is(err, pgschema.ErrSchemaBehind) {
		t.Fatalf("waitForSchema on a closed pool = %v, want its error", err)
	}
	if time.Since(start) > 10*time.Second {
		t.Errorf("waitForSchema took %s on a closed pool; it should not wait", time.Since(start))
	}
}

// The wait for the ingestor can outlast the budget for any single startup
// check. Exercise the checks after the wait, not just waitForSchema itself.
func TestOpenPostgresDBAfterSlowSchema(t *testing.T) {
	if testing.Short() {
		t.Skip("requires a schema wait longer than the connection deadline")
	}
	previousWait := schemaWait
	schemaWait = pgOpenTimeout + 10*time.Second
	t.Cleanup(func() { schemaWait = previousWait })
	seed := pgSchemaSeed(t)
	_, _, dsn := pgTestRole(t, seed, pgReadOnlyGrants...)
	if _, err := seed.Exec("UPDATE schema_version SET version = 0 WHERE version = $1", pgschema.LatestVersion); err != nil {
		t.Fatal(err)
	}
	restored := make(chan error, 1)
	go func() {
		time.Sleep(pgOpenTimeout + time.Second)
		_, err := seed.Exec("UPDATE schema_version SET version = $1 WHERE version = 0", pgschema.LatestVersion)
		restored <- err
	}()
	db, err := OpenPostgresDB(dsn)
	if db != nil {
		defer db.Close()
	}
	if restoreErr := <-restored; restoreErr != nil {
		t.Fatal(restoreErr)
	}
	if err != nil {
		t.Fatalf("open after schema became ready: %v", err)
	}
	if db.stmtCountTransmissions == nil {
		t.Error("missing prepared statement after schema wait")
	}
}
