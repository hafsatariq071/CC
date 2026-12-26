#!/usr/bin/env bash
set -u

BACKENDS=(
  "web-1:10.0.10.166"
  "web-2:10.0.10.20"
  "web-3:10.0.10.237"
)

INTERVAL="${INTERVAL:-30}"
LOG_FILE="${LOG_FILE:-/var/log/nginx/backend_health.log}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/id_ed25519}"
AUTO_RECOVER="${AUTO_RECOVER:-true}"
MAX_ITERATIONS="${MAX_ITERATIONS:-0}" # 0 = infinite loop

mkdir -p "$(dirname "$LOG_FILE")" 2>/dev/null || true

log_msg() {
  local level="$1"
  local msg="$2"
  local line
  line="$(date -u '+%Y-%m-%dT%H:%M:%SZ') [$level] $msg"
  echo "$line" | tee -a "$LOG_FILE"
}

check_once() {
  for entry in "${BACKENDS[@]}"; do
    local name="${entry%%:*}"
    local ip="${entry##*:}"
    local code
    code=$(curl -sS -m 5 -o /dev/null -w "%{http_code}" "http://${ip}/" 2>/dev/null || echo "000")

    if [[ "$code" == "200" || "$code" == "301" || "$code" == "302" ]]; then
      log_msg "OK" "$name ($ip) HTTP $code"
    else
      log_msg "ALERT" "$name ($ip) health check failed (HTTP $code)"
      if [[ "$AUTO_RECOVER" == "true" && -f "$SSH_KEY" ]]; then
        if ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=no \
             -i "$SSH_KEY" "ec2-user@${ip}" \
             "sudo systemctl restart httpd && systemctl is-active httpd" >/dev/null 2>&1; then
          log_msg "RECOVERY" "Restarted httpd on $name ($ip) via authorized SSH"
        else
          log_msg "ERROR" "Auto-recovery SSH failed for $name ($ip)"
        fi
      fi
    fi
  done
}

iter=0
while true; do
  check_once
  iter=$((iter + 1))
  if [[ "$MAX_ITERATIONS" -gt 0 && "$iter" -ge "$MAX_ITERATIONS" ]]; then
    break
  fi
  sleep "$INTERVAL"
done
