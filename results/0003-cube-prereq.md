# 0003-cube-prereq

- kind: `run`
- ok: **True**
- ran: 2026-12-07T00:01:01Z → 2026-12-07T00:01:08Z (6.54s)
- note: Michael asked whether CubeSandbox could work for us. Measure its real prerequisites on a free runner: KVM, kernel, glibc, XFS storage, release assets, and whether the Python SDK installs.

## Output

```json
{
  "command": "bash tools/cube_check.sh",
  "exit_code": 0,
  "stdout": "== identity ==\nLinux runnervm5g69j 7.0.0-1020-azure #21-Ubuntu SMP PREEMPT Tue Oct 27 22:34:38 UTC 2026 x86_64 GNU/Linux\nos: Ubuntu 26.04.1 LTS\narch: x86_64\nglibc: ldd (Ubuntu GLIBC 2.43-2ubuntu2.7) 2.43\nkernel: 7.0.0-1020-azure\nvirt: microsoft\n\n== kernel >= 5.4 ? ==\nkernel 7.0: OK\n\n== KVM ==\n/dev/kvm: PRESENT\ncrw-rw---- 1 root kvm 10, 232 Dec  7 00:00 /dev/kvm\ncpu virt flags (vmx/svm): 4\npasswordless sudo: yes\nmodprobe kvm:\nkvm modules loaded: 2\nkvm usable: yes (module and device both present)\n\n== storage (needs >= 50 GB XFS at /data/cubelet) ==\n  Filesystem      Size  Used Avail Use% Mounted on\n  /dev/root       145G   58G   87G  40% /\n  /data/cubelet mounted: NO\n  mkfs.xfs: /usr/sbin/mkfs.xfs\n\n== release assets fetchable from here? ==\n  200  bytes=4642939  cube-agent-amd64.tar.gz\n  200  bytes=305860175  cube-sandbox-one-click-v0.8.0-amd64.tar.gz\n  200  bytes=66083154  linux-image-6.6.117-opencloudos9.cubesandbox.pvm.host-gbc75224fca7e_6.6.117-gbc75224fca7e-1_amd64.deb\n\n== python sdk ==\nsdk version: 0.8.0\ndefault api_url: http://127.0.0.1:3000\nLIST failed: ConnectionError: HTTPConnectionPool(host='127.0.0.1', port=3000): Max retries exceeded with url: /sandboxes (Caused by NewConnectionError(\"HTTPConnection(host='127.0.0.1', port=3000): Failed to establish a new connect\nCREATE failed: ConnectionError: HTTPConnectionPool(host='127.0.0.1', port=3000): Max retries exceeded with url: /sandboxes (Caused by NewConnectionError(\"HTTPConnection(host='127.0.0.1', port=3000): Failed to establish a new connect\n\n== verdict ==\nNOT READY AS A HOST: the SDK runs, sandboxes cannot. Hosting needs KVM + 50 GB XFS.\n",
  "stderr": ""
}
```
