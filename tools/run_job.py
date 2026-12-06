#!/usr/bin/env python3
"""Run every pending job in jobs/ and leave evidence in results/.

A job is one JSON file in jobs/:
    {"id": "0001-thing", "kind": "probe|http|run|sleep", "args": {...}, "note": "why"}

This repository is public: nothing secret goes in a job, nothing secret comes back.
A job with no result file did not run.
"""
import hashlib
import json
import os
import pathlib
import platform
import shutil
import socket
import subprocess
import time
import traceback
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[1]
JOBS = ROOT / "jobs"
DONE = JOBS / "done"
RESULTS = ROOT / "results"
BUDGET = 540
OUTPUT_LIMIT = 20_000
RUNNER_KEYS = ("RUNNER_OS", "RUNNER_ARCH", "RUNNER_NAME", "RUNNER_IMAGE_VERSION",
               "GITHUB_RUN_ID", "GITHUB_SHA", "GITHUB_WORKFLOW")


def utc():
    return time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())


def first_line(path, prefix):
    try:
        with open(path, encoding="utf-8") as fh:
            for line in fh:
                if line.startswith(prefix):
                    return line.split(":", 1)[1].strip()
    except OSError:
        pass
    return "unknown"


def egress_ip():
    try:
        with urllib.request.urlopen("https://api.ipify.org", timeout=15) as r:
            return r.read().decode().strip()
    except Exception as exc:  # reported, never raised
        return "unavailable: " + str(exc)


def probe(args):
    mem = first_line("/proc/meminfo", "MemTotal").split()
    return {
        "hostname": socket.gethostname(),
        "os": platform.platform(),
        "python": platform.python_version(),
        "cpus": os.cpu_count(),
        "cpu_model": first_line("/proc/cpuinfo", "model name"),
        "memory_mb": round(int(mem[0]) / 1024) if mem and mem[0].isdigit() else None,
        "disk_free_gb": round(shutil.disk_usage("/").free / 1e9, 1),
        "egress_ip": egress_ip(),
        "runner": {k: os.environ[k] for k in RUNNER_KEYS if k in os.environ},
    }


def http(args):
    url = args["url"]
    req = urllib.request.Request(url, method=args.get("method", "GET"),
                                headers={"user-agent": "agent-workshop/1"})
    start = time.time()
    with urllib.request.urlopen(req, timeout=int(args.get("timeout", 60))) as r:
        body = r.read(int(args.get("max_bytes", 262144)))
        return {"url": url, "status": r.status,
                "content_type": r.headers.get("content-type"),
                "bytes_read": len(body),
                "sha256": hashlib.sha256(body).hexdigest(),
                "seconds": round(time.time() - start, 2)}


def run(args):
    p = subprocess.run(args["command"], shell=True, capture_output=True, text=True,
                       timeout=int(args.get("timeout", 300)))
    return {"command": args["command"], "exit_code": p.returncode,
            "stdout": p.stdout[-OUTPUT_LIMIT:], "stderr": p.stderr[-OUTPUT_LIMIT:]}


def sleep(args):
    seconds = min(float(args.get("seconds", 5)), BUDGET)
    start = time.time()
    time.sleep(seconds)
    return {"slept": seconds, "wall_seconds": round(time.time() - start, 2)}


HANDLERS = {"probe": probe, "http": http, "run": run, "sleep": sleep}


def summarise(record):
    lines = [f"# {record['id']}", "",
             f"- kind: `{record['kind']}`",
             f"- ok: **{record['ok']}**",
             f"- ran: {record['started_utc']} → {record['finished_utc']} ({record['seconds']}s)"]
    if record.get("note"):
        lines.append(f"- note: {record['note']}")
    if record.get("error"):
        lines += ["", "## Error", "", "```", record["error"], "```"]
    if record.get("output") is not None:
        lines += ["", "## Output", "", "```json", json.dumps(record["output"], indent=2)[:OUTPUT_LIMIT], "```"]
    return "\n".join(lines) + "\n"


def run_one(path):
    clock, job = time.time(), {}
    started = utc()
    job_id = path.stem
    try:
        job = json.loads(path.read_text())
        job_id = str(job.get("id") or path.stem)
        handler = HANDLERS.get(job.get("kind", "probe"))
        if handler is None:
            raise ValueError(f"unknown kind {job.get('kind')!r}")
        output, ok, error = handler(job.get("args") or {}), True, None
    except Exception as exc:
        output, ok = None, False
        error = "".join(traceback.format_exception_only(type(exc), exc)).strip()
    record = {"id": job_id, "kind": job.get("kind"), "note": job.get("note"),
              "ok": ok, "error": error, "started_utc": started, "finished_utc": utc(),
              "seconds": round(time.time() - clock, 2), "args": job.get("args"),
              "output": output}
    RESULTS.mkdir(exist_ok=True)
    (RESULTS / f"{job_id}.json").write_text(json.dumps(record, indent=2) + "\n")
    (RESULTS / f"{job_id}.md").write_text(summarise(record))
    DONE.mkdir(parents=True, exist_ok=True)
    path.rename(DONE / path.name)
    print(json.dumps({"id": job_id, "ok": ok, "seconds": record["seconds"]}))
    return ok


def main():
    pending = sorted(JOBS.glob("*.json"))
    if not pending:
        print("no pending jobs")
        return 0
    start, failures = time.time(), 0
    for path in pending:
        if time.time() - start > BUDGET:
            print(f"budget spent; {path.name} stays queued")
            break
        print(f"--- {path.name}")
        failures += 0 if run_one(path) else 1
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
