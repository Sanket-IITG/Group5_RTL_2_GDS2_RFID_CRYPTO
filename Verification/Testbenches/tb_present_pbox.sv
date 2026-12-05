// =============================================================================
// tb_present_pbox.sv
// Unit testbench for present_pbox (pure combinational, 64-bit permutation).
// Standard PRESENT permutation: P(i) = 16*i mod 63 for i=0..62, P(63)=63.
// Walks a single '1' bit through all 64 input positions and checks it lands
// at the expected output position -- this exercises the entire permutation
// table (a bijection, so single-bit walking is a complete functional check).
// Also runs a couple of multi-bit sanity patterns (all-0s, all-1s, alternating)
// to catch anything a pure single-bit walk might miss (e.g. accidental bit
// aliasing/multi-driver issues in the generate block).
//
// Run:
//   xrun -sv -access +rwc \
//        ../rtl/crypto_rfid_subsystem_FINAL_v2.v \
//        tb_present_pbox.sv -top tb_present_pbox
// =============================================================================
`timescale 1ns / 1ps

module tb_present_pbox;

    reg  [63:0] in;
    wire [63:0] out;

    int errors = 0;

    function automatic int expected_pos(int i);
        return (i == 63) ? 63 : ((i * 16) % 63);
    endfunction

    present_pbox dut (
        .in  (in),
        .out (out)
    );

    initial begin
        $display("=== tb_present_pbox: single-bit walk, all 64 positions ===");
        for (int i = 0; i < 64; i++) begin
            in = 64'd0;
            in[i] = 1'b1;
            #1;
            begin
                automatic int exp_pos = expected_pos(i);
                automatic logic [63:0] expected = 64'd0;
                expected[exp_pos] = 1'b1;
                if (out !== expected) begin
                    $display("FAIL: in bit %0d set -> out=%h  expected bit %0d set (out=%h)",
                              i, out, exp_pos, expected);
                    errors++;
                end
            end
        end
        $display("Single-bit walk complete: %0d error(s) so far", errors);

        $display("=== tb_present_pbox: multi-bit sanity patterns ===");
        // All-zero in -> all-zero out (permutation of nothing is nothing)
        in = 64'd0;
        #1;
        if (out !== 64'd0) begin
            $display("FAIL: all-zero input produced nonzero output %h", out);
            errors++;
        end

        // All-one in -> all-one out (permutation is a bijection over all bits set)
        in = {64{1'b1}};
        #1;
        if (out !== {64{1'b1}}) begin
            $display("FAIL: all-one input produced non-all-one output %h", out);
            errors++;
        end

        // Alternating pattern: just confirm the output is still a valid bit-for-bit
        // permutation of the input (same popcount, and matches the same per-bit
        // mapping already verified above) -- reconstruct expected value directly.
        begin
            automatic logic [63:0] pattern = 64'h5555_5555_5555_5555;
            automatic logic [63:0] expected = 64'd0;
            in = pattern;
            #1;
            for (int i = 0; i < 64; i++)
                if (pattern[i]) expected[expected_pos(i)] = 1'b1;
            if (out !== expected) begin
                $display("FAIL: alternating pattern in=%h got=%h expected=%h", pattern, out, expected);
                errors++;
            end
        end

        if (errors == 0)
            $display("*** tb_present_pbox: ALL CASES PASSED ***");
        else
            $display("*** tb_present_pbox: %0d FAILURE(S) ***", errors);

        $finish;
    end

endmodule
