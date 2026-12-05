# =============================================================================
# synth_dc.tcl  ¿  Synopsys Design Compiler script for crypto_rfid_top
# SCL 180nm, slow-slow corner
# Target: 50 MHz (20 ns period)
# Tool: Synopsys Design Compiler T-2022.03-SP5
# =============================================================================

# -----------------------------------------------------------------------------
# 1. Environment setup
# -----------------------------------------------------------------------------
# Reset DC memory to prevent stale design conflicts from previous runs
remove_design -designs

set TOP_DESIGN  "crypto_rfid_top"
set RTL_FILE    "/storage/EE5239G5/verification/rtl/crypto_rfid_subsystem_FINAL_v2.v"
set REPORT_DIR  "/storage/EE5239G5/synthesis/dc_run/reports"
set OUTPUT_DIR  "/storage/EE5239G5/synthesis/dc_run/outputs"

file mkdir $REPORT_DIR
file mkdir $OUTPUT_DIR

# -----------------------------------------------------------------------------
# 2. Library setup
#    DC requires compiled .db file, not raw .lib
# -----------------------------------------------------------------------------
set_app_var search_path \
    "/storage/PDK_iitg/SCLPDK_V3.0_KIT/scl180/stdcell/fs120/4M1IL/liberty/lib_flow_ss"

set target_library "tsl18fs120_scl_ss.db"
set link_library   "* $target_library"
set symbol_library ""

puts "=== Using library: $target_library ==="

# -----------------------------------------------------------------------------
# 3. Read RTL
# -----------------------------------------------------------------------------
puts "--> Reading RTL..."
analyze -format verilog $RTL_FILE

# -----------------------------------------------------------------------------
# 4. Elaborate and link
# -----------------------------------------------------------------------------
puts "--> Elaborating $TOP_DESIGN..."
elaborate $TOP_DESIGN
current_design $TOP_DESIGN

puts "--> Linking design..."
if {[link] == 0} {
    puts "\[ERROR\]: Link failed ¿ unresolved references."
    exit 1
}

# Pre-synthesis structural check
check_design > ${REPORT_DIR}/check_design.rpt

# -----------------------------------------------------------------------------
# 5. Timing constraints
# -----------------------------------------------------------------------------

# ---- Clock: 50 MHz, 20 ns period ----
create_clock -name clk -period 20.0 -waveform {0.0 10.0} [get_ports clk]

# ---- Clock uncertainty (jitter + skew, pre-CTS) ----
# 2.0 ns setup = 10% of 20 ns period (industry standard for pre-layout)
# 0.2 ns hold  = accounts for clock network variation
set_clock_uncertainty -setup 2.0 [get_clocks clk]
set_clock_uncertainty -hold  0.2 [get_clocks clk]

# ---- Clock transition (pre-CTS ideal clock slew) ----
# Models rise/fall time of clock before real clock tree is built in P&R
set_clock_transition 0.3 [get_clocks clk]

# ---- Asynchronous reset: false path ----
# rst_n is resolved inside the design by a 2-FF synchronizer
# (rst_sync_0, rst_sync_1 in the RTL). The raw async reset port
# does not need to meet setup/hold to any flip-flop.
set_false_path -from [get_ports rst_n]

# ---- Input delays: 35% of clock period = 7.0 ns ----
# -max = setup check (worst case, late arrival)
# -min = hold check  (best case, earliest arrival)
set_input_delay -max 7.0 -clock clk [get_ports psel]
set_input_delay -max 7.0 -clock clk [get_ports penable]
set_input_delay -max 7.0 -clock clk [get_ports pwrite]
set_input_delay -max 7.0 -clock clk [get_ports paddr]
set_input_delay -max 7.0 -clock clk [get_ports pwdata]
set_input_delay -max 7.0 -clock clk [get_ports rfid_rx_bit]

set_input_delay -min 0.0 -clock clk [get_ports psel]
set_input_delay -min 0.0 -clock clk [get_ports penable]
set_input_delay -min 0.0 -clock clk [get_ports pwrite]
set_input_delay -min 0.0 -clock clk [get_ports paddr]
set_input_delay -min 0.0 -clock clk [get_ports pwdata]
set_input_delay -min 0.0 -clock clk [get_ports rfid_rx_bit]

# ---- Output delays: 20% of clock period = 4.0 ns ----
# Models setup time required by downstream receiver after our outputs switch
set_output_delay -max 4.0 -clock clk [get_ports prdata]
set_output_delay -max 4.0 -clock clk [get_ports pready]
set_output_delay -max 4.0 -clock clk [get_ports rfid_tx_bit]

set_output_delay -min 0.0 -clock clk [get_ports prdata]
set_output_delay -min 0.0 -clock clk [get_ports pready]
set_output_delay -min 0.0 -clock clk [get_ports rfid_tx_bit]

# ---- Input transition (slew rate on input ports) ----
# 0.5 ns = realistic worst-case for a 180nm-era PCB driver
set_input_transition 0.5 [get_ports psel]
set_input_transition 0.5 [get_ports penable]
set_input_transition 0.5 [get_ports pwrite]
set_input_transition 0.5 [get_ports paddr]
set_input_transition 0.5 [get_ports pwdata]
set_input_transition 0.5 [get_ports rfid_rx_bit]

# ---- Output load (capacitive load on output ports) ----
# 0.05 pF = short PCB trace + one receiver input capacitance
set_load 0.05 [get_ports prdata]
set_load 0.05 [get_ports pready]
set_load 0.05 [get_ports rfid_tx_bit]

# -----------------------------------------------------------------------------
# 6. Synthesis
# -----------------------------------------------------------------------------
puts "\n=== Starting compile... ==="
compile_ultra -no_autoungroup

# -----------------------------------------------------------------------------
# 7. Reports
# -----------------------------------------------------------------------------
puts "--> Generating reports..."

# Setup timing (max delay / late paths)
# -delay_type max = setup check, WNS must be positive
report_timing -delay_type max \
              -max_paths 10 \
              -path_type full \
              > ${REPORT_DIR}/timing_setup.rpt

# Hold timing (min delay / early paths)
# -delay_type min = hold check, slack must be positive
report_timing -delay_type min \
              -max_paths 10 \
              -path_type full \
              > ${REPORT_DIR}/timing_hold.rpt

# Area breakdown
report_area -hierarchy             > ${REPORT_DIR}/area.rpt

# Power dissipation
report_power                       > ${REPORT_DIR}/power.rpt

# Any constraint violations
report_constraint -all_violators   > ${REPORT_DIR}/violations.rpt

# QoR summary
report_qor                         > ${REPORT_DIR}/qor.rpt

# -----------------------------------------------------------------------------
# 8. Write outputs
# -----------------------------------------------------------------------------
puts "--> Writing gate-level netlist and SDC..."

# Gate-level Verilog netlist
write -format verilog \
      -hierarchy \
      -output ${OUTPUT_DIR}/crypto_rfid_top_netlist.v

# Post-synthesis SDC (constraints for P&R)
write_sdc ${OUTPUT_DIR}/crypto_rfid_top.sdc

# SDF (for gate-level simulation with back-annotated delays)
write_sdf ${OUTPUT_DIR}/crypto_rfid_top.sdf

# DDC database (to reopen this exact state in DC later)
write -format ddc \
      -hierarchy \
      -output ${OUTPUT_DIR}/crypto_rfid_top.ddc

puts "\n=== Synthesis complete ==="
puts "=== Reports in: ${REPORT_DIR} ==="
puts "=== Outputs in: ${OUTPUT_DIR} ==="

exit
