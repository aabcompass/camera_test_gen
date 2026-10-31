#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODE="${1:-}"
if ! command -v vivado >/dev/null 2>&1; then
    SETTINGS="${VIVADO_SETTINGS:-/home/alx/vivado_installed/Vivado/2023.1/settings64.sh}"
    if [[ ! -f "$SETTINGS" ]]; then echo "Vivado settings not found: $SETTINGS" >&2; exit 2; fi
    # shellcheck disable=SC1090
    source "$SETTINGS"
fi
case "$MODE" in
    sim)
        TB="${2:?Usage: run_vivado.sh sim <tb_top>}"
        [[ "$TB" =~ ^tb_[a-zA-Z0-9_]+$ ]] || { echo "Invalid test name" >&2; exit 2; }
        mkdir -p "$ROOT/build/logs"
        LOG="$ROOT/build/logs/${TB}.log"
        set +e
        (cd "$ROOT" && vivado -mode batch -nojournal -nolog -source scripts/run_sim.tcl -tclargs "$TB") >"$LOG" 2>&1
        RC=$?
        set -e
        grep -E 'PASS:|Fatal:|ERROR:' "$LOG" | tail -20 || true
        if [[ "$RC" -ne 0 ]] || grep -Eq 'Fatal:|\$fatal|^ERROR:' "$LOG" || ! grep -q 'PASS:' "$LOG"; then
            echo "FAIL: $TB (log: $LOG)" >&2; exit 1
        fi
        echo "PASS: batch XSIM $TB"
        ;;
    synth)
        mkdir -p "$ROOT/build/logs"
        LOG="$ROOT/build/logs/synth.log"
        (cd "$ROOT" && vivado -mode batch -nojournal -nolog -source scripts/run_synth.tcl) >"$LOG" 2>&1 || {
            tail -60 "$LOG" >&2; exit 1;
        }
        tail -15 "$LOG"
        ;;
    *) echo "Usage: $0 {sim <tb_top>|synth}" >&2; exit 2;;
esac
