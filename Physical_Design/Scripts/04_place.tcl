# =============================================================================
# 04_place.tcl  --  Placement for crypto_rfid_top (ICC2 U-2022.12-SP3)
# NOTE: Fillers are NOT inserted here; they are added after routing in
#       the post-route step so CTS has room to insert clock buffers.
#
# WHAT CHANGED (REV 2)
#   The compile_pg -strategies core_rails call after place_opt is removed.
#   It ran before core_rails was defined (PGR-506). Rails are defined and
#   compiled once, in run_04_place.tcl, after this file is sourced.
# =============================================================================
set DESIGN  "crypto_rfid_top"
set RPT_DIR "/storage/EE5239G5/icc2_run/reports"

# ---------------------------------------------------------------------------
# Parasitic association for both corners
# ---------------------------------------------------------------------------
foreach c {ss ff} {
    current_corner $c
    set_parasitic_parameters -early_spec typ -late_spec typ -corners $c
}

# ---------------------------------------------------------------------------
# Placement options
# Clock-aware placement keeps clock sinks clustered so CTS has shorter,
# more balanced trees to work with.
# ---------------------------------------------------------------------------
set_app_options -name place_opt.flow.clock_aware_placement -value true

# ---------------------------------------------------------------------------
# Run placement + optimization
# ---------------------------------------------------------------------------
place_opt -from initial_place -to final_opto

# ---------------------------------------------------------------------------
# REMOVED: compile_pg -strategies core_rails used to be called here.
# core_rails is not defined yet at this point (it is defined later in
# run_04_place.tcl), so this call only produced "Warning: core_rails is
# undefined. (PGR-506)" and a misleading "3221 floating" report.
# Rails + the PG connectivity check are done in run_04_place.tcl.
# ---------------------------------------------------------------------------
connect_pg_net -automatic

# ---------------------------------------------------------------------------
# Pre-CTS timing report
# ---------------------------------------------------------------------------
report_timing  -max_paths 10   > ${RPT_DIR}/timing_preCTS.rpt
report_qor                     > ${RPT_DIR}/qor_preCTS.rpt
report_utilization             > ${RPT_DIR}/util_preCTS.rpt

save_block -as ${DESIGN}_place
puts "  -> Placement done. Fillers will be inserted after routing."
