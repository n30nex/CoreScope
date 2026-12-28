package main

import (
	"errors"
	"fmt"
	"os"
	"testing"
	"time"
)

// This is an opt-in integration probe. Use the real FIFO, retry clock, SQL
// driver and writer against a disposable schema. Only the local proxy is cut.
// Each job has a distinct hash so the database cannot deduplicate a loss.
func TestReplayPG2396(t *testing.T) {
	if os.Getenv("CORESCOPE_RUN_OUTAGE") != "1" {
		t.Skip("set CORESCOPE_RUN_OUTAGE=1 on an isolated PostgreSQL test instance")
	}
	if os.Getenv("CORESCOPE_TEST_PG_DSN") == "" {
		t.Fatal("missing test database")
	}
	for _, tc := range []struct {
		down time.Duration
		jobs int
	}{
		{3 * time.Second, 20},
		{60 * time.Second, 389},
	} {
		t.Run(tc.down.String(), func(t *testing.T) {
			s, proxy := openProxiedPostgresStore(t)
			const id = "synthetic-receiver"
			if err := s.UpsertObserver(id, "Replay", "YKF", nil); err != nil {
				t.Fatal(err)
			}
			queue := NewIngestBuffer(tc.jobs + 2)
			queue.Start()
			queue.Ready()
			t.Cleanup(func() {
				queue.Stop()
				<-queue.Done()
			})
			type result struct {
				hash      string
				direction string
				err       error
			}
			results := make(chan result, tc.jobs+1)
			send := func(i int) {
				p := observationRetryPacket()
				p.Hash = fmt.Sprintf("%016x", i+1)
				p.Timestamp = time.Now().UTC().Format(time.RFC3339)
				p.ObserverID = id
				direction := "rx"
				if i%7 == 0 {
					direction = "tx"
				}
				p.Direction = &direction
				queue.Submit(func() {
					_, err := insertRetry.insertTransmissionHolding(s, "replay", p, nil)
					results <- result{p.Hash, direction, err}
				})
			}

			proxy.cut()
			start := time.Now()
			for i := 0; i < tc.jobs; i++ {
				time.Sleep(time.Until(start.Add(tc.down * time.Duration(i) / time.Duration(tc.jobs))))
				send(i)
			}
			time.Sleep(time.Until(start.Add(tc.down)))
			proxy.restore()
			elapsed := time.Since(start)
			send(tc.jobs) // independent recovery sentinel
			select {
			case <-pgReplayDrained(queue):
			case <-time.After(45 * time.Second):
				t.Fatal("queue did not drain after reconnect")
			}
			close(results)
			expected := make(map[string]string)
			var lost []string
			for r := range results {
				switch {
				case errors.Is(r.err, errInsertGaveUp):
					lost = append(lost, r.hash)
				case r.err != nil:
					t.Fatalf("unexpected error at %s: %v", r.hash, r.err)
				default:
					expected[r.hash] = r.direction
				}
			}
			sentinel := fmt.Sprintf("%016x", tc.jobs+1)
			if expected[sentinel] == "" || queue.Dropped() != 0 || len(expected)+len(lost) != tc.jobs+1 {
				t.Fatalf("queue drops=%d results=%d sentinel=%v", queue.Dropped(), len(expected)+len(lost), expected[sentinel])
			}
			tx, obs := countPacketRows(t, s)
			rows, err := s.db.Query("SELECT t.hash, o.direction FROM transmissions t JOIN observations o ON o.transmission_id=t.id JOIN observers r ON r.idx=o.observer_idx WHERE r.id='synthetic-receiver'")
			if err != nil {
				t.Fatal(err)
			}
			defer rows.Close()
			for rows.Next() {
				var h, direction string
				if err := rows.Scan(&h, &direction); err != nil {
					t.Fatal(err)
				}
				if expected[h] == "" || expected[h] != direction {
					t.Fatalf("duplicate, unexpected or wrong-direction observation %s/%s", h, direction)
				}
				delete(expected, h)
			}
			if err := rows.Err(); err != nil {
				t.Fatal(err)
			}
			giveUps := s.Stats.InsertRetryGiveUps.Load()
			t.Logf("REPLAY outage=%s submitted=%d persisted=%d giveUps=%d queueDrops=%d missing=%v recovery=ok", elapsed.Round(time.Millisecond), tc.jobs, obs-1, giveUps, queue.Dropped(), lost)
			if len(expected) != 0 || tx != obs || obs+len(lost) != tc.jobs+1 || giveUps != int64(len(lost)) {
				t.Fatalf("unaccounted data: missing=%v tx=%d obs=%d", expected, tx, obs)
			}
			if len(lost) != 0 {
				t.Errorf("lossless recovery failed: %d of %d writes expired", len(lost), tc.jobs)
			}
		})
	}
}

// The consumer must already be past its initial Ready select. The sentinel
// runs after every test packet and before we stop the worker.
func pgReplayDrained(q *IngestBuffer) <-chan struct{} {
	done := make(chan struct{})
	q.Submit(func() { close(done) })
	return done
}
