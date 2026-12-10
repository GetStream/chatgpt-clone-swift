#!/bin/sh
# Signs a Stream user token for the hosted router, as the Agents SDKs' backends do (HS256, with
# kind, user_id, iat and exp), and prints it, for Config.streamToken.
#
#   STREAM_API_SECRET=<the app's secret> scripts/sign-token.sh [user_id] [days]
#
# The secret stays in your shell: only the signed token goes in the app.
set -eu
: "${STREAM_API_SECRET:?set STREAM_API_SECRET to the secret of the Stream app}"
user="${1:-juno-owner}"
days="${2:-90}"
now=$(date +%s)
exp=$((now + days * 86400))
b64url() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }
header=$(printf '{"alg":"HS256","typ":"JWT"}' | b64url)
payload=$(printf '{"exp":%s,"iat":%s,"kind":"authenticated","user_id":"%s"}' "$exp" "$now" "$user" | b64url)
signature=$(printf '%s.%s' "$header" "$payload" | openssl dgst -sha256 -hmac "$STREAM_API_SECRET" -binary | b64url)
printf '%s.%s.%s\n' "$header" "$payload" "$signature"
