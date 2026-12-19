#!/usr/bin/env bash
# Validates the private database path from a machine that is on the tailnet.
# Usage:  DB_HOST=<endpoint> DB_NAME=<db> ./scripts/validate.sh
# The password is read from the PGPASSWORD environment variable and is never
# written to disk. See docs/validation.md for how to fetch it from AWS.
set -u

DB_HOST="${DB_HOST:?set DB_HOST to the db_endpoint terraform output}"
DB_NAME="${DB_NAME:-demo_db}"
DB_USER="${DB_USER:-postgres}"
DB_PORT="${DB_PORT:-5432}"
pass=0; fail=0
ok()   { echo "PASS  $1"; pass=$((pass+1)); }
bad()  { echo "FAIL  $1"; fail=$((fail+1)); }

echo "== 1. Tailscale status =="
if tailscale status >/dev/null 2>&1; then ok "this machine is connected to a tailnet"; else bad "tailscale is not connected (the 'off' case)"; fi

echo "== 2. DNS: the database name resolves to a PRIVATE address =="
ip=$(getent hosts "$DB_HOST" | awk '{print $1; exit}')
echo "   $DB_HOST -> ${ip:-<none>}"
case "$ip" in
  10.*|172.1[6-9].*|172.2[0-9].*|172.3[0-1].*|192.168.*) ok "resolves to a private address" ;;
  *) bad "did not resolve to a private address" ;;
esac

echo "== 3. Route: which interface carries the traffic =="
if [ -n "$ip" ]; then
  route=$(ip route get "$ip" 2>/dev/null | head -1)
  echo "   $route"
  case "$route" in *tailscale0*) ok "traffic goes through the Tailscale interface" ;; *) bad "traffic does not use the Tailscale interface" ;; esac
fi

echo "== 4. TCP reachability on port $DB_PORT =="
if timeout 6 bash -c "exec 3<>/dev/tcp/$DB_HOST/$DB_PORT" 2>/dev/null; then ok "port $DB_PORT is reachable"; else bad "port $DB_PORT is NOT reachable"; fi

echo "== 5. Real query over TLS =="
if command -v psql >/dev/null 2>&1 && [ -n "${PGPASSWORD:-}" ]; then
  if psql "host=$DB_HOST port=$DB_PORT dbname=$DB_NAME user=$DB_USER sslmode=require connect_timeout=6" -tAc "select 'query ok', now();" 2>/dev/null; then
    ok "PostgreSQL answered the query"
  else bad "PostgreSQL did not answer"; fi
else
  echo "   skipped: install psql and export PGPASSWORD to run the query"
fi

echo
echo "Result: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
