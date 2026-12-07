#!/usr/bin/env bash
# Run AFTER tools/cube_oneclick.sh. Proves the thing actually works:
#   template -> node quota -> sandbox -> command inside -> delete inside -> destroy.

echo "########## 1.5 node quota"
cubeopscli node list 2>&1 | head -10
NODE_ID=$(cubeopscli node list 2>/dev/null | awk 'NR>1 && NF {print $1; exit}')
echo "node id: ${NODE_ID:-NOT FOUND}"
if [ -n "$NODE_ID" ]; then
  echo "--- before ---"; cubeopscli node quota get "$NODE_ID" 2>&1 | head -20
  echo "--- set ---";    cubeopscli node quota set "$NODE_ID" --mcpu 4000 --mem 12288Mi --mvm 20 --create-concurrent 4 --operator proof 2>&1 | head -20
  echo "--- after ---";  cubeopscli node quota get "$NODE_ID" 2>&1 | head -20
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

def build_once():
    tb = Template.build(image="python:3.11-slim", name="proof", writable_layer_size="2G",
                        cpu_count=2, memory_mb=2048, config=c)
    print("build started:", show(tb, 220))
    terminal = ("success", "succeeded", "ready", "failed", "error", "cancelled")
    status = tb
    for _ in range(90):
        time.sleep(5)
        status = Template.get_build_status(tb.template_id, tb.build_id, config=c)
        st = str(getattr(status, "status", "")).lower()
        if st in terminal:
            break
    return tb, str(getattr(status, "status", "")).lower(), status

print("templates before:", Template.list(config=c))
for attempt in (1, 2):
    try:
        tb, st, status = build_once()
        print(f"attempt {attempt}: status={st} id={tb.template_id} err={show(getattr(status, 'error_message', ''), 200)}")
        verdict["template"] = f"{st} (id {tb.template_id})"
        if st in ("success", "succeeded", "ready"):
            info = Template.get(tb.template_id, config=c)
            name = getattr(info, "name", None) or tb.template_id
            print("template cpu/mem:", getattr(info, "cpu_count", None), getattr(info, "memory_mb", None))
            break
        try:
            print("build logs:", show(Template.get_build_logs(tb.template_id, tb.build_id, config=c), 900))
        except Exception as exc:
            print("no logs:", show(exc, 150))
    except Exception as exc:
        verdict["template"] = f"FAILED {type(exc).__name__}: {show(exc, 300)}"
        print(f"attempt {attempt} raised:", verdict["template"])

print("usable template:", name)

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
        print(show(out, 900))
        verdict["command"] = "ok" if "MARKER-FROM-INSIDE-A-CUBESANDBOX" in str(out) else f"ran, marker missing: {show(out, 200)}"
    except Exception as exc:
        verdict["command"] = f"FAILED {type(exc).__name__}: {show(exc, 300)}"
        print("command failed:", verdict["command"])

    try:
        sb.commands.run("mkdir -p /tmp/proof && echo one > /tmp/proof/f")
        print("\nbefore delete:", show(str(sb.commands.run("ls -la /tmp/proof")), 220))
        sb.commands.run("rm -rf /tmp/proof")
        after = str(sb.commands.run("ls /tmp/proof 2>&1 || echo REMOVED"))
        print("after delete:", show(after, 220))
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
