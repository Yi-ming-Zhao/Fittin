# Web storage test (fittin-2-0, task 1.2)

**Question:** can the real `fittin-store` crate keep training data safely in a browser, fast enough?
**Answer:** yes, in Chromium. Firefox and Safari are not tested yet.

The store runs unchanged in a dedicated worker. `sqlite-wasm-vfs` (`sahpool`) keeps the file in the
browser's private file system (OPFS). Measured on 2026-12-18 in headless Chromium, 4 virtual CPUs:

| | |
|---|---|
| Start after a browser restart (load, storage, open) | about 170 ms |
| One saved action (a transaction of 21 rows) | 1.1 ms median, 5 ms p99 |
| Progress chart of one lift over 200,000 sets | 8 ms |
| Download size of the core | 0.65 MB compressed |
| Disk cut off at each of 26 operations of a commit, then again halfway through each | 52 of 52 recovered: no half-written step, no saved step lost |

`run.py` fails if the store's journal is switched off, so the last line means something. An earlier
version only killed the worker, and passed without a journal: Chromium lets the running task finish.

## What this means for the app

- One worker owns the database, and only **one tab** can open it. A second tab gets an error at once.
  The app must say "Fittin is open in another tab" and offer to take over.
- The browser has no WAL, so `Store::open` uses a rollback journal there.
- No cross-origin isolation headers are needed, so map tiles and the agent are not affected.
- Browsers may delete site data. The app must ask for persistent storage and keep offering backups.

## Run

```sh
./build.sh
python3 run.py      # needs: pip install playwright && playwright install chromium
```
