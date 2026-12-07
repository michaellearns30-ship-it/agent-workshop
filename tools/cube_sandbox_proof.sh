#!/usr/bin/env bash
# Run AFTER tools/cube_oneclick.sh.
# Phases: quota -> build template -> show replicas -> distribute to node -> create sandbox -> use it -> destroy it.

echo "########## 1. node + quota"
cubeopscli node list 2>&1 | head -6
NODE_ID=$(cubeopscli node list 2>/dev/null | awk 'NR>1 && NF {print $1; exit}')
echo "node id: ${NODE_ID:-NOT FOUND}"
cubeopscli node quota get "$NODE_ID" 2>&1 | head -6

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
print("build:", tb.template_id, tb.build_id)
terminal = ("success", "succeeded", "ready", "failed", "error", "cancelled")
for _ in range(90):
    time.sleep(5)
    st = Template.get_build_status(tb.template_id, tb.build_id, config=c)
    s = str(getattr(st, "status", "")).lower()
    print("  ", s, getattr(st, "progress", ""), str(getattr(st, "error_message", ""))[:150])
    if s in terminal:
        break
open("/tmp/tplid", "w").write(tb.template_id)
print("wrote /tmp/tplid:", tb.template_id, "status:", s)
PY

TPL=$(cat /tmp/tplid 2>/dev/null)
echo "template id: ${TPL:-NONE}"

echo "########## 3. replicas on nodes (cubemastercli tpl info)"
cubemastercli tpl info "$TPL" 2>&1 | head -40

echo "########## 4. distribute the template to this node (tpl redo)"
cubemastercli tpl redo --template-id "$TPL" --node "$NODE_ID" 2>&1 | tail -20
echo "redo exit: $?"

echo "########## 5. replicas after redo"
cubemastercli tpl info "$TPL" 2>&1 | head -40

echo "########## 6. create, use, destroy"
/tmp/csdk/bin/python - <<'PY'
import time
from cubesandbox import Sandbox, Template, Config
c = Config()
TPL = open("/tmp/tplid").read().strip()
verdict = {"template": TPL, "create": "not attempted", "command": "not attempted",
           "reset": "not attempted", "kill": "not attempted"}
sb = None
for attempt in (1, 2, 3):
    try:
        sb = Sandbox.create(template=TPL, config=c, timeout=300)
        verdict["create"] = f"ok (attempt {attempt})"
        print("CREATED:", getattr(sb, "sandbox_id", sb))
        break
    except Exception as exc:
        verdict["create"] = f"FAILED {type(exc).__name__}: {str(exc)[:200]}"
        print(f"attempt {attempt} failed:", verdict["create"])
        time.sleep(10)

if sb is not None:
    try:
        out = sb.commands.run("echo MARKER-FROM-INSIDE-A-CUBESANDBOX; uname -a; id; head -2 /etc/os-release")
        print("\ncommand output:")
        print(str(out)[:900])
        verdict["command"] = "ok" if "MARKER-FROM-INSIDE-A-CUBESANDBOX" in str(out) else "ran, marker missing"
    except Exception as exc:
        verdict["command"] = f"FAILED {type(exc).__name__}: {str(exc)[:200]}"
        print("command failed:", verdict["command"])
    try:
        sb.commands.run("mkdir -p /tmp/proof && echo one > /tmp/proof/f")
        print("\nbefore delete:", str(sb.commands.run("ls -la /tmp/proof"))[:220])
        sb.commands.run("rm -rf /tmp/proof")
        after = str(sb.commands.run("ls /tmp/proof 2>&1 || echo REMOVED"))
        print("after delete:", after[:220])
        verdict["reset"] = "ok" if ("REMOVED" in after or "No such" in after) else "unclear"
    except Exception as exc:
        verdict["reset"] = f"FAILED {type(exc).__name__}: {str(exc)[:200]}"
    try:
        print("\nkill:", str(sb.kill())[:200])
        verdict["kill"] = "ok"
    except Exception as exc:
        verdict["kill"] = f"FAILED {type(exc).__name__}: {str(exc)[:200]}"

print("\nsandboxes after kill:", Sandbox.list(config=c))
print("\n===== VERDICT =====")
for k, v in verdict.items():
    print(f"  {k:9} {v}")
ok = all(str(v).startswith("ok") for v in (verdict["create"], verdict["command"], verdict["reset"], verdict["kill"]))
print("RESULT:", "PASS - a real sandbox ran a real command and was destroyed" if ok else "INCOMPLETE - see above")
PY
