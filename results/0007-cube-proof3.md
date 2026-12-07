# 0007-cube-proof3

- kind: `run`
- ok: **True**
- ran: 2026-12-07T00:15:54Z → 2026-12-07T00:17:25Z (91.1s)
- note: Third attempt. Template now built with cpu_count=2 and memory_mb=2048 (previously zero, which the scheduler read as unplaceable). If create still fails, dump node/quota diagnostics.

## Output

```json
{
  "command": "bash tools/cube_oneclick.sh > /tmp/install.log 2>&1; echo \"install exit=$?\"; bash tools/cube_sandbox_proof.sh",
  "exit_code": 0,
  "stdout": "install exit=0\napi_url: http://127.0.0.1:3000\n\n[1] templates before: []\n[1] build started: TemplateBuild(build_id='08cf9455-9540-4519-9ebd-7c373d312b7f', status='PENDING', template_id='tpl-e3d045258ff54a92aba08081', phase='PULLING', progress=0, error_message='', message='', created_at='', finished_at='', logs=[])\n    status: building 85 \n    status: ready 100 \n[1] final: ready | template_id: tpl-e3d045258ff54a92aba08081 | cpu: 0 | mem_mb: 0\n[1] usable template: proof\n\n[2] create failed: FAILED ApiError: CubeMaster returned error code 130597: no more resource\n[2] node/quota diagnostics:\n  $ cubeopscli --help\n    NAME:\n       cubeopscli - CubeOps command line tool\n    \n    USAGE:\n       cubeopscli [global options] command [command options] [arguments...]\n    \n    VERSION:\n       v0.8.0\n    \n    COMMANDS:\n       version      print the cubeopscli version\n       node, nodes  list / groups / isolate / unisolate / delete / quota CubeOps nodes\n       cluster      cluster-level configuration\n       help, h      Shows a list of commands or help for one command\n    \n    GLOBAL OPTIONS:\n       -a value, --address value  CubeOps server IP list, comma separated (default: \"127.0.0.1\")\n       -p value, --port value     CubeOps internal route port (default: \"3010\")\n       --timeout value            HTTP request timeout (default: 35s)\n       --help, -h                 show help\n       --version\n  $ cubemastercli --help\n    NAME:\n       cubemastercli - cubemastercli --help\n    \n    USAGE:\n       cubemastercli [global options] command [command options] [arguments...]\n    \n    VERSION:\n       v0.8.0\n    \n    DESCRIPTION:\n       cubemastercli cli tools\n    \n    COMMANDS:\n       version            print the client version\n       cubebox, cubebox   manage cubebox\n       multirun           run one or more containers\n       list, ls           list sandboxes\n       info               info sandboxes\n       sandbox            sandbox operations\n       snapshot           manage runtime snapshots\n       storage            inspect snapshot storage state\n       operation          inspect snapshot operations\n       template, tpl      manage cubebox templates\n       volume, vol        manage volumes (CubeMaster /cube\n   http://127.0.0.1:3010/nodes -> HTTP Error 404: Not Found\n   http://127.0.0.1:3010/api/v1/nodes -> HTTP Error 401: Unauthorized\n   http://127.0.0.1:8089/nodes -> HTTP Error 404: Not Found\n[5] sandboxes after kill: []\n\n===== VERDICT =====\n  template  ready (id tpl-e3d045258ff54a92aba08081)\n  create    FAILED ApiError: CubeMaster returned error code 130597: no more resource\n  command   not attempted\n  reset     not attempted\n  kill      not attempted\nRESULT: INCOMPLETE - see above\n",
  "stderr": ""
}
```
