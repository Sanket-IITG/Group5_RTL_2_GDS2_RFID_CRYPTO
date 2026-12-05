#!/bin/bash
# =============================================================================
# run_sta.sh  --  STEP 3: PrimeTime setup (SS) + hold (FF) signoff
#
# Refuses to start unless Step 2 wrote PASS into calibre_run/LVS_STATUS.
# Copies the two .tcl files into /storage/EE5239G5/primetime_run, runs them,
# and prints a violation summary.  No ECO is attempted -- fixes go to ICC2.
#
# Run:   bash primetime_run/run_sta.sh
#        FORCE=1 bash primetime_run/run_sta.sh   # skip the LVS gate (debug only)
# =============================================================================
HERE="$(cd "$(dirname "$0")" && pwd)"
source "${HERE}/../signoff_config.sh"

if [ "${FORCE:-0}" != 1 ]; then
    [ "$(cat "${CAL_DIR}/LVS_STATUS" 2>/dev/null)" = PASS ] \
      || die "LVS is not PASS (${CAL_DIR}/LVS_STATUS). Fix LVS first -- STA on a mismatched netlist is invalid."
fi
command -v pt_shell >/dev/null || die "pt_shell not on PATH"
for f in "$NETLIST" "$SDC_SS" "$SDC_FF" "$SPEF" "$LIB_SS_DB" "$LIB_FF_DB"; do need "$f"; done

mkdir -p "$PT_DIR/logs" && cd "$PT_DIR" || die "cannot enter $PT_DIR"
cp "$HERE/sta_setup_ss.tcl" "$HERE/sta_hold_ff.tcl" .

echo "  -> Setup (SS) ..."; pt_shell -f sta_setup_ss.tcl > logs/sta_setup_ss.log 2>&1
echo "  -> Hold  (FF) ..."; pt_shell -f sta_hold_ff.tcl  > logs/sta_hold_ff.log  2>&1

summ() {   # summ <label> <critical-path report> <log>
    local n w
    [ -f "$2" ] || { echo "  $1: report missing -- read $3"; return; }
    n=$(grep -c 'slack (VIOLATED' "$2")
    w=$(grep -E '^[[:space:]]*slack' "$2" | head -1)
    printf "  %-6s violating paths (of top 50): %-4s | worst: %s\n" "$1" "$n" "${w:-n/a}"
    if [ "$n" -gt 0 ]; then
        echo "         critical endpoints:"
        grep -E '^[[:space:]]*Endpoint:' "$2" | head -5 | sed 's/^/           /'
    fi
    grep -E '^(Error|Warning): ' "$3" | sort | uniq -c | sort -rn | head -5 | sed 's/^/         log: /'
}
echo; echo "==================== STA SUMMARY ===================="
summ SETUP reports_setup_ss/setup_critical_paths.rpt logs/sta_setup_ss.log
summ HOLD  reports_hold_ff/hold_critical_paths.rpt   logs/sta_hold_ff.log
echo "  Also read: reports_*/check_timing.rpt (unconstrained paths),"
echo "             reports_*/annotated_parasitics.rpt (SPEF really applied?)"
echo "  SDFs for simulation: $PT_DIR/outputs/crypto_rfid_top_{ss,ff}_signoff.sdf"
