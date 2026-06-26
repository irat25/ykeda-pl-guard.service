#!/usr/bin/env bash

set -euo pipefail

BASE_URL=${BASE_URL:-https://raw.githubusercontent.com/irat25/ykeda-pl-guard.service/main}
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || pwd)
TMP_DIR=

cleanup() {
  [[ -n "${TMP_DIR:-}" && -d "$TMP_DIR" ]] && rm -rf "$TMP_DIR"
}
trap cleanup EXIT

need_file() {
  local name=$1
  if [[ -f "$SCRIPT_DIR/$name" ]]; then
    printf '%s\n' "$SCRIPT_DIR/$name"
    return 0
  fi

  TMP_DIR=${TMP_DIR:-$(mktemp -d)}
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$BASE_URL/$name" -o "$TMP_DIR/$name"
  elif command -v wget >/dev/null 2>&1; then
    wget -qO "$TMP_DIR/$name" "$BASE_URL/$name"
  else
    echo "curl or wget is required" >&2
    exit 1
  fi
  printf '%s\n' "$TMP_DIR/$name"
}

SCRIPT_FILE=$(need_file ykeda_pl_guard)
SERVICE_FILE=$(need_file ykeda-pl-guard.service)

install -m 0755 "$SCRIPT_FILE" /hive/opt/ykeda/ykeda_pl_guard
install -m 0644 "$SERVICE_FILE" /etc/systemd/system/ykeda-pl-guard.service
ln -sf /hive/opt/ykeda/ykeda_pl_guard /usr/local/bin/ykeda-pl-guard

systemctl daemon-reload

ykeda-pl-guard set \
  enabled=1 \
  pl_min="${PL_MIN:-120}" \
  pl_max="${PL_MAX:-170}" \
  fan_max="${FAN_MAX:-65}" \
  hysteresis="${FAN_HYSTERESIS:-1}" \
  step_down="${PL_STEP_DOWN:-5}" \
  step_up="${PL_STEP_UP:-2}" \
  up_hold="${UP_HOLD_CYCLES:-3}" \
  settle="${SETTLE_CYCLES:-3}" \
  panic_fan="${PANIC_FAN:-75}" \
  min_valid_fan="${MIN_VALID_FAN:-20}" \
  interval="${INTERVAL:-10}"

systemctl enable --now ykeda-pl-guard.service
systemctl --no-pager --full status ykeda-pl-guard.service