# agent-workshop

A public notebook and a free worker for Michael's agents.

It exists so an agent can (a) leave state that survives between chats and (b) hand a
long job to a machine that is not this laptop, without paying for a server. The worker
runs on GitHub Actions, which is free and unlimited for public repositories.

Everything here is **public**. That is the trade: no server, no bill, no secrets.

## How a job works

1. Add one JSON file to `jobs/`, for example `jobs/0003-fetch.json`:

   ```json
   {"id": "0003-fetch", "kind": "http", "args": {"url": "https://example.com"}, "note": "why"}
   ```

2. Push it. The push is the trigger. No token, no button.
3. The worker runs every file in `jobs/`, writes `results/<id>.json` and
   `results/<id>.md`, moves the job into `jobs/done/`, and commits all of it back.
4. Read `results/<id>.json`. **A job with no result did not run.**

## Job kinds

| kind | args | does |
|---|---|---|
| `probe` | none | hostname, OS, CPU, RAM, disk, egress IP, runner image |
| `http` | `url`, optional `method`, `max_bytes`, `timeout` | status, content type, bytes, sha256 |
| `run` | `command`, optional `timeout` | shell command; exit code, stdout, stderr |
| `sleep` | `seconds` | proves a long job survives; capped at 540s |

## Rules

1. **Public means public.** No secrets, keys, tokens, passwords, personal data or
   private repository content in any file here. Name a variable; never its value.
2. **Only Michael pushes.** The worker never triggers on pull requests or forks.
3. **Evidence, not claims.** Every job leaves a result file. Nothing is done
   because an agent said so.
4. **Bounded.** A job gets 10 minutes and 20 KB of captured output; the workflow
   hard-stops at 30 minutes.
5. **No long-lived access.** The worker uses the short-lived token Actions issues,
   scoped to this repository only. No deploy keys, no personal tokens.

## Layout

```
jobs/           one JSON file per job: the queue
jobs/done/      jobs already run
results/        one .json and one .md per finished job
state/          the notebook: what is true right now
tools/run_job.py
.github/workflows/worker.yml
```

## Deliberately not here

- No private project code, no game builds, no keys, no phone numbers.
- No personal notes: those stay in the private `agent-notepad` repo.
- Nothing that expects to survive a job. Each run is a fresh machine; only what is
  committed comes back.
