"""Build and check synthetic fixture for the isolated #2396 round trip."""
from pathlib import Path
import sqlite3
import subprocess
import sys
import time

import dataset


def check(path):
    with sqlite3.connect(path) as db:
        result = db.execute("""
            SELECT count(*), count(distinct transmission_id),
                   sum(direction='tx'), sum(direction='rx'),
                   sum(snr IS NULL), sum(snr=0), count(distinct observer_idx)
            FROM observations
        """).fetchone()
        print(path.name, "observations, transmissions, TX, RX, absent SNR, zero SNR, observers", result)
        if (result[:2] != (90000, 30000) or min(result[2:6]) <= 0 or
                result[2] + result[3] != 90000 or result[6] != 48):
            raise ValueError("fixture coverage mismatch")
        if db.execute("PRAGMA integrity_check").fetchone() != ("ok",):
            raise ValueError("integrity failure")
        return result


def main(work):
    seed, back = work / "seed.db", work / "back.db"
    cli = str(work / "migrate")
    target = "postgres://corescope_writer@localhost:5432/replay?sslmode=disable"
    dataset.IATA = ["YKF", "YYZ", "YOW"]
    dataset.generate(str(seed), seed=2396, epoch=int(time.time()), packets=30000,
                     observations=90000, nodes=1000, observers=48, days=7)
    subprocess.run([cli, "-db", str(seed)], check=True)
    dataset.finish_migrated(str(seed))
    with sqlite3.connect(seed) as db:
        db.execute("UPDATE observations SET direction='tx',snr=NULL,rssi=NULL WHERE id%11=0")
        db.execute("UPDATE observations SET snr=0 WHERE id%17=0 AND direction='rx'")
    initial = check(seed)
    source, dest = "sqlite:" + str(seed), "sqlite:" + str(back)
    # The seed has only been through migrate -db, just like the E2E fixture.
    # Permit the absent async ledger on this generated input only.
    for args in [
        ["copy", "-allow-pending-migrations", "-from", source, "-to", target],
        ["verify", "-a", source, "-b", target],
        ["copy", "-from", target, "-to", dest],
        ["verify", "-a", target, "-b", dest],
        ["verify", "-a", source, "-b", dest],
    ]:
        start = time.monotonic()
        subprocess.run([cli, *args], check=True)
        print(args[0], "seconds", round(time.monotonic() - start, 2), flush=True)
    if check(back) != initial:
        raise ValueError("round-trip counts differ")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
