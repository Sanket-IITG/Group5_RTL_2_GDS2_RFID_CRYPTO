# =============================================================================
# 09_hold_eco.tcl  --  Apply the PrimeTime hold ECO (17 cells) in ICC2
# Opens : crypto_rfid_top_eco      (DRC-clean, BEFORE fillers -- free space exists)
# Saves : crypto_rfid_top_eco_hold (then 08_filler_antenna -> 07_signoff -> 08_gds)
#
# The change list comes from PrimeTime (primetime_run/eco_hold_ff.tcl):
#   17 x insert_buffer, cells dl01d1 / buffd1 / buffd3, named U_PTECO_HOLD_BUF*
# Nothing is saved if the cells are not all created.
# =============================================================================
set DESIGN   "crypto_rfid_top"
set RPT_DIR  "/storage/EE5239G5/icc2_run/reports"
set ECO_FILE "/storage/EE5239G5/primetime_run/outputs/hold_eco_changes_icc2.tcl"
file mkdir $RPT_DIR

if {![file exists $ECO_FILE]} {
    puts "ERROR: ECO change file not found: $ECO_FILE" ; exit 1
}

# ── 1. How many cells should be created (count insert_buffer lines) ──────────
set fh [open $ECO_FILE r] ; set eco_txt [read $fh] ; close $fh
set n_expected [regexp -all -line {^\s*insert_buffer\s} $eco_txt]
puts "  -> ECO file has $n_expected insert_buffer commands"

if {[sizeof_collection [get_cells -quiet U_PTECO_HOLD_BUF*]] > 0} {
    puts "ERROR: U_PTECO_HOLD_BUF* cells already exist in this block -- ECO applied before?"
    puts "       Open a fresh ${DESIGN}_eco block. Nothing saved." ; exit 1
}

# ── 2. Apply the change list ─────────────────────────────────────────────────
source -echo $ECO_FILE

set eco_cells [get_cells -quiet U_PTECO_HOLD_BUF*]
set n_made [sizeof_collection $eco_cells]
puts "  -> Created $n_made of $n_expected hold-ECO cells"
if {$n_made != $n_expected} {
    puts "ERROR: not every insert_buffer worked -- read the log above. Nothing saved." ; exit 1
}
redirect -file ${RPT_DIR}/hold_eco_cells.rpt {
    foreach_in_collection c $eco_cells {
        puts "[get_object_name $c]  [get_attribute $c ref_name]"
    }
}

# ── 3. Place the new cells (legal spots near their nets) ─────────────────────
# I am not 100% sure which of -cells / -eco_changed_cells your build lists,
# so the usage is read from the tool and saved, like 07_signoff does.
redirect -file ${RPT_DIR}/place_eco_cells_usage.txt {help -verbose place_eco_cells}
set fh [open ${RPT_DIR}/place_eco_cells_usage.txt r] ; set usage [read $fh] ; close $fh
if {[regexp {\-cells\M} $usage]} {
    puts "  -> place_eco_cells -cells (17 ECO cells only)"
    place_eco_cells -cells $eco_cells
} elseif {[regexp {\-eco_changed_cells\M} $usage]} {
    puts "  -> place_eco_cells -eco_changed_cells"
    place_eco_cells -eco_changed_cells
} else {
    puts "ERROR: place_eco_cells lists neither -cells nor -eco_changed_cells."
    puts "       See ${RPT_DIR}/place_eco_cells_usage.txt. Nothing saved." ; exit 1
}
connect_pg_net -automatic

# ── 4. Route the new / changed nets ─────────────────────────────────────────
route_eco

# ── 5. Checks (to files) ─────────────────────────────────────────────────────
check_legality         > ${RPT_DIR}/legality_hold_eco.rpt
check_routes           > ${RPT_DIR}/routes_hold_eco.rpt
check_pg_connectivity  > ${RPT_DIR}/pg_conn_hold_eco.rpt

if {[catch {sizeof_collection [filter_collection $eco_cells "physical_status==unplaced"]} n_unplaced]} {
    puts "  -> (could not read physical_status; see legality_hold_eco.rpt instead)"
} else {
    puts "  -> ECO cells still unplaced: $n_unplaced   (must be 0)"
}

save_block -as ${DESIGN}_eco_hold
puts "  -> Saved ${DESIGN}_eco_hold. Next: run_08_filler_antenna.tcl (open_block ${DESIGN}_eco_hold)."
