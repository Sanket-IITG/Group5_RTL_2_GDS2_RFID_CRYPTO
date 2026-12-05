// pg_supply.sv
// Add to xrun compile list for all post-layout runs.
// Drives VDD/VSS for gate-level netlist which excludes PG objects.
// Confirm PDK cell model port names (VDD/VSS vs vdd/vss) before use.
//
// HONEST NOTE (read before relying on this file):
//   * crypto_rfid_top_pnr.v has NO VDD/VSS ports or pins (written with
//     -exclude pg_objects), and this module is never instantiated by any
//     testbench, so xrun compiles it but it connects to nothing.
//   * CONFIRMED (deck_check.txt): the SCL fs120 vcs_sim_model cells have NO
//     VDD/VSS ports (e.g. "module dfcrn2 (D,CP,CDN,QN);"), so the no-PG
//     netlist simulates correctly and this file is a harmless no-op.
//   * If the models DO have VDD/VSS ports, this file does NOT fix it: those
//     pins would be left unconnected (Z) in the no-PG netlist. Tell me and
//     we will handle it properly (e.g. a power-aware model define, if the
//     PDK model file offers one).
//   * If the models use lowercase vdd/vss, change the two names below.
`timescale 1ns/1ps
module pg_supply();
    supply1 VDD;
    supply0 VSS;
endmodule
