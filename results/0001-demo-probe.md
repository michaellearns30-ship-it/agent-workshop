# 0001-demo-probe

- kind: `probe`
- ok: **True**
- ran: 2026-12-06T22:10:32Z → 2026-12-06T22:10:32Z (0.12s)
- note: first run: prove the worker exists and report what machine it got

## Output

```json
{
  "hostname": "runnervm5g69j",
  "os": "Linux-7.0.0-1020-azure-x86_64-with-glibc2.43",
  "python": "3.14.4",
  "cpus": 4,
  "cpu_model": "Intel(R) Xeon(R) Platinum 8370C CPU @ 2.80GHz",
  "memory_mb": 15982,
  "disk_free_gb": 93.2,
  "egress_ip": "4.249.18.226",
  "runner": {
    "RUNNER_OS": "Linux",
    "RUNNER_ARCH": "X64",
    "RUNNER_NAME": "GitHub Actions 1000000596",
    "GITHUB_RUN_ID": "47708433753",
    "GITHUB_SHA": "01adbaef89e45d6b6021d16853dd2704de0d7ac0",
    "GITHUB_WORKFLOW": "worker"
  }
}
```
