# =============================================================================
# 08_filler_antenna.tcl  --  Filler insertion + final antenna check
# Opens: crypto_rfid_top_eco  (the DRC-clean block from step 07)
# =============================================================================
set DESIGN  "crypto_rfid_top"
set RPT_DIR "/storage/EE5239G5/icc2_run/reports"

# ---------------------------------------------------------------------------
# 1. Re-apply dont_use=false on adiode (safety — PDF guide warns about resets)
# ---------------------------------------------------------------------------
set adiode_cells [get_lib_cells -quiet */adiode*]
if {[sizeof_collection $adiode_cells] > 0} {
    set_attribute $adiode_cells dont_use  false
    set_attribute $adiode_cells dont_touch false
    set_lib_cell_purpose -include all $adiode_cells
    puts "  -> adiode: [get_object_name $adiode_cells]"
} else {
    puts "WARNING: No adiode cells found — diode insertion will be skipped."
}

# ---------------------------------------------------------------------------
# 2. Antenna baseline BEFORE fillers
# ---------------------------------------------------------------------------
check_routes -antenna true > ${RPT_DIR}/antenna_before_fillers.rpt
puts "  -> Antenna check before fillers: done"

# ---------------------------------------------------------------------------
# 3. Insert fillers (largest first to fill gaps efficiently)
# ---------------------------------------------------------------------------
set filler_cells [get_lib_cells -quiet {*/feedth9 */feedth3 */feedth}]
if {[sizeof_collection $filler_cells] > 0} {
    puts "  -> Inserting fillers: [get_object_name $filler_cells]"
    create_stdcell_fillers -lib_cells $filler_cells
    connect_pg_net -automatic
    check_pg_connectivity > ${RPT_DIR}/pg_postFiller.rpt
    puts "  -> Fillers inserted and PG connected."
} else {
    puts "WARNING: No filler cells found (tried */feedth9 */feedth3 */feedth)."
    puts "         Run: get_lib_cells */* to find the correct names."
}

# ---------------------------------------------------------------------------
# 4. Incremental antenna fixing with diode insertion
#    (Tech file SCL_4LM.tf already has antenna rules — no source needed)
# ---------------------------------------------------------------------------
set_app_options -name route.detail.antenna                      -value true
set_app_options -name route.detail.insert_diodes_during_routing -value true
set_app_options -name route.detail.diode_libcell_names          -value {*/adiode*}

route_detail -incremental true
puts "  -> Incremental antenna-fixing route done."

# ---------------------------------------------------------------------------
# 5. Final checks
# ---------------------------------------------------------------------------
check_routes -antenna true  > ${RPT_DIR}/antenna_final.rpt
check_legality              > ${RPT_DIR}/legality_final.rpt
check_pg_connectivity       > ${RPT_DIR}/pg_final.rpt
report_timing  -max_paths 20 > ${RPT_DIR}/timing_final.rpt
report_qor                   > ${RPT_DIR}/qor_final.rpt

set ant_count 0
set fp [open ${RPT_DIR}/antenna_final.rpt r]
while {[gets $fp line] >= 0} {
    if {[regexp {TOTAL VIOLATIONS\s*=\s*(\d+)} $line -> n]} { set ant_count $n }
}
close $fp
puts "  -> Final antenna violations: $ant_count"

save_block -as ${DESIGN}_final
puts "  -> Saved as ${DESIGN}_final — flow complete."