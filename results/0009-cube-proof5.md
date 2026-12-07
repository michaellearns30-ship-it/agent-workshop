# 0009-cube-proof5

- kind: `run`
- ok: **True**
- ran: 2026-12-07T00:21:19Z → 2026-12-07T00:23:02Z (102.4s)
- note: Fifth attempt: node id read from the CLI table (it is the first column, equal to the node IP), quota set before create, template build retried once with error logging.

## Output

```json
{
  "command": "bash tools/cube_oneclick.sh > /tmp/install.log 2>&1; echo \"install exit=$?\"; bash tools/cube_sandbox_proof.sh",
  "exit_code": 0,
  "stdout": "install exit=0\n########## 1.5 node quota\nNODE_ID       NODE_IP       INSTANCE_TYPE    ZONE    CPU_TYPE    HEALTHY    SCHEDULING_DISABLED    HOST_STATUS\n10.1.0.237    10.1.0.237    cubebox                              true       false                  RUNNING\nnode id: 10.1.0.237\n--- before ---\nNODE_ID    10.1.0.237\nACTUAL     mcpu=8000    mem=19980Mi    maxMvm=39    createConcurrent=0    pausedRatio=0\nDRIFT      no_spec\nnote: no quota spec; node runs on cubelet defaults\n--- set ---\nnode 10.1.0.237 quota updated and applied\n--- after ---\nNODE_ID    10.1.0.237\nACTUAL     mcpu=8000    mem=19980Mi    maxMvm=39    createConcurrent=0    pausedRatio=0\nDRIFT      detected\nnote: mcpu: want=4000 actual=8000; mem: want=12288Mi actual=19980Mi; mvm: want=20 actual=39; createConcurrent: spec=4 actual=0\n\n########## 2. template\ntemplates before: []\nbuild started: TemplateBuild(build_id='a558a0f3-b8ba-4286-9dc1-d11575bfc7c3', status='PENDING', template_id='tpl-585c9d06325843e39e6896cd', phase='PULLING', progress=0, error_message='', message='', created_at='', finished_at='', logs=\nattempt 1: status=ready id=tpl-585c9d06325843e39e6896cd err=\ntemplate cpu/mem: 0 0\nusable template: proof\n\n########## 3. sandbox\ncreate failed: FAILED ApiError: CubeMaster returned error code 130597: no more resource\nsandboxes after kill: []\n\n===== VERDICT =====\n  template  ready (id tpl-585c9d06325843e39e6896cd)\n  create    FAILED ApiError: CubeMaster returned error code 130597: no more resource\n  command   not attempted\n  reset     not attempted\n  kill      not attempted\nRESULT: INCOMPLETE - see above\n",
  "stderr": ""
}
```
