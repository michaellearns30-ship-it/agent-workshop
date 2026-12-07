#!/usr/bin/env bash
# Attempt a REAL CubeSandbox install on this machine, then prove a sandbox actually works.
# Every phase says what it did. Nothing is assumed: if a phase fails, the log says where and why.
# Expected shape: 50 GB XFS at /data/cubelet, systemd, docker, KVM, and ~300 MB of download.

phase() { echo; echo "########## $*"; date -u +%H:%M:%S; }

phase "0. XFS at /data/cubelet (needs >= 50 GB, reflink support)"
sudo mkdir -p /data/cubelet
if mountpoint -q /data/cubelet; then echo "already mounted"; else
  sudo fallocate -l 60G /cubelet.img 2>/dev/null || sudo truncate -s 60G /cubelet.img
  sudo mkfs.xfs -f /cubelet.img 2>&1 | tail -3
  sudo mount -o loop /cubelet.img /data/cubelet && echo "mounted" || echo "MOUNT FAILED"
fi
df -h /data/cubelet
echo "reflink probe:"
sudo touch /data/cubelet/a && sudo cp --reflink=always /data/cubelet/a /data/cubelet/b && echo "  reflink OK" || echo "  reflink NOT AVAILABLE"

phase "1. download one-click bundle (292 MB)"
rm -rf /tmp/cubeoc && mkdir -p /tmp/cubeoc && cd /tmp/cubeoc || exit 1
curl -sL --max-time 420 -o oc.tgz "https://github.com/TencentCloud/CubeSandbox/releases/download/v0.8.0/cube-sandbox-one-click-v0.8.0-amd64.tar.gz"
ls -l oc.tgz
tar xzf oc.tgz && cd cube-sandbox-one-click-v0.8.0-amd64 || { echo "EXTRACT FAILED"; exit 1; }

phase "2. minimal .env: skip web UI and observability to fit the time budget"
cat > .env <<'EOF'
ONE_CLICK_RUN_QUICKCHECK=1
CUBE_QUICKCHECK_READY_TIMEOUT=240
WEB_UI_ENABLE=0
ONE_CLICK_ENABLE_OBSERVABILITY=0
CUBE_PVM_ENABLE=0
EOF
cat .env

phase "3. what the host provides"
echo "docker: $(docker version --format '{{.Server.Version}}' 2>&1 | head -1)"
echo "systemd: $(systemctl --version 2>/dev/null | head -1)"
echo "pid1: $(ps -p 1 -o comm= 2>/dev/null)"

phase "4. install.sh --mode=install  (the long phase)"
export ONE_CLICK_ASSUME_YES=1
sudo --preserve-env=ONE_CLICK_ASSUME_YES timeout 900 ./install.sh --mode=install 2>&1 | tail -n 220
rc=${PIPESTATUS[0]}
echo "install exit code: ${rc}"

phase "5. what came up"
systemctl list-units --type=service --all 2>/dev/null | grep -i cube | head -25
echo "--- listening ports ---"
(ss -lnt 2>/dev/null || netstat -lnt 2>/dev/null) | head -25
echo "--- containers ---"
docker ps --format '{{.Names}} {{.Status}}' 2>/dev/null | head -15

phase "6. health endpoints"
for u in http://127.0.0.1:3000/health http://127.0.0.1:3000/sandboxes http://127.0.0.1:8089/health http://127.0.0.1:3010/health; do
  echo "  $(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$u")  $u"
done

phase "7. SDK: list templates, create a sandbox, run a command inside it"
python3 -m venv /tmp/csdk >/dev/null 2>&1
/tmp/csdk/bin/pip install --quiet --disable-pip-version-check cubesandbox 2>&1 | tail -2
CUBE_API_URL=http://127.0.0.1:3000 /tmp/csdk/bin/python - <<'PY'
import importlib.metadata as md
from cubesandbox import Sandbox, Config
print("sdk:", md.version("cubesandbox"))
c = Config()
print("api_url:", c.api_url)

tmpl = None
try:
    from cubesandbox import Template
    ts = Template.list()
    print("templates:", ts)
    for t in (ts if isinstance(ts, list) else []):
        name = t.get("name") or t.get("alias") or t.get("template_id") or t.get("id")
        if name:
            tmpl = name
            break
    print("using template:", tmpl)
except Exception as exc:
    print("template listing failed:", type(exc).__name__, str(exc)[:200])

sb = None
try:
    sb = Sandbox.create(template=tmpl, config=c, timeout=300)
    print("CREATED sandbox:", getattr(sb, "sandbox_id", sb))
    print("commands api:", [m for m in dir(sb.commands) if not m.startswith('_')])

    try:
        out = sb.commands.run("echo MARKER-FROM-INSIDE-THE-SANDBOX; uname -a; id; df -h / | tail -1")
        print("--- inside the sandbox ---")
        print(out)
    except Exception as exc:
        print("run failed:", type(exc).__name__, str(exc)[:300])

    try:
        sb.commands.run("mkdir -p /tmp/proof && echo one > /tmp/proof/f")
        print("before delete:", str(sb.commands.run("ls /tmp/proof"))[:200])
        sb.commands.run("rm -rf /tmp/proof")
        print("after delete:", str(sb.commands.run("ls /tmp/proof 2>&1 || true"))[:200])
    except Exception as exc:
        print("reset test failed:", type(exc).__name__, str(exc)[:200])
except Exception as exc:
    print("CREATE failed:", type(exc).__name__, str(exc)[:400])
finally:
    if sb is not None:
        try:
            print("killing:", sb.kill())
        except Exception as exc:
            print("kill failed:", type(exc).__name__, str(exc)[:200])

print("final list:", Sandbox.list(config=c))
PY

phase "8. verdict"
if curl -s -o /dev/null --max-time 5 http://127.0.0.1:3000/sandboxes; then
  echo "VERDICT: CubeSandbox control plane answered on :3000"
else
  echo "VERDICT: nothing listening on :3000 -- install did not complete"
fi
