# =============================================================================
# 06_route.tcl  --  Routing for crypto_rfid_top (ICC2 U-2022.12-SP3)
#
# WHAT CHANGED (REV 2)
#   compile_pg -strategies core_rails after route_opt is removed. It drew a
#   duplicate copy of every M1 rail. Do NOT re-compile any PG strategy
#   after placement; connect_pg_net -automatic is all new cells need.
# =============================================================================
set DESIGN  "crypto_rfid_top"
set RPT_DIR "/storage/EE5239G5/icc2_run/reports"
file mkdir $RPT_DIR

# Helper: last integer found after any of the given summary labels
proc last_count {file pattern} {
    set n -1
    if {![file exists $file]} { return $n }
    set fp [open $file r]
    while {[gets $fp line] >= 0} {
        if {[regexp $pattern $line -> v]} { set n $v }
    }
    close $fp
    return $n
}
set DRC_RE {(?:TOTAL VIOLATIONS|Total number of DRCs)\s*=\s*(\d+)}

# ── 1. Logical PG connection for every cell present now (KEEP THIS) ──────────
connect_pg_net -automatic
check_pg_connectivity > ${RPT_DIR}/pg_conn_preRoute.rpt
puts "  -> Pre-route PG check written to pg_conn_preRoute.rpt"
set fp [open ${RPT_DIR}/pg_conn_preRoute.rpt r]
while {[gets $fp line] >= 0} {
    if {[regexp {floating std cells} $line]} { puts "     $line" }
}
close $fp

# ── 2. Parasitic association for both corners ────────────────────────────────
foreach c {ss ff} {
    current_corner $c
    set_parasitic_parameters -early_spec typ -late_spec typ -corners $c
}

# ── 3. Route + post-route optimisation ───────────────────────────────────────
route_opt

# ── 4. Logical PG connection for cells added by CTS / route_opt ─────────────
# REMOVED: compile_pg -strategies core_rails.
# Rails run the full row width, so new cells touch them automatically --
# they never need re-compiling. Re-running the strategy here drew a SECOND
# copy of every rail on top of the first (VDD wires 67 -> 115, floating
# wires 2 -> 4: PATH_40_4944 / PATH_40_5034 are copies of PATH_40_0 / _90).
connect_pg_net -automatic

# ── 5. Reports ───────────────────────────────────────────────────────────────
check_routes                 > ${RPT_DIR}/drc_postRoute.rpt
report_timing -max_paths 20  > ${RPT_DIR}/timing_postRoute.rpt
report_qor                   > ${RPT_DIR}/qor_postRoute.rpt
check_pg_connectivity        > ${RPT_DIR}/pg_conn_postRoute.rpt

puts "  -> Post-route PG check written to pg_conn_postRoute.rpt"
set fp [open ${RPT_DIR}/pg_conn_postRoute.rpt r]
while {[gets $fp line] >= 0} {
    if {[regexp {floating} $line]} { puts "     $line" }
}
close $fp

# ── 6. Save BEFORE anything that could error ─────────────────────────────────
save_block -as ${DESIGN}_route

set drc_count [last_count ${RPT_DIR}/drc_postRoute.rpt $DRC_RE]
if {$drc_count < 0} {
    puts "  -> Could not parse DRC total -- open drc_postRoute.rpt manually."
} elseif {$drc_count > 0} {
    puts "  -> WARNING: $drc_count DRCs remain. Check drc_postRoute.rpt."
} else {
    puts "  -> DRC CLEAN."
}
puts "  -> Routing done."
