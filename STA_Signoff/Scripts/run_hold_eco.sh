#!/bin/bash
# =============================================================================
# run_hold_eco.sh  --  STEP 3c: PrimeTime hold ECO (FF corner)
# Run:   cd /storage/EE5239G5/signoff_kit && bash primetime_run/run_hold_eco.sh
# Output: /storage/EE5239G5/primetime_run/outputs/hold_eco_changes_icc2.tcl
# =============================================================================
HERE="$(cd "$(dirname "$0")" && pwd)"
source "${HERE}/../signoff_config.sh"
command -v pt_shell >/dev/null || die "pt_shell not on PATH"
mkdir -p "$PT_DIR/logs" "$PT_DIR/outputs" && cd "$PT_DIR" || die "cannot enter $PT_DIR"
cp "$HERE/eco_hold_ff.tcl" .
rm -f outputs/hold_eco_changes_icc2.tcl

echo "  -> Hold ECO (FF) ..."
pt_shell -f eco_hold_ff.tcl > logs/eco_hold_ff.log 2>&1

R=reports_eco_hold_ff
cnt() { if [ -f "$1" ]; then grep -c 'VIOLATED' "$1"; else echo "n/a"; fi; }
echo
echo "==================== HOLD ECO SUMMARY ===================="
echo "  hold violators before : $(cnt $R/hold_violators_before.rpt)"
echo "  hold violators after  : $(cnt $R/hold_violators_after.rpt)"
echo "  FF setup violators after: $(cnt $R/setup_violators_after_ff.rpt)"
if [ -s outputs/hold_eco_changes_icc2.tcl ]; then
    echo "  changes file: $PT_DIR/outputs/hold_eco_changes_icc2.tcl ($(wc -l < outputs/hold_eco_changes_icc2.tcl) lines)"
else
    echo "  NO changes file written -- read logs/eco_hold_ff.log"
fi
grep -E '^(Error|Warning): ' logs/eco_hold_ff.log | sort | uniq -c | sort -rn | head -8 | sed 's/^/  log: /'
