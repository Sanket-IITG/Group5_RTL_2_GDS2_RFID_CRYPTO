# =============================================================================
# sta_hold_ff.tcl  --  STEP 3b: PrimeTime HOLD signoff, FF corner
# Run from /storage/EE5239G5/primetime_run (run_sta.sh does this for you):
#   pt_shell -f sta_hold_ff.tcl | tee logs/sta_hold_ff.log
#
# Structure follows the reference script in the prompt. Lines added on top of
# it are marked  [ADDED]  with the reason.
# =============================================================================
set RESULTS "/storage/EE5239G5/icc2_run/results"
set RPT     "reports_hold_ff"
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

report_qor                                              > $RPT/qor.rpt
report_global_timing                                    > $RPT/global_timing.rpt
report_analysis_coverage                                > $RPT/analysis_coverage.rpt
report_timing -delay_type min -max_paths 50 \
    -path_type full_clock_expanded \
    -significant_digits 4                               > $RPT/hold_critical_paths.rpt
# [ADDED] flop-to-flop hold paths only (input-pin paths cannot hide these)
report_timing -delay_type min -max_paths 50 \
    -from [all_registers -clock_pins] -to [all_registers -data_pins] \
    -path_type full_clock_expanded \
    -significant_digits 4                               > $RPT/hold_reg2reg.rpt
report_constraint -all_violators \
    -significant_digits 4                               > $RPT/all_violators.rpt
report_constraint -max_transition -verbose \
    -significant_digits 4                               > $RPT/max_transition.rpt
report_constraint -max_capacitance -verbose \
    -significant_digits 4                               > $RPT/max_capacitance.rpt
if {[catch {report_power > $RPT/power.rpt} msg]} {
    puts "WARNING: report_power failed ($msg) -- PrimePower license? Skipped."
}
report_clock -skew -attribute                           > $RPT/clock_summary.rpt

# This SDF is computed with the REAL ff library. Use it for simulation
# instead of ICC2's crypto_rfid_top_ff.sdf (see WORKFLOW, "SDF warning").
write_sdf -version 3.0 "outputs/crypto_rfid_top_ff_signoff.sdf"
exit
