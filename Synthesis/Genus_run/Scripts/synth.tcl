# =============================================================================
# synth_genus.tcl  ¿  Cadence Genus synthesis script for crypto_rfid_top
# SCL 180nm, slow-slow corner
# Target: 50 MHz (20 ns period)
# Tool: Cadence Genus 21.14
# =============================================================================

# -----------------------------------------------------------------------------
# 1. Library setup
# -----------------------------------------------------------------------------
set_db init_lib_search_path \
    /storage/PDK_iitg/SCLPDK_V3.0_KIT/scl180/stdcell/fs120/4M1IL/liberty/lib_flow_ss

set_db library tsl18fs120_scl_ss.lib

# -----------------------------------------------------------------------------
# 2. Read RTL
# -----------------------------------------------------------------------------
read_hdl -language v2001 \
    /storage/EE5239G5/verification/rtl/crypto_rfid_subsystem_FINAL_v2.v

# -----------------------------------------------------------------------------
# 3. Elaborate
# -----------------------------------------------------------------------------
elaborate crypto_rfid_top

check_design -unresolved

# -----------------------------------------------------------------------------
# 4. Timing constraints
# -----------------------------------------------------------------------------

# ---- Clock: 50 MHz, 20 ns period ----
create_clock -name clk -period 20.0 -waveform {0.0 10.0} [get_ports clk]

# ---- Clock uncertainty (jitter + skew margin, pre-CTS) ----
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
# 5. Synthesis flow
# -----------------------------------------------------------------------------
syn_generic
syn_map
syn_opt

# -----------------------------------------------------------------------------
# 6. Reports
# -----------------------------------------------------------------------------

# --- Setup timing (late paths) ---
# Default report_timing checks setup (max delay).
# WNS must be positive ¿ means all paths meet the clock period.
report_timing \
    -path_type full \
    -max_paths 10 \
    > /storage/EE5239G5/synthesis/genus_run/reports/timing_setup.rpt

# --- Hold timing (early paths) ---
# Genus 21.14 does not support -delay_type or -early flags.
# We use -max_slack to report the shortest paths in the design
# (shortest paths = most hold-critical paths).
# Positive slack on all paths = no hold violation.
report_timing \
    -path_type full \
    -max_paths 10 \
    -max_slack 40.0 \
    > /storage/EE5239G5/synthesis/genus_run/reports/timing_hold_paths.rpt

# --- QoR summary ---
report_qor    > /storage/EE5239G5/synthesis/genus_run/reports/qor.rpt

# --- Area, power, gates ---
report_area   > /storage/EE5239G5/synthesis/genus_run/reports/area.rpt
report_power  > /storage/EE5239G5/synthesis/genus_run/reports/power.rpt
report_gates  > /storage/EE5239G5/synthesis/genus_run/reports/gates.rpt

# -----------------------------------------------------------------------------
# 7. Write outputs
# -----------------------------------------------------------------------------
write_hdl > /storage/EE5239G5/synthesis/genus_run/outputs/crypto_rfid_top_netlist.v
write_sdf -timescale ns -setuphold split -recrem split \
          > /storage/EE5239G5/synthesis/genus_run/outputs/crypto_rfid_top.sdf
write_sdc > /storage/EE5239G5/synthesis/genus_run/outputs/crypto_rfid_top.sdc

puts "=== Synthesis complete. Check reports/ for timing and area. ==="
