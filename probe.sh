#!/usr/bin/env bash
set -u
LABEL="${1:-job}"
AUD="${2:-configerator-api.getfreed.ai}"
RESP=$(curl -sS -H "Authorization: bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" "$ACTIONS_ID_TOKEN_REQUEST_URL&audience=$AUD")
IDT=$(printf '%s' "$RESP" | python3 -c 'import json,sys;print(json.load(sys.stdin)["value"])')
echo "[$LABEL] aud=$AUD"
python3 - "$IDT" <<'PY'
import base64,json,sys
t=sys.argv[1]; h,p,s=t.split('.')
d=lambda x: json.loads(base64.urlsafe_b64decode(x+'='*(-len(x)%4)))
pl=d(p)
keys=['iss','aud','sub','repository','repository_owner','repository_visibility','ref','ref_type','ref_protected','event_name','environment','actor','workflow_ref','job_workflow_ref','head_ref','base_ref']
print('CLAIMS', json.dumps({k:pl.get(k) for k in keys}))
PY
IDT2=$(echo "$RESP" | python3 -c 'import json,sys;print(json.load(sys.stdin)["value"])')
code=$(curl -sS -m 15 -o /tmp/r.bin -w '%{http_code}' -H "x-oidc-token: $IDT2" "https://configerator-api.getfreed.ai/")
echo "[$LABEL] GET / -> $code $(head -c 200 /tmp/r.bin)"
