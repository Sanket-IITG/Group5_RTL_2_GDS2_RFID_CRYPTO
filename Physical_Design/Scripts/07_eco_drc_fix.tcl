# =============================================================================
# 07_eco_drc_fix.tcl  --  Incremental DRC cleanup for crypto_rfid_top
#
# WHAT CHANGED
#   - BUG FIX: DESIGN and RPT_DIR were never defined in this file. If each
#     run_XX script starts a fresh icc2_shell, the old script died with
#     "can't read RPT_DIR" before save_block -> no _eco block was saved.
#   - A second full route_opt replaced with route_detail -incremental true
#     (the same command your 08 script already runs successfully). A second
#     route_opt re-optimises timing and can create new DRCs as it fixes old.
# =============================================================================
set DESIGN  "crypto_rfid_top"
set RPT_DIR "/storage/EE5239G5/icc2_run/reports"
file mkdir $RPT_DIR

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

route_detail -incremental true
connect_pg_net -automatic

check_routes > ${RPT_DIR}/drc_eco.rpt
set drc_count [last_count ${RPT_DIR}/drc_eco.rpt $DRC_RE]
puts "  -> DRC after ECO fix: $drc_count  (-1 = could not parse, read drc_eco.rpt)"

save_block -as ${DESIGN}_eco
