# =============================================================================
# 07_signoff.tcl  --  Signoff checks + SPEF for crypto_rfid_top
# Runs on the _final block (after fillers + antenna diodes), so the SPEF
# reflects the routing that actually goes to GDS. That is why SPEF belongs
# HERE and not in 06_route.tcl: steps 07_eco and 08_filler_antenna both
# change routing after 06.
# =============================================================================
set DESIGN  "crypto_rfid_top"
set RPT_DIR "/storage/EE5239G5/icc2_run/reports"
set OUT_DIR "/storage/EE5239G5/icc2_run/results"
file mkdir $RPT_DIR
file mkdir $OUT_DIR

# ── 1. Timing, per scenario (setup on SS, hold on FF) ────────────────────────
report_timing -scenarios func_ss -delay_type max -max_paths 50 \
    -slack_lesser_than 0.5 > ${RPT_DIR}/signoff_setup_ss.rpt
report_timing -scenarios func_ff -delay_type min -max_paths 50 \
    -slack_lesser_than 0.2 > ${RPT_DIR}/signoff_hold_ff.rpt

report_power           > ${RPT_DIR}/signoff_power.rpt
check_routes           > ${RPT_DIR}/signoff_drc.rpt
check_pg_connectivity  > ${RPT_DIR}/signoff_pg_conn.rpt

# ── 2. SPEF ──────────────────────────────────────────────────────────────────
# I could NOT confirm whether write_parasitics in U-2022.12-SP3 takes a
# -corner/-corners option, so this block reads the real usage from the tool
# and only uses such an option if the tool lists it. The full usage is saved
# to write_parasitics_usage.txt so you can see exactly what your build accepts.
redirect -file ${RPT_DIR}/write_parasitics_usage.txt {help -verbose write_parasitics}
set fh [open ${RPT_DIR}/write_parasitics_usage.txt r] ; set usage [read $fh] ; close $fh

set corner_opt ""
if {[regexp {(-corners)\b} $usage -> o]} {
    set corner_opt $o
} elseif {[regexp {(-corner)\b} $usage -> o]} {
    set corner_opt $o
}

if {$corner_opt ne ""} {
    puts "  -> write_parasitics supports $corner_opt : writing one SPEF per corner"
    foreach c {ss ff} {
        write_parasitics -format spef $corner_opt $c \
            -output ${OUT_DIR}/${DESIGN}_${c}
    }
} else {
    puts "  -> No corner option listed: writing all corners in one call."
    puts "     ICC2 names the output(s) per extraction corner itself; see list below."
    write_parasitics -format spef -output ${OUT_DIR}/${DESIGN}
}

puts "  -> Parasitic files now in ${OUT_DIR}:"
foreach f [lsort [glob -nocomplain ${OUT_DIR}/${DESIGN}*spef* ${OUT_DIR}/${DESIGN}_ss* ${OUT_DIR}/${DESIGN}_ff*]] {
    puts "       [file tail $f]   ([file size $f] bytes)"
}

save_block -as ${DESIGN}_signoff
puts "  -> Signoff done. Need: setup slack >= 0 (SS), hold slack >= 0 (FF), DRC = 0."
