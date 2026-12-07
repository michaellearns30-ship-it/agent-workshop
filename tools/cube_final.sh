#!/usr/bin/env bash
# Run AFTER tools/cube_oneclick.sh.
# Theory: every resource is ample except createConcurrent=0, which the node agent never applied.
# So: set the full quota spec, restart cubelet so it picks it up, then create.
# If create still fails, dump the journals that would explain why.

echo "########## 1. node"
cubeopscli node list 2>&1 | head -5
NODE_ID=$(cubeopscli node list 2>/dev/null | awk 'NR>1 && NF {print $1; exit}')
echo "node id: ${NODE_ID:-NOT FOUND}"

echo "########## 2. build template"
python3 -m venv /tmp/csdk >/dev/null 2>&1
/tmp/csdk/bin/pip install --quiet --disable-pip-version-check cubesandbox 2>&1 | tail -2
export CUBE_API_URL=http://127.0.0.1:3000
/tmp/csdk/bin/python - <<'PY'
import time
from cubesandbox import Template, Config
c = Config()
tb = Template.build(image="python:3.11-slim", name="proof", writable_layer_size="2G",
                    cpu_count=2, memory_mb=2048, config=c)
terminal = ("success", "succeeded", "ready", "failed", "error", "cancelled")
for _ in range(90):
    time.sleep(5)
    st = Template.get_build_status(tb.template_id, tb.build_id, config=c)
    s = str(getattr(st, "status", "")).lower()
    if s in terminal:
        break
open("/tmp/tplid", "w").write(tb.template_id)
print("template:", tb.template_id, s)
PY
TPL=$(cat /tmp/tplid 2>/dev/null)
cubemastercli tpl redo --template-id "$TPL" --node "$NODE_ID" 2>&1 | tail -3

echo "########## 3. quota, with createConcurrent explicitly non-zero"
cubeopscli node quota set "$NODE_ID" --mcpu 8000 --mem 16000Mi --mvm 30 --create-concurrent 8 --operator proof 2>&1 | head -5
sleep 20
echo "--- after 20s ---"
cubeopscli node quota get "$NODE_ID" 2>&1 | head -8
echo "--- restarting cubelet so the agent adopts the spec ---"
systemctl restart cube-sandbox-cubelet 2>&1 | head -3
sleep 25
echo "--- after restart ---"
cubeopscli node quota get "$NODE_ID" 2>&1 | head -8
cubeopscli node list 2>&1 | head -4

echo "########## 4. create, use, destroy"
/tmp/csdk/bin/python - <<'PY'
import time, subprocess
from cubesandbox import Sandbox, Config
c = Config()
TPL = open("/tmp/tplid").read().strip()
verdict = {"create": "not attempted", "command": "not attempted",
           "reset": "not attempted", "kill": "not attempted"}
sb = None
for attempt in (1, 2, 3):
    try:
        sb = Sandbox.create(template=TPL, config=c, timeout=300)
        verdict["create"] = f"ok (attempt {attempt})"
        print("CREATED:", getattr(sb, "sandbox_id", sb))
        break
    except Exception as exc:
        verdict["create"] = f"FAILED {type(exc).__name__}: {str(exc)[:180]}"
        print(f"attempt {attempt}:", verdict["create"])
        time.sleep(10)

if sb is not None:
    try:
        out = sb.commands.run("echo MARKER-FROM-INSIDE-A-CUBESANDBOX; uname -a; id; head -2 /etc/os-release")
        print("\ncommand output:")
        print(str(out)[:900])
        verdict["command"] = "ok" if "MARKER-FROM-INSIDE-A-CUBESANDBOX" in str(out) else "ran, marker missing"
    except Exception as exc:
        verdict["command"] = f"FAILED {type(exc).__name__}: {str(exc)[:180]}"
    try:
        sb.commands.run("mkdir -p /tmp/proof && echo one > /tmp/proof/f")
        print("\nbefore delete:", str(sb.commands.run("ls -la /tmp/proof"))[:200])
        sb.commands.run("rm -rf /tmp/proof")
        after = str(sb.commands.run("ls /tmp/proof 2>&1 || echo REMOVED"))
        print("after delete:", after[:200])
        verdict["reset"] = "ok" if ("REMOVED" in after or "No such" in after) else "unclear"
    except Exception as exc:
        verdict["reset"] = f"FAILED {type(exc).__name__}: {str(exc)[:180]}"
    try:
        print("kill:", str(sb.kill())[:150])
        verdict["kill"] = "ok"
    except Exception as exc:
        verdict["kill"] = f"FAILED {type(exc).__name__}: {str(exc)[:150]}"
else:
    print("\n--- why: CubeMaster journal ---")
    for unit in ("cube-sandbox-cubemaster", "cube-sandbox-cubelet"):
        try:
            p = subprocess.run(["journalctl", "-u", unit, "--no-pager", "-n", "25"],
                               capture_output=True, text=True, timeout=60)
            print(f"  [{unit}]")
            print("\n".join((p.stdout or "").strip().splitlines()[-12:]))
        except Exception as exc:
            print("  journal failed:", exc)

print("\n===== VERDICT =====")
for k, v in verdict.items():
    print(f"  {k:9} {v}")
ok = all(str(v).startswith("ok") for v in (verdict["create"], verdict["command"], verdict["reset"], verdict["kill"]))
print("RESULT:", "PASS - a real sandbox ran a real command and was destroyed" if ok else "INCOMPLETE - see above")
PY
