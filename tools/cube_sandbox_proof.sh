#!/usr/bin/env bash
# Run AFTER tools/cube_oneclick.sh. Proves the thing actually works:
#   build a template -> create a sandbox -> run a command inside it ->
#   write and delete a file inside it -> destroy it -> list again.

python3 -m venv /tmp/csdk >/dev/null 2>&1
/tmp/csdk/bin/pip install --quiet --disable-pip-version-check cubesandbox 2>&1 | tail -2
export CUBE_API_URL=http://127.0.0.1:3000
/tmp/csdk/bin/python - <<'PY'
import time
from cubesandbox import Sandbox, Template, Config

c = Config()
print("api_url:", c.api_url)
verdict = {"template": "not attempted", "create": "not attempted",
           "command": "not attempted", "reset": "not attempted", "kill": "not attempted"}
name = None

def show(x, limit=400):
    return str(x)[:limit]

print("\n[1] templates before:", Template.list(config=c))
try:
    tb = Template.build(
        image="python:3.11-slim",
        name="proof",
        writable_layer_size="2G",
        cpu_count=2,
        memory_mb=2048,
        config=c,
    )
    print("[1] build started:", show(tb, 300))
    terminal = ("success", "succeeded", "ready", "failed", "error", "cancelled")
    status = tb
    for _ in range(90):
        time.sleep(5)
        status = Template.get_build_status(tb.template_id, tb.build_id, config=c)
        print("    status:", getattr(status, "status", "?"), getattr(status, "progress", ""), show(getattr(status, "error_message", ""), 120))
        if str(getattr(status, "status", "")).lower() in terminal:
            break
    st = str(getattr(status, "status", "")).lower()
    info = Template.get(tb.template_id, config=c)
    print("[1] final:", st, "| template_id:", tb.template_id, "| cpu:", getattr(info, "cpu_count", None), "| mem_mb:", getattr(info, "memory_mb", None))
    verdict["template"] = f"{st} (id {tb.template_id})"
    name = getattr(info, "name", None) or tb.template_id
    if st not in ("success", "succeeded", "ready"):
        try:
            print("[1] build logs:", show(Template.get_build_logs(tb.template_id, tb.build_id, config=c), 1200))
        except Exception as exc:
            print("[1] no logs:", show(exc, 200))
        raise SystemExit(1)
except SystemExit:
    raise
except Exception as exc:
    verdict["template"] = f"FAILED {type(exc).__name__}: {show(exc, 300)}"
    print("[1] template build failed:", verdict["template"])

print("[1] usable template:", name)

sb = None
try:
    sb = Sandbox.create(template=name, config=c, timeout=300)
    verdict["create"] = "ok"
    print("\n[2] CREATED sandbox:", show(getattr(sb, "sandbox_id", sb), 200))
except Exception as exc:
    verdict["create"] = f"FAILED {type(exc).__name__}: {show(exc, 300)}"
    print("\n[2] create failed:", verdict["create"])
    print("[2] node/quota diagnostics:")
    import subprocess
    for cmd in (["cubeopscli", "--help"], ["cubemastercli", "--help"]):
        try:
            p = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
            print("  $", " ".join(cmd))
            print("   ", (p.stdout or p.stderr).strip()[:700].replace("\n", "\n    "))
        except Exception as exc2:
            print("  ", cmd[0], "failed:", show(exc2, 100))
    for url in ("http://127.0.0.1:3010/nodes", "http://127.0.0.1:3010/api/v1/nodes", "http://127.0.0.1:8089/nodes"):
        try:
            import urllib.request
            with urllib.request.urlopen(url, timeout=10) as r:
                print("  ", r.status, url, r.read(400).decode(errors="replace"))
        except Exception as exc3:
            print("  ", url, "->", show(exc3, 80))

if sb is not None:
    try:
        out = sb.commands.run("echo MARKER-FROM-INSIDE-A-CUBESANDBOX; uname -a; id; cat /etc/os-release | head -2")
        print("\n[3] command output:")
        print(show(out, 800))
        verdict["command"] = "ok" if "MARKER-FROM-INSIDE-A-CUBESANDBOX" in str(out) else f"ran, marker missing: {show(out, 200)}"
    except Exception as exc:
        verdict["command"] = f"FAILED {type(exc).__name__}: {show(exc, 300)}"
        print("\n[3] command failed:", verdict["command"])

    try:
        sb.commands.run("mkdir -p /tmp/proof && echo one > /tmp/proof/f")
        before = str(sb.commands.run("ls -la /tmp/proof"))
        print("\n[4] before delete:", show(before, 200))
        sb.commands.run("rm -rf /tmp/proof")
        after = str(sb.commands.run("ls /tmp/proof 2>&1 || echo REMOVED"))
        print("[4] after delete:", show(after, 200))
        verdict["reset"] = "ok" if ("REMOVED" in after or "No such" in after) else f"unclear: {show(after, 200)}"
    except Exception as exc:
        verdict["reset"] = f"FAILED {type(exc).__name__}: {show(exc, 300)}"

    try:
        print("\n[5] kill:", show(sb.kill(), 200))
        verdict["kill"] = "ok"
    except Exception as exc:
        verdict["kill"] = f"FAILED {type(exc).__name__}: {show(exc, 200)}"

try:
    print("[5] sandboxes after kill:", Sandbox.list(config=c))
except Exception as exc:
    print("[5] list failed:", show(exc, 200))

print("\n===== VERDICT =====")
for k, v in verdict.items():
    print(f"  {k:9} {v}")
ok = all(str(v).startswith(("ok", "success", "ready")) for v in (verdict["create"], verdict["command"], verdict["reset"], verdict["kill"]))
print("RESULT:", "PASS - a real sandbox ran a real command and was destroyed" if ok else "INCOMPLETE - see above")
PY
