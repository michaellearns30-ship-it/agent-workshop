# 0006-cube-proof2

- kind: `run`
- ok: **True**
- ran: 2026-12-07T00:12:57Z → 2026-12-07T00:14:30Z (93.1s)
- note: Second attempt at the proof, now passing writable_layer_size=2G to Template.build. Build template, create sandbox, run a command inside it, delete a file inside, destroy it.

## Output

```json
{
  "command": "bash tools/cube_oneclick.sh > /tmp/install.log 2>&1; echo \"install exit=$?\"; tail -n 15 /tmp/install.log; bash tools/cube_sandbox_proof.sh",
  "exit_code": 0,
  "stdout": "install exit=0\n  404  http://127.0.0.1:8089/health\n  200  http://127.0.0.1:3010/health\n\n########## 7. SDK: list templates, create a sandbox, run a command inside it\n00:14:13\nsdk: 0.8.0\napi_url: http://127.0.0.1:3000\ntemplates: []\nusing template: None\nCREATE failed: ValueError template is required. Set CUBE_TEMPLATE_ID or pass template=\nfinal list: []\n\n########## 8. verdict\n00:14:18\nVERDICT: CubeSandbox control plane answered on :3000\napi_url: http://127.0.0.1:3000\n\n[1] templates before: []\n[1] build started: TemplateBuild(build_id='88f3aba5-74a1-4bca-a1e3-8e984b653cc8', status='PENDING', template_id='tpl-9d03010c7574493aad0065e6', phase='PULLING', progress=0, error_message='', message='', created_at='', finished_at='', logs=[])\n    status: building 85 \n    status: ready 100 \n[1] final: ready | template_id: tpl-9d03010c7574493aad0065e6\n[1] info: TemplateInfo(template_id='tpl-9d03010c7574493aad0065e6', name='proof', instance_type='cubebox', version='v2', status='READY', last_error='', created_at='2026-12-07T00:14:24Z', image_info='', job_id='88f3aba5-74a1-4bca-a1e3-8e984b653cc8', public=False, cpu_count=0, memory_mb=0, replicas=[{'agent_version': 'v0.8.0', 'artifact_id': 'rfs-3e0242f768e53b854278402a-c175a6b6', 'compat_checked_unix': 17966\n[1] usable template name: proof\n\n[2] create failed: FAILED ApiError: CubeMaster returned error code 130597: no more resource\n[5] sandboxes after kill: []\n\n===== VERDICT =====\n  template  ready (id tpl-9d03010c7574493aad0065e6)\n  create    FAILED ApiError: CubeMaster returned error code 130597: no more resource\n  command   not attempted\n  reset     not attempted\n  kill      not attempted\nRESULT: INCOMPLETE - see above\n",
  "stderr": ""
}
```
