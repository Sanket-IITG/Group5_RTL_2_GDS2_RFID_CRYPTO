# =============================================================================
# eco_hold_ff.tcl  --  STEP 3c: PrimeTime HOLD ECO at the FF corner (option A)
# Run from /storage/EE5239G5/primetime_run (run_hold_eco.sh does this):
#   pt_shell -f eco_hold_ff.tcl > logs/eco_hold_ff.log 2>&1
#
# Loads the design EXACTLY like sta_hold_ff.tcl (same netlist, FF .db, SDC,
# virtual-clock IO setup with IO_CLK_LATENCY 0.45, SPEF), then:
#   1. lists hold violators before the ECO
#   2. fix_eco_timing -type hold  (inserts delay cells / buffers)
#   3. lists hold violators after the ECO (what PT expects ICC2 to get)
#   4. writes the changes as an ICC2 Tcl script for 09_hold_eco.tcl
# It does NOT change any file in icc2_run/. Nothing is applied until ICC2 runs.
# =============================================================================
set RESULTS "/storage/EE5239G5/icc2_run/results"
set RPT     "reports_eco_hold_ff"
file mkdir $RPT
file mkdir outputs

set target_library "/storage/PDK_iitg/SCLPDK_V3.0_KIT/scl180/stdcell/fs120/4M1IL/liberty/lib_flow_ff/tsl18fs120_scl_ff.db"
set link_library   "* $target_library"
# [ADDED] PrimeTime's own name for the link list is link_path. Setting both is
# harmless; it guarantees the .db is linked whichever name your PT honours.
set link_path      "* $target_library"

# [ADDED] needed before link if you want report_power to produce numbers.
# Uses a PrimePower license; if you have none, report_power below just errors
# and the rest of the script carries on.
set power_enable_analysis true

read_verilog  "$RESULTS/crypto_rfid_top_pnr.v"
current_design crypto_rfid_top
link

read_sdc "$RESULTS/crypto_rfid_top_ff.sdc"
# [CHANGED] IO-path clocking.
# The ICC2 SDC models "the outside chip gets its clock 1.13396 ns late" with
#   set_clock_latency 1.13396 [get_clocks clk]  +  set_propagated_clock [get_ports clk]
# ICC2 keeps that latency for IO paths, but PrimeTime does NOT: setting
# propagated on the clock's source port makes the whole clock object propagated
# (that is the UITE-315 warning), so the 1.134 ns is dropped and every
# input-pin -> flop path shows a false hold violation.
# PrimeTime's way to say the same thing is a VIRTUAL clock for the IO delays.
# IO_CLK_LATENCY = clock latency assumed at the external APB master / RFID front end.
#   1.13396 -> same assumption ICC2 optimised against (default)
#   0       -> strict: external data arrives exactly at the clk pin edge
set IO_CLK_LATENCY 0.45   ;# = on-chip clock insertion delay at FF (0.45-0.49 ns in the reports)
set_propagated_clock [get_clocks clk]
create_clock -name vclk -period 20 -waveform {0 10}
set_clock_latency $IO_CLK_LATENCY [get_clocks vclk]
set_clock_uncertainty -setup 2   [get_clocks vclk]
set_clock_uncertainty -hold  0.2 [get_clocks vclk]
# Same values as the SDC (all 68 inputs: -max 7 -min 0; all 34 outputs: -max 4 -min 0),
# now relative to vclk. rst_n stays a false path and has no input delay.
set io_in  [remove_from_collection [all_inputs] [get_ports {clk rst_n}]]
set io_out [all_outputs]
remove_input_delay  $io_in
remove_output_delay $io_out
set_input_delay  -clock [get_clocks vclk] -max 7 $io_in
set_input_delay  -clock [get_clocks vclk] -min 0 $io_in
set_output_delay -clock [get_clocks vclk] -max 4 $io_out
set_output_delay -clock [get_clocks vclk] -min 0 $io_out

# Newest SPEF in results/ (the older crypto_rfid_top.typ_125.spef is not used).
# Same typ_125 SPEF as setup: it is the only SPEF this PDK can produce
# (one TLUPlus file, SCL_TLUPLUS_4M1L_TYP.tlup).
read_parasitics -format spef \
    "$RESULTS/crypto_rfid_top_spef.typ_125.spef"
complete_net_parasitics

# [ADDED] proof that the SPEF really landed on the nets (look for 0 missing)
report_annotated_parasitics -check                      > $RPT/annotated_parasitics.rpt

# SI needs a PrimeTime-SI license. ALSO NOTE: the ICC2 log showed coupling
# caps OFF (cc = 0), so this SPEF probably has no coupling caps and SI will
# find little to analyse. Set to false if the license check fails.
set si_enable_analysis true
check_timing -verbose  > $RPT/check_timing.rpt
update_timing -full

# ---- 1. Before ------------------------------------------------------------
report_constraint -all_violators -min_delay \
    -significant_digits 4                               > $RPT/hold_violators_before.rpt
report_qor                                              > $RPT/qor_before.rpt

# ---- 2. Hold ECO ----------------------------------------------------------
# Delay cells dl01d1..dl04d1 (from the PDK CDL) plus the smallest buffers.
# fix_eco_timing wants PLAIN cell names: given "tsl18fs120_scl_ff/dl01d1" it
# printed PTECO-099 "library cell definition does not exist" and did nothing.
set eco_names {dl01d1 dl02d1 dl03d1 dl04d1 buffd1 bufbd1}
set eco_cells [get_lib_cells -quiet [lmap n $eco_names {string cat */ $n}]]
puts "ECO cells found in the FF .db: [get_object_name $eco_cells]"
if {[sizeof_collection $eco_cells] == 0} {
    puts "ERROR: none of the delay/buffer cells were found in the FF .db -- stopping."
    exit
}
# Only setup in THIS (FF) scenario is protected by PT here. SS setup has
# 4.66 ns of slack, far more than a few delay cells add; run_sta.sh re-checks it.
fix_eco_timing -type hold -buffer_list $eco_names

# ---- 3. After -------------------------------------------------------------
update_timing -full
report_constraint -all_violators -min_delay \
    -significant_digits 4                               > $RPT/hold_violators_after.rpt
report_constraint -all_violators -max_delay \
    -significant_digits 4                               > $RPT/setup_violators_after_ff.rpt
report_qor                                              > $RPT/qor_after.rpt

# ---- 4. Changes for ICC2 --------------------------------------------------
write_changes -format icc2tcl -output outputs/hold_eco_changes_icc2.tcl
puts "ECO changes written: outputs/hold_eco_changes_icc2.tcl"
exit
