# CubeSandbox on a free runner - measured 2026-12-07

Seven runs on ubuntu-latest. Evidence: results/0003-cube-prereq.json through results/0011-cube-final.json.

## Host is better than expected
Ubuntu 26.04.1, kernel 7.0.0-1020-azure, glibc 2.43, docker 29.4.2, systemd PID1, passwordless sudo, /dev/kvm PRESENT, 4 vmx flags, kvm modules loaded, 87 GB free, mkfs.xfs available. So the earlier guess that a hosted runner has no KVM was wrong.

## What works
- One-click install of v0.8.0 succeeds in ~60-75 s: 17 systemd units, quickcheck OK, health on :3000 and :3010 both 200, containers mysql/redis/minio/proxy/coredns/lcm/egress all running.
- Template build from python:3.11-slim reaches READY in ~10 s.
- cubemastercli tpl redo distributes it to the node; tpl info shows the replica READY with cpu=2m,mem=2048Mi.
- Node quota healthy: mcpu=8000, mem=16000Mi, maxMvm=30, createConcurrent=8, DRIFT none.

## What does not work
Sandbox.create always fails: CubeMaster error 130597 "no more resource", with every resource ample and zero sandboxes existing. CubeMaster logs, at each attempt:
  snapshot_table.go:33 record not found
  SELECT * FROM t_cube_snapshot WHERE snapshot_id = '<template id>'
So the create path looks up the template as a snapshot and finds nothing. Cubelet also starts with HostConf.Quota all zeros (Cpu 0, Mem "", MvmLimit 0, CreationConcurrentNum 0) before the ops-agent pushes a spec.

That reads as a v0.8.0 bug or an undocumented step, not a hardware limit. Setting quota, restarting cubelet, and redistributing the template all failed to change it.

## Verdict for us
Control plane: yes, cheaply, on a free runner. Usable sandboxes on a free runner: no, not yet. CubeSandbox is therefore not something to promise before the weekend; the old laptop (or any machine with KVM and 50 GB XFS) remains the better route, and retrying on v0.9 or filing upstream with these logs is the obvious next step.
