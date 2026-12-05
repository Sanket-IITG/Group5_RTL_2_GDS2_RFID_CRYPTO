// =============================================================================
// tb_present_sbox.sv
// Unit testbench for present_sbox (pure combinational, 4-bit LUT).
// Exhaustively applies all 16 possible inputs and checks against the
// published PRESENT S-box table. No clock needed -- this block is purely
// combinational.
//
// Run:
//   xrun -sv -access +rwc \
//        ../rtl/crypto_rfid_subsystem_FINAL_v2.v \
//        tb_present_sbox.sv -top tb_present_sbox
// =============================================================================
`timescale 1ns / 1ps

module tb_present_sbox;

    // Published PRESENT S-box, indexed 0..15 (same table the DUT itself uses --
    // this is the independent "golden" reference the DUT is checked against).
    localparam bit [3:0] GOLDEN [0:15] = '{
        4'hC, 4'h5, 4'h6, 4'hB, 4'h9, 4'h0, 4'hA, 4'hD,
        4'h3, 4'hE, 4'hF, 4'h8, 4'h4, 4'h7, 4'h1, 4'h2
    };

    reg  [3:0] in;
    wire [3:0] out;

    int errors = 0;

    present_sbox dut (
        .in  (in),
        .out (out)
    );

    initial begin
        $display("=== tb_present_sbox: exhaustive 16-input check ===");
        for (int i = 0; i < 16; i++) begin
            in = i[3:0];
            #1; // allow combinational settle
            if (out !== GOLDEN[i]) begin
                $display("FAIL: in=%h  got=%h  expected=%h", in, out, GOLDEN[i]);
                errors++;
            end else begin
                $display("PASS: in=%h -> out=%h", in, out);
            end
        end

        if (errors == 0)
            $display("*** tb_present_sbox: ALL 16 CASES PASSED ***");
        else
            $display("*** tb_present_sbox: %0d FAILURE(S) ***", errors);

        $finish;
    end

endmodule
