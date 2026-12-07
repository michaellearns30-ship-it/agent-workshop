# 0008-cube-proof4

- kind: `run`
- ok: **True**
- ran: 2026-12-07T00:18:39Z → 2026-12-07T00:20:06Z (86.88s)
- note: Fourth attempt: the node registers with zero quota, so set it with cubeopscli node quota set (4000 mcpu / 12 GiB / 20 mvm), then build the template and create a real sandbox.

## Output

```json
{
  "command": "bash tools/cube_oneclick.sh > /tmp/install.log 2>&1; echo \"install exit=$?\"; bash tools/cube_sandbox_proof.sh",
  "exit_code": 1,
  "stdout": "install exit=0\n########## 1.5 node quota\nNODE_ID      NODE_IP      INSTANCE_TYPE    ZONE    CPU_TYPE    HEALTHY    SCHEDULING_DISABLED    HOST_STATUS\n10.1.0.53    10.1.0.53    cubebox                              true       false                  RUNNING\nnode id: NOT FOUND\n\n########## 2. template\ntemplates before: []\nbuild started: TemplateBuild(build_id='3d0de14b-567f-422e-a3d9-8888f757a5ad', status='PENDING', template_id='tpl-d2987852aaf34ced9d84f3dc', phase='PULLING', progress=0, error_message='', message='', created_at='', finished_at='', logs=[])\ntemplate: error tpl-d2987852aaf34ced9d84f3dc\n",
  "stderr": ""
}
```
