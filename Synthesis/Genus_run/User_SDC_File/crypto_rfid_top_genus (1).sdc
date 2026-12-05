# =============================================================================
# crypto_rfid_top_genus.sdc
# Extracted from synth_dc.tcl — user-defined timing constraints only
# SCL 180nm, slow-slow corner | Target clock: 50 MHz (20 ns period)
# =============================================================================

create_clock -name clk -period 20.0 -waveform {0.0 10.0} [get_ports clk]

set_clock_uncertainty -setup 2.0 [get_clocks clk]
set_clock_uncertainty -hold  0.2 [get_clocks clk]
set_clock_transition 0.3 [get_clocks clk]

# Asynchronous reset false path
set_false_path -from [get_ports rst_n]

# Input delays: maximum (setup) and minimum (hold)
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

# Output delays: maximum and minimum
set_output_delay -max 4.0 -clock clk [get_ports prdata]
set_output_delay -max 4.0 -clock clk [get_ports pready]
set_output_delay -max 4.0 -clock clk [get_ports rfid_tx_bit]

set_output_delay -min 0.0 -clock clk [get_ports prdata]
set_output_delay -min 0.0 -clock clk [get_ports pready]
set_output_delay -min 0.0 -clock clk [get_ports rfid_tx_bit]

# Input transition (slew)
set_input_transition 0.5 [get_ports psel]
set_input_transition 0.5 [get_ports penable]
set_input_transition 0.5 [get_ports pwrite]
set_input_transition 0.5 [get_ports paddr]
set_input_transition 0.5 [get_ports pwdata]
set_input_transition 0.5 [get_ports rfid_rx_bit]

# Output capacitive load
set_load 0.05 [get_ports prdata]
set_load 0.05 [get_ports pready]
set_load 0.05 [get_ports rfid_tx_bit]
