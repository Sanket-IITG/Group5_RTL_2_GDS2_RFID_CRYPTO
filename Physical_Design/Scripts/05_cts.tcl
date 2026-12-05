# =============================================================================
# 05_cts.tcl  --  Clock Tree Synthesis for crypto_rfid_top (ICC2)
# =============================================================================
set DESIGN  "crypto_rfid_top"
set RPT_DIR "/storage/EE5239G5/icc2_run/reports"

# ---------------------------------------------------------------------------
# Open the placed block (open_block is in the run wrapper, but safe to repeat)
# ---------------------------------------------------------------------------
# open_block ${DESIGN}_place   ;# already opened by run_05_cts.tcl

# ---------------------------------------------------------------------------
# CTS target: skew and latency
# ---------------------------------------------------------------------------
set_clock_tree_options \
    -target_skew    0.200 \
    -target_latency 1.000

# ---------------------------------------------------------------------------
# NDR (Non-Default Routing Rules) for clock nets
# Wider wires + larger spacing on M2/M3 reduce RC on clock paths.
# At 50% core utilization there is sufficient M2 headroom for these rules.
# ---------------------------------------------------------------------------
create_routing_rule clk_ndr \
    -widths   {M3 0.56 TOP_M 0.88} \
    -spacings {M3 0.28 TOP_M 0.46}

set_clock_routing_rules \
    -rules              clk_ndr \
    -min_routing_layer  M3 \
    -max_routing_layer  TOP_M

# ---------------------------------------------------------------------------
# Clock buffer / inverter cells
# Query the actual cell names in the loaded NDM so we don't hard-code names
# that may not exist. SCL180 typically uses CLKBUF_X / CLKINV_X style names.
# If the query returns nothing, ICC2 will use its own automatic selection.
# ---------------------------------------------------------------------------
set cts_cells [get_lib_cells -quiet {*/CLKBUF_* */CLKINV_* */CLKBUF* */CLKINVX*}]
if {[sizeof_collection $cts_cells] > 0} {
    set_lib_cell_purpose -include cts $cts_cells
    puts "  -> CTS cells set: [get_object_name $cts_cells]"
} else {
    # Print available cells so you can pick the right pattern
    puts "WARNING: No dedicated clock cells matched. ICC2 will auto-select."
    puts "  Available lib cells (first 30):"
    set all_cells [get_lib_cells -quiet */*]
    set i 0
    foreach_in_collection c $all_cells {
        puts "    [get_object_name $c]"
        incr i
        if {$i >= 30} { puts "    ... (use 'get_lib_cells */*' to see all)"; break }
    }
}

# ---------------------------------------------------------------------------
# Run CTS (synthesis + hold-fixing + clock net routing)
# ---------------------------------------------------------------------------
clock_opt

# ---------------------------------------------------------------------------
# Post-CTS reports
# ---------------------------------------------------------------------------
report_clock_qor -type summary > ${RPT_DIR}/cts_qor.rpt
report_clock_settings          > ${RPT_DIR}/cts_settings.rpt
report_timing  -max_paths 10   > ${RPT_DIR}/timing_postCTS.rpt
report_qor                     > ${RPT_DIR}/qor_postCTS.rpt
report_utilization             > ${RPT_DIR}/util_postCTS.rpt

puts "  -> CTS done. Check util_postCTS.rpt for utilization details."

save_block -as ${DESIGN}_cts
puts "  -> Block saved as ${DESIGN}_cts"