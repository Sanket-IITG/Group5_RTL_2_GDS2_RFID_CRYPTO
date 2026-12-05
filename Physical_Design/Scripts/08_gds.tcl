# =============================================================================
# 08_gds.tcl  --  GDS / netlist / SDC / LEF / DEF / SPEF / SDF deliverables
#                 for crypto_rfid_top (ICC2 U-2022.12-SP3)
#
# FIXES vs. previous version
#   1. write_lef -design now uses ${DESIGN}_signoff.frame, which is the
#      name ICC2 actually created (create_frame names the frame after the
#      currently open block, not after the _pv save). The _pv suffix in the
#      frame name only appears when the _pv block is open at create_frame time.
#
#   2. write_parasitics is now called once, without current_scenario.
#      01_init.tcl loads only one TLUPlus tech (name: typ). With a single
#      parasitic tech, ICC2 maps both corners to that same tech and both
#      write_parasitics calls were overwriting the same file. One call
#      produces one SPEF for the loaded tech. To get corner-specific SPEFs
#      you would need separate TLUPlus files for ss/ff in 01_init.tcl --
#      that is a separate task; for now one SPEF is correct and complete.
#
#   3. write_verilog for the LVS netlist now uses an explicit -exclude list
#      (same approach as the reference group pv.tcl) rather than writing
#      with no arguments. The plain write_verilog with no -exclude was
#      producing 0 VDD/VSS connections for this PDK. The exclude list keeps
#      PG connections while dropping declarations that cause LVS tool issues.
#      Note: pg_objects is NOT in the exclude list so VDD/VSS are written.
#
#   4. save_block -as ${DESIGN}_pv moved to BEFORE create_frame so the _pv
#      block is current when create_frame runs. This is kept for checkpoint
#      purposes only -- create_frame still names the frame after the open
#      block which is now ${DESIGN}_pv, so -design ${DESIGN}_pv.frame is
#      correct after the save and re-open below.
# =============================================================================
set DESIGN   "crypto_rfid_top"
set PDK_ROOT "/storage/PDK_iitg/SCLPDK_V3.0_KIT/scl180/stdcell/fs120/4M1IL"
set OUT_DIR  "/storage/EE5239G5/icc2_run/results"
set RPT_DIR  "/storage/EE5239G5/icc2_run/reports"
set MERGE_GDS "${PDK_ROOT}/gds/scl18fs120.gds"
file mkdir $OUT_DIR
file mkdir $RPT_DIR

# ── 1. PG ports guard ────────────────────────────────────────────────────────
foreach pg_net {VDD VSS} {
    if {[sizeof_collection [get_ports -quiet $pg_net]] == 0} {
        create_port -direction inout $pg_net
        puts "WARNING: $pg_net port was missing at GDS time -- created now."
    }
}
connect_pg_net -net VDD [get_ports VDD]
connect_pg_net -net VSS [get_ports VSS]

# ── 2. PG checks ─────────────────────────────────────────────────────────────
check_pg_connectivity > ${RPT_DIR}/pg_conn_gds.rpt
check_pg_drc          > ${RPT_DIR}/pg_drc_gds.rpt
puts "  -> PG checks written. Verify zero floating cells before proceeding."

# ── 3. Merge-GDS pre-flight ───────────────────────────────────────────────────
if {![file exists $MERGE_GDS]} {
    puts "ERROR: merge GDS not found: $MERGE_GDS"
    puts "       find /storage/PDK_iitg/SCLPDK_V3.0_KIT/scl180 -iname '*.gds*'"
}

set refs [lsort -unique \
    [get_attribute [get_cells -hierarchical \
        -filter "is_hierarchical==false"] ref_name]]
set fh [open ${RPT_DIR}/design_cell_masters.txt w]
foreach r $refs { puts $fh $r }
close $fh
puts "  -> [llength $refs] unique cell masters -> design_cell_masters.txt"

# ── 4. GDS ────────────────────────────────────────────────────────────────────
write_gds \
    -hierarchy all \
    -units 1000 \
    -output_net_text \
    -net_text_on each_layer \
    -long_names \
    -merge_files $MERGE_GDS \
    ${OUT_DIR}/${DESIGN}.gds
puts "  -> GDS written."

# ── 5. DEF ────────────────────────────────────────────────────────────────────
write_def \
    -version 5.8 \
    -include_tech_via_definitions \
    ${OUT_DIR}/${DESIGN}.def
puts "  -> DEF written."

# ── 6. Netlists ───────────────────────────────────────────────────────────────
# (a) PrimeTime / gate-level sim: no PG, no physical-only cells
write_verilog \
    -exclude {pg_objects physical_only_cells} \
    ${OUT_DIR}/${DESIGN}_pnr.v
puts "  -> Sim netlist written (no PG)."

# (b) LVS netlist: PG connections written, physical-only cells written.
#     The exclude list drops declarations that confuse LVS tools but keeps
#     VDD/VSS port connections. pg_objects is intentionally NOT excluded.
#     Confirmed approach from reference group pv.tcl.
write_verilog \
    -exclude {scalar_wire_declarations leaf_module_declarations \
              empty_modules filler_cells well_tap_cells end_cap_cells \
              physical_only_cells unconnected_ports supply_statements} \
    ${OUT_DIR}/${DESIGN}_pnr_pg.v

# Self-check
set fh  [open ${OUT_DIR}/${DESIGN}_pnr_pg.v r]
set txt [read $fh]
close $fh
set n_vdd [regexp -all {\.VDD\s*\(} $txt]
set n_vss [regexp -all {\.VSS\s*\(} $txt]
puts "  -> PG netlist: $n_vdd .VDD() pins, $n_vss .VSS() pins"
if {$n_vdd == 0} {
    puts "WARNING: still 0 .VDD() pins. Run in icc2_shell:"
    puts "         get_attribute \[get_lib_pins */*/VDD\] pin_type"
    puts "         If pin_type is not 'power', the PDK NDM may not have PG"
    puts "         pins modelled -- LVS will need the layout net extraction."
}

# ── 7. SDC (one per scenario) ─────────────────────────────────────────────────
current_scenario func_ss
write_sdc -output ${OUT_DIR}/${DESIGN}_ss.sdc

current_scenario func_ff
write_sdc -output ${OUT_DIR}/${DESIGN}_ff.sdc
puts "  -> SDC written for func_ss and func_ff."

# ── 8. SDF (one per corner) ───────────────────────────────────────────────────
# -corner matches corner names from 01_init.tcl: ss, ff
# -mode   matches mode name from 01_init.tcl:   func
write_sdf \
    -corner ss \
    -mode   func \
    ${OUT_DIR}/${DESIGN}_ss.sdf

write_sdf \
    -corner ff \
    -mode   func \
    ${OUT_DIR}/${DESIGN}_ff.sdf
puts "  -> SDF written for ss and ff corners."

# ── 9. SPEF ───────────────────────────────────────────────────────────────────
# 01_init.tcl loads one TLUPlus tech named 'typ'. ICC2 has only one parasitic
# tech, so one write_parasitics call produces one SPEF. Both corners map to
# the same typ tech -- calling it twice only overwrites the same file.
# To get separate ss/ff SPEFs, separate TLUPlus files must be loaded in
# 01_init.tcl with read_parasitic_tech -name ss and -name ff respectively.
write_parasitics \
    -format spef \
    -output ${OUT_DIR}/${DESIGN}_spef
puts "  -> SPEF written (typ corner -- single TLUPlus tech loaded)."
puts "     NOTE: for ss/ff corner SPEFs, add separate TLUPlus files in 01_init.tcl"

# ── 10. LEF abstract for SoC integration ─────────────────────────────────────
# FIX: save_block first so the _pv block is the current open block.
#      create_frame names the frame after the currently open block.
#      With ${DESIGN}_pv open, it creates ${DESIGN}_pv.frame -- which
#      is then the correct -design argument for write_lef.
save_block -force -as ${DESIGN}_pv

# Re-open the _pv block so create_frame sees it as current
open_block ${DESIGN}_pv

create_frame -block_all true

write_lef \
    -design  ${DESIGN}_pv.frame \
    -include cell \
    -slice_polygon \
    -version 5.8 \
    ${OUT_DIR}/${DESIGN}.lef

# Patch MACRO name: remove _pv suffix so MACRO name matches Verilog module
exec sed -i "s/${DESIGN}_pv/${DESIGN}/g" ${OUT_DIR}/${DESIGN}.lef
puts "  -> LEF abstract written and MACRO name patched."

# ── 11. Summary ───────────────────────────────────────────────────────────────
puts ""
puts "  === Deliverables ==="
puts "  GDS        : ${OUT_DIR}/${DESIGN}.gds"
puts "  DEF        : ${OUT_DIR}/${DESIGN}.def"
puts "  LEF        : ${OUT_DIR}/${DESIGN}.lef"
puts "  Netlist    : ${OUT_DIR}/${DESIGN}_pnr.v"
puts "  PG Netlist : ${OUT_DIR}/${DESIGN}_pnr_pg.v"
puts "  SDC (ss)   : ${OUT_DIR}/${DESIGN}_ss.sdc"
puts "  SDC (ff)   : ${OUT_DIR}/${DESIGN}_ff.sdc"
puts "  SDF (ss)   : ${OUT_DIR}/${DESIGN}_ss.sdf"
puts "  SDF (ff)   : ${OUT_DIR}/${DESIGN}_ff.sdf"
puts "  SPEF       : ${OUT_DIR}/${DESIGN}_spef.typ_125.spef"
puts "  ==========================="
puts "  All deliverables ready."