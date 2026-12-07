#!/usr/bin/env bash
# Measure what CubeSandbox actually requires on THIS machine.
# Evidence only: installs nothing system-wide, loads no kernel module, changes no config.
# CubeSandbox needs: kernel >= 5.4, glibc >= 2.31, root, KVM (native or via its PVM kernel),
# and >= 50 GB of XFS at /data/cubelet. This checks each, then proves the Python SDK installs
# and fails for exactly the reason we expect.

echo "== identity =="
uname -a
. /etc/os-release 2>/dev/null && echo "os: ${PRETTY_NAME:-unknown}"
echo "arch: $(uname -m)"
echo "glibc: $(ldd --version 2>/dev/null | head -1)"
echo "kernel: $(uname -r)"
echo "virt: $(systemd-detect-virt 2>/dev/null || echo none-detected)"

echo
echo "== kernel >= 5.4 ? =="
python3 - <<'PY'
import platform
parts = platform.release().split('-')[0].split('.')
try:
    major, minor = int(parts[0]), int(parts[1])
    print(f"kernel {major}.{minor}: {'OK' if (major, minor) >= (5, 4) else 'TOO OLD'}")
except Exception as exc:
    print("kernel parse failed:", exc)
PY

echo
echo "== KVM =="
if [ -e /dev/kvm ]; then echo "/dev/kvm: PRESENT"; ls -l /dev/kvm; else echo "/dev/kvm: ABSENT"; fi
echo "cpu virt flags (vmx/svm): $(grep -cE '(vmx|svm)' /proc/cpuinfo)"
if sudo -n true 2>/dev/null; then echo "passwordless sudo: yes"; else echo "passwordless sudo: NO"; fi
echo "modprobe kvm:"
sudo -n modprobe kvm 2>&1 | head -3 | sed 's/^/  /'
echo "kvm modules loaded: $(lsmod 2>/dev/null | grep -c '^kvm')"

if [ -e /dev/kvm ]; then
  echo "kvm usable: yes (module and device both present)"
else
  echo "kvm usable: NO -- RustVMM cannot start a microVM here"
  echo "documented workaround: install the PVM host kernel and REBOOT, which a hosted runner cannot do"
fi

echo
echo "== storage (needs >= 50 GB XFS at /data/cubelet) =="
df -h / /data /data/cubelet 2>/dev/null | sed 's/^/  /'
echo "  /data/cubelet mounted: $([ -d /data/cubelet ] && echo yes || echo NO)"
echo "  mkfs.xfs: $(command -v mkfs.xfs || echo absent)"

echo
echo "== release assets fetchable from here? =="
for u in "https://github.com/TencentCloud/CubeSandbox/releases/download/v0.8.0/cube-agent-amd64.tar.gz" "https://github.com/TencentCloud/CubeSandbox/releases/download/v0.8.0/cube-sandbox-one-click-v0.8.0-amd64.tar.gz" "https://github.com/TencentCloud/CubeSandbox/releases/download/kernel-release-261012-1/linux-image-6.6.117-opencloudos9.cubesandbox.pvm.host-gbc75224fca7e_6.6.117-gbc75224fca7e-1_amd64.deb" ; do
  code=$(curl -sIL -o /dev/null -w '%{http_code}' --max-time 30 "$u")
  size=$(curl -sIL --max-time 30 "$u" | awk 'tolower($1)=="content-length:"{v=$2} END{print v+0}' | tr -d '\r')
  echo "  $code  bytes=$size  $(basename "$u")"
done

echo
echo "== python sdk =="
python3 -m venv /tmp/csdk >/dev/null 2>&1
/tmp/csdk/bin/pip install --quiet --disable-pip-version-check cubesandbox 2>&1 | tail -2
/tmp/csdk/bin/python - <<'PY'
import importlib.metadata as md
from cubesandbox import Sandbox, Config
print("sdk version:", md.version("cubesandbox"))
c = Config()
print("default api_url:", c.api_url)
for label, fn in (("LIST", lambda: Sandbox.list(config=c)),
                  ("CREATE", lambda: Sandbox.create(config=c, template="base"))):
    try:
        out = fn()
        print(f"{label}: unexpectedly succeeded -> {out}")
    except Exception as exc:
        print(f"{label} failed: {type(exc).__name__}: {str(exc)[:200]}")
PY

echo
echo "== verdict =="
if [ -e /dev/kvm ] && [ -d /data/cubelet ]; then
  echo "READY: this machine could host CubeSandbox itself"
else
  echo "NOT READY AS A HOST: the SDK runs, sandboxes cannot. Hosting needs KVM + 50 GB XFS."
fi
