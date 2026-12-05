# =============================================================================
# 03_power.tcl  --  Power planning for crypto_rfid_top (ICC2 U-2022.12-SP3)
#
# WHAT THIS FILE DOES
#   Builds the core ring and mesh ONLY.
#   M1 standard-cell rails are intentionally NOT compiled here.
#
# WHY RAILS ARE NOT HERE
#   compile_pg -strategies core_rails run with 0 placed cells (which is the
#   state of the block at stage 03) causes ICC2 to:
#     1. Create M1 wire segments based on estimated row extents.
#     2. Attempt stacked vias at M1-rail / mesh crossings.
#     3. Delete any via whose DRC cannot be resolved (16 were silently
#        deleted in earlier runs: "Found 16 dangling/floating vias").
#     4. Save the strategy as "already compiled" in the block.
#   When run_04_place.tcl later opens this block and place_opt populates
#   12,000+ cells, calling compile_pg -strategies core_rails again has no
#   effect because ICC2 sees the strategy state as current -- it adds wire
#   segments for new rows but inserts zero new vias (confirmed: via count
#   unchanged at 1170 across all re-run attempts).
#   The fix is to compile core_rails exactly once, in run_04_place.tcl,
#   after place_opt has finished and real cells occupy real rows.
#
# REV history (preserved for reference)
#   REV 2: core_ring gets {offset: {4.0 4.0}}. This is the real fix for the
#          floating VDD cells (see comment at section 4). The "0 placed
#          cells" theory above turned out NOT to be the cause: the same 16
#          vias are deleted even with 3221 cells placed (04_place log).
#   REV 1: ring + mesh only, no rails (this file).
#   Earlier revs had rails here -- see commit history.
# =============================================================================
set DESIGN  "crypto_rfid_top"
set RPT_DIR "/storage/EE5239G5/icc2_run/reports"
file mkdir $RPT_DIR

set MESH_PITCH 60
set ROW_H      5.6
set H_PITCH    [expr {10 * $ROW_H}]
set H_OFFSET   2.2

# ── 1. PG nets ───────────────────────────────────────────────────────────────
if {[sizeof_collection [get_nets -quiet VDD]] == 0} { create_net -power  VDD }
if {[sizeof_collection [get_nets -quiet VSS]] == 0} { create_net -ground VSS }

# ── 2. PG ports + logical connections ────────────────────────────────────────
foreach pg_net {VDD VSS} {
    if {[sizeof_collection [get_ports -quiet $pg_net]] == 0} {
        create_port -direction inout $pg_net
        puts "  -> $pg_net port created."
    } else {
        puts "  -> $pg_net port exists."
    }
}
connect_pg_net -net VDD [get_ports VDD]
connect_pg_net -net VSS [get_ports VSS]
connect_pg_net -automatic

# ── 3. Layer directions from tech ────────────────────────────────────────────
set dir_M3  [get_attribute [get_layers M3]    routing_direction]
set dir_TOP [get_attribute [get_layers TOP_M] routing_direction]
puts "  -> Layer directions: M3=$dir_M3  TOP_M=$dir_TOP"

if {$dir_M3 eq "vertical" && $dir_TOP eq "horizontal"} {
    set V_LAYER M3    ; set H_LAYER TOP_M
} elseif {$dir_M3 eq "horizontal" && $dir_TOP eq "vertical"} {
    set V_LAYER TOP_M ; set H_LAYER M3
} else {
    puts "ERROR: M3/TOP_M directions are '$dir_M3'/'$dir_TOP' -- expected one"
    puts "       vertical and one horizontal. Fix routing_direction in 02 first."
    error "PG layer direction check failed"
}
set W(M3)    1.2 ; set S(M3)    0.8
set W(TOP_M) 2.0 ; set S(TOP_M) 1.0

# ── 4. Core ring ─────────────────────────────────────────────────────────────
create_pg_ring_pattern ring_pat \
    -horizontal_layer $H_LAYER -horizontal_width 3.0 -horizontal_spacing 1.0 \
    -vertical_layer   $V_LAYER -vertical_width   3.0 -vertical_spacing   1.0

# FIX (REV 2): push the ring 4 um away from the core edge.
# Without an offset the ring hugs the core boundary. The inner M3 ring
# segment (VSS) then sits right on top of / next to the bottom and top
# M1 rails (y = 20 and y = 524), which in this row stack are VDD.
# Every VDD stacked via M1->TOP_M on those two rails needs an M3 landing
# pad there, which would short/space-violate the VSS ring, so ICC2 deletes
# all of them ("Found 16 dangling/floating vias" = 2 rails x 8 straps).
# Result: rails PATH_40_0 and PATH_40_90 float -> every cell in the first
# and last row floats on VDD. 4 um offset: ring occupies ~9..16 um below the
# core, leaving a 4 um clear gap. Same {offset: {x y}} form as the
# reference group's U-2022.12-SP3 script, which ran successfully.
set_pg_strategy core_ring \
    -core \
    -pattern {{pattern: ring_pat} {nets: {VDD VSS}} {offset: {4.0 4.0}}}
compile_pg -strategies core_ring

# ── 5. Mesh ──────────────────────────────────────────────────────────────────
create_pg_mesh_pattern mesh_pat \
    -layers [list \
        [list [list vertical_layer: $V_LAYER]   [list width: $W($V_LAYER)] \
              [list spacing: $S($V_LAYER)]      [list pitch: $MESH_PITCH]] \
        [list [list horizontal_layer: $H_LAYER] [list width: $W($H_LAYER)] \
              {spacing: interleaving}           [list pitch: $H_PITCH] \
              [list offset: $H_OFFSET]] ]
puts "  -> H straps on $H_LAYER: pitch $H_PITCH um, interleaved, offset $H_OFFSET um (mid-row)"

set ext_ok [catch {
    set_pg_strategy core_mesh \
        -core \
        -pattern {{pattern: mesh_pat} {nets: {VDD VSS}}} \
        -extension {{stop: design_boundary_and_generate_pin}}
} ext_msg]
if {$ext_ok != 0} {
    puts "WARNING: design_boundary_and_generate_pin rejected: $ext_msg"
    puts "         Falling back to -extension {{stop: outermost_ring}}"
    set_pg_strategy core_mesh \
        -core \
        -pattern {{pattern: mesh_pat} {nets: {VDD VSS}}} \
        -extension {{stop: outermost_ring}}
}
compile_pg -strategies core_mesh

# ── 6. Checks (ring + mesh only -- no rails yet) ─────────────────────────────
check_pg_missing_vias > ${RPT_DIR}/pg_missing_vias_03.rpt
check_pg_drc          > ${RPT_DIR}/pg_drc_03.rpt
check_pg_connectivity > ${RPT_DIR}/pg_conn_03.rpt

# PG pin sanity
foreach pg_net {VDD VSS} {
    if {[catch {
        set nterm [sizeof_collection [get_terminals -quiet -of_objects [get_ports $pg_net]]]
        puts "  -> $pg_net terminals on boundary: $nterm"
        if {$nterm == 0} { puts "WARNING: $pg_net has no physical pin shape." }
    } msg]} { puts "  -> terminal check skipped: $msg" }
}

# NOTE: core_rails strategy is deliberately absent here.
# It will be defined and compiled in run_04_place.tcl after place_opt,
# when real placed cells are present for correct via insertion.

save_block -as ${DESIGN}_power
puts "  -> Power plan complete: ring + mesh only (V ${MESH_PITCH}um, H ${H_PITCH}um mid-row)."
puts "  -> M1 rails will be compiled in run_04_place.tcl after placement."
