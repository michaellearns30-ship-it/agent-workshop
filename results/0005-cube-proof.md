# 0005-cube-proof

- kind: `run`
- ok: **True**
- ran: 2026-12-07T00:10:10Z → 2026-12-07T00:11:30Z (79.73s)
- note: Install, then build a template from python:3.11-slim, create a sandbox, run a command inside it, write and delete a file, destroy the sandbox. This is the proof Michael asked for.

## Output

```json
{
  "command": "bash tools/cube_oneclick.sh > /tmp/install.log 2>&1; echo \"install exit=$?\"; tail -n 25 /tmp/install.log; bash tools/cube_sandbox_proof.sh",
  "exit_code": 0,
  "stdout": "install exit=0\ncube-sandbox-mysql Up 20 seconds (healthy)\ncube-egress Up 20 seconds\ncube-sandbox-redis Up 30 seconds (healthy)\ncube-sandbox-minio Up 30 seconds (healthy)\ncube-proxy-coredns Up 30 seconds\n\n########## 6. health endpoints\n00:11:24\n  200  http://127.0.0.1:3000/health\n  200  http://127.0.0.1:3000/sandboxes\n  404  http://127.0.0.1:8089/health\n  200  http://127.0.0.1:3010/health\n\n########## 7. SDK: list templates, create a sandbox, run a command inside it\n00:11:24\nsdk: 0.8.0\napi_url: http://127.0.0.1:3000\ntemplates: []\nusing template: None\nCREATE failed: ValueError template is required. Set CUBE_TEMPLATE_ID or pass template=\nfinal list: []\n\n########## 8. verdict\n00:11:28\nVERDICT: CubeSandbox control plane answered on :3000\napi_url: http://127.0.0.1:3000\n\n[1] templates: []\n[1] template build failed: FAILED ApiError: CubeMaster returned error code 130400: writable_layer_size is required\n\n[2] create failed: FAILED ValueError: template is required. Set CUBE_TEMPLATE_ID or pass template=\n[5] sandboxes after kill: []\n\n===== VERDICT =====\n  template  FAILED ApiError: CubeMaster returned error code 130400: writable_layer_size is required\n  create    FAILED ValueError: template is required. Set CUBE_TEMPLATE_ID or pass template=\n  command   not attempted\n  reset     not attempted\n  kill      not attempted\nRESULT: INCOMPLETE - see above\n",
  "stderr": ""
}
```
