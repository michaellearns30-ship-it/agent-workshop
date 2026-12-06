# Notebook

Small on purpose. Rewrite it, never append. If it disagrees with `results/`, the
results are right.

## Now

- 2026-12-06: worker live and proven. Two jobs ran on a free GitHub runner and committed
their own results back. Queue is empty.

## Proven

- `results/0001-demo-probe.json` — run 47708433753 at 22:10:32Z, host `runnervm5g69j`:
Linux 7.0 (Azure), Python 3.14.4, 4 vCPU Intel Xeon Platinum 8370C, 15,982 MB RAM,
93.2 GB free disk.
- `results/0002-demo-http.json` — fetched `https://simplyluma.com/try`: HTTP 200,
text/html, 75,387 bytes, sha256 `94460b56…8a5`, 0.38s.
- Both job files moved to `jobs/done/`, so the queue advanced with nobody touching it.

## Limits

- One fresh machine per job; only committed files survive. A job over 6 hours is killed.
- No inbound network: this repository is the only channel in or out.
- Public repo, so no secrets and no personal data, ever.
- The free allowance is a policy, not a promise. If a run date looks stale, requeue the
demo job and check it still answers.

## Next

- Nothing queued. To use it: add `jobs/<id>.json`, commit, push. Result lands in
`results/<id>.json`.
