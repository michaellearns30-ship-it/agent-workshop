#!/usr/bin/env bash
# Run AFTER tools/cube_oneclick.sh. Proves the thing actually works:
#   template -> node quota -> sandbox -> command inside -> delete inside -> destroy.

echo "########## 1.5 node quota"
cubeopscli node list 2>&1 | head -20
NODE_ID=$(cubeopscli node list --json 2>/dev/null | python3 -c "
import json, sys
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
def walk(x):
    if isinstance(x, dict):
        for k, v in x.items():
            if k.lower() in ('hostid', 'host_id', 'node_id', 'nodeid') and isinstance(v, str):
                yield v
            else:
                yield from walk(v)
    elif isinstance(x, list):
        for i in x:
            yield from walk(i)
ids = list(dict.fromkeys(walk(d)))
print(ids[0] if ids else '')
")
echo "node id: ${NODE_ID:-NOT FOUND}"
if [ -n "$NODE_ID" ]; then
  echo "--- before ---"
  cubeopscli node quota get "$NODE_ID" 2>&1 | head -25
  echo "--- set ---"
  cubeopscli node quota set "$NODE_ID" --mcpu 4000 --mem 12288Mi --mvm 20 --create-concurrent 4 --operator proof 2>&1 | head -25
  echo "--- after ---"
  cubeopscli node quota get "$NODE_ID" 2>&1 | head -25
fi

python3 -m venv /tmp/csdk >/dev/null 2>&1
/tmp/csdk/bin/pip install --quiet --disable-pip-version-check cubesandbox 2>&1 | tail -2
export CUBE_API_URL=http://127.0.0.1:3000
/tmp/csdk/bin/python - <<'PY'
import time
from cubesandbox import Sandbox, Template, Config

c = Config()
print("\n########## 2. template")
verdict = {"template": "not attempted", "create": "not attempted",
           "command": "not attempted", "reset": "not attempted", "kill": "not attempted"}
name = None

def show(x, limit=400):
    return str(x)[:limit]

print("templates before:", Template.list(config=c))
try:
    tb = Template.build(image="python:3.11-slim", name="proof", writable_layer_size="2G",
                        cpu_count=2, memory_mb=2048, config=c)
    print("build started:", show(tb, 250))
    terminal = ("success", "succeeded", "ready", "failed", "error", "cancelled")
    status = tb
    for _ in range(90):
        time.sleep(5)
        status = Template.get_build_status(tb.template_id, tb.build_id, config=c)
        if str(getattr(status, "status", "")).lower() in terminal:
            break
    st = str(getattr(status, "status", "")).lower()
    info = Template.get(tb.template_id, config=c)
    print("template:", st, tb.template_id)
    verdict["template"] = f"{st} (id {tb.template_id})"
    name = getattr(info, "name", None) or tb.template_id
    if st not in ("success", "succeeded", "ready"):
        raise SystemExit(1)
except SystemExit:
    raise
except Exception as exc:
    verdict["template"] = f"FAILED {type(exc).__name__}: {show(exc, 300)}"
    print("template failed:", verdict["template"])

print("\n########## 3. sandbox")
sb = None
try:
    sb = Sandbox.create(template=name, config=c, timeout=300)
    verdict["create"] = "ok"
    print("CREATED:", show(getattr(sb, "sandbox_id", sb), 200))
except Exception as exc:
    verdict["create"] = f"FAILED {type(exc).__name__}: {show(exc, 300)}"
    print("create failed:", verdict["create"])

if sb is not None:
    try:
        out = sb.commands.run("echo MARKER-FROM-INSIDE-A-CUBESANDBOX; uname -a; id; cat /etc/os-release | head -2")
        print("\ncommand output:")
        print(show(out, 800))
        verdict["command"] = "ok" if "MARKER-FROM-INSIDE-A-CUBESANDBOX" in str(out) else f"ran, marker missing: {show(out, 200)}"
    except Exception as exc:
        verdict["command"] = f"FAILED {type(exc).__name__}: {show(exc, 300)}"
        print("command failed:", verdict["command"])

    try:
        sb.commands.run("mkdir -p /tmp/proof && echo one > /tmp/proof/f")
        print("\nbefore delete:", show(str(sb.commands.run("ls -la /tmp/proof")), 200))
        sb.commands.run("rm -rf /tmp/proof")
        after = str(sb.commands.run("ls /tmp/proof 2>&1 || echo REMOVED"))
        print("after delete:", show(after, 200))
        verdict["reset"] = "ok" if ("REMOVED" in after or "No such" in after) else f"unclear: {show(after, 200)}"
    except Exception as exc:
        verdict["reset"] = f"FAILED {type(exc).__name__}: {show(exc, 300)}"

    try:
        print("\nkill:", show(sb.kill(), 200))
        verdict["kill"] = "ok"
    except Exception as exc:
        verdict["kill"] = f"FAILED {type(exc).__name__}: {show(exc, 200)}"

try:
    print("sandboxes after kill:", Sandbox.list(config=c))
except Exception as exc:
    print("list failed:", show(exc, 200))

print("\n===== VERDICT =====")
for k, v in verdict.items():
    print(f"  {k:9} {v}")
ok = all(str(v).startswith(("ok", "success", "ready")) for v in (verdict["create"], verdict["command"], verdict["reset"], verdict["kill"]))
print("RESULT:", "PASS - a real sandbox ran a real command and was destroyed" if ok else "INCOMPLETE - see above")
PY
