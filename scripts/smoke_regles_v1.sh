#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
FIXTURES_ROOT="$REPO_ROOT/fixtures/smoke/regles_v1"
RUNTIME_ROOT="${MUNIREGLES_SMOKE_RUNTIME:-$REPO_ROOT/.build/smoke-runtime}"

log() {
  echo "[smoke-regles-v1] $*"
}

need_cmd() {
  local cmd="$1"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Missing required command: $cmd" >&2
    exit 1
  fi
}

assert_result_status() {
  local file="$1"
  local expected="$2"
  python3 - "$file" "$expected" <<'PY'
import json, sys
path, expected = sys.argv[1], sys.argv[2]
with open(path, 'r', encoding='utf-8') as f:
    payload = json.load(f)
status = payload.get('status')
if status != expected:
    raise SystemExit(f"Unexpected status in {path}: {status} (expected {expected})")
print(f"status={status} ok ({path})")
PY
}

render_request() {
  local template="$1"
  local target="$2"
  sed "s#{{RUNTIME}}#$RUNTIME_ROOT#g" "$template" > "$target"
}

main() {
  need_cmd swift
  need_cmd python3
  need_cmd sed

  log "Preparing runtime at $RUNTIME_ROOT"
  rm -rf "$RUNTIME_ROOT"
  mkdir -p "$RUNTIME_ROOT/inputs" "$RUNTIME_ROOT/outputs" "$RUNTIME_ROOT/requests"

  cp "$FIXTURES_ROOT/inputs/classification_plan.json" "$RUNTIME_ROOT/inputs/"
  cp "$FIXTURES_ROOT/inputs/naming_and_routing_rules.json" "$RUNTIME_ROOT/inputs/"
  cp "$FIXTURES_ROOT/inputs/renaming_guide.json" "$RUNTIME_ROOT/inputs/"

  render_request "$FIXTURES_ROOT/requests/request_validate.json" "$RUNTIME_ROOT/requests/request_validate.json"
  render_request "$FIXTURES_ROOT/requests/request_bundle.json" "$RUNTIME_ROOT/requests/request_bundle.json"
  render_request "$FIXTURES_ROOT/requests/request_inspect.json" "$RUNTIME_ROOT/requests/request_inspect.json"

  log "Building CLI"
  (cd "$REPO_ROOT" && swift build -c debug --product muni-regles-cli >/dev/null)

  log "Running validate"
  "$REPO_ROOT/.build/debug/muni-regles-cli" run \
    --request "$RUNTIME_ROOT/requests/request_validate.json" \
    --result "$RUNTIME_ROOT/outputs/result_validate.json" >/dev/null

  assert_result_status "$RUNTIME_ROOT/outputs/result_validate.json" "succeeded"
  test -f "$RUNTIME_ROOT/outputs/validation_report.json"

  log "Running bundle"
  "$REPO_ROOT/.build/debug/muni-regles-cli" run \
    --request "$RUNTIME_ROOT/requests/request_bundle.json" \
    --result "$RUNTIME_ROOT/outputs/result_bundle.json" >/dev/null

  assert_result_status "$RUNTIME_ROOT/outputs/result_bundle.json" "succeeded"
  test -f "$RUNTIME_ROOT/outputs/muniregles_bundle.json"

  log "Running inspect"
  "$REPO_ROOT/.build/debug/muni-regles-cli" run \
    --request "$RUNTIME_ROOT/requests/request_inspect.json" \
    --result "$RUNTIME_ROOT/outputs/result_inspect.json" >/dev/null

  assert_result_status "$RUNTIME_ROOT/outputs/result_inspect.json" "succeeded"
  test -f "$RUNTIME_ROOT/outputs/inspect_report.json"

  log "Smoke V1 passed"
}

main "$@"
