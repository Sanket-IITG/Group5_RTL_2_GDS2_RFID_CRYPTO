// =============================================================================
// tb_dbb_oversampler.sv
// Unit testbench for dbb_oversampler (2-FF CDC + 8x sample_tick generator +
// 5-tap majority vote), driven directly (not through the decoder).
//
// Checks:
//   1. sample_tick period is exactly 59 clock cycles between assertions.
//   2. CDC synchronizer latency is exactly 2 clock cycles (sync_0, sync_1),
//      inspected via hierarchical reference into the DUT -- standard and
//      acceptable at unit-test level, since we're validating the CDC's own
//      internal timing, not just its black-box output.
//   3. Majority-vote correctness: drives a specific 5-value window (via 5
//      consecutive sample-tick intervals) and checks rx_filtered_bit lands
//      on the correct majority result, including a transition case.
//   4. A single-clock-cycle glitch that does NOT line up with a sample_tick
//      instant must NOT propagate to rx_filtered_bit.
//
// Run:
//   xrun -sv -access +rwc \
//        ../rtl/crypto_rfid_subsystem_FINAL_v2.v \
//        tb_dbb_oversampler.sv -top tb_dbb_oversampler
// =============================================================================
`timescale 1ns / 1ps

module tb_dbb_oversampler;

    reg  clk;
    reg  rst_n;
    reg  rfid_rx_bit;
    wire rx_filtered_bit;
    wire sample_tick;

    int errors = 0;

    dbb_oversampler dut (
        .clk             (clk),
        .rst_n           (rst_n),
        .rfid_rx_bit     (rfid_rx_bit),
        .rx_filtered_bit (rx_filtered_bit),
        .sample_tick     (sample_tick)
    );

    initial clk = 0;
    always #10 clk = ~clk; // period value arbitrary; only edge count matters

    task automatic reset_dut();
        rst_n = 0;
        rfid_rx_bit = 0;
        repeat (3) @(posedge clk);
        rst_n = 1;
        @(posedge clk);
    endtask

    // ---- Check 1: sample_tick period ----
    task automatic check_sample_tick_period();
        int gap;
        $display("=== Check 1: sample_tick period ===");
        // wait for the first tick, then measure to the second
        while (sample_tick !== 1'b1) @(posedge clk);
        gap = 0;
        do begin
            @(posedge clk);
            gap++;
        end while (sample_tick !== 1'b1);
        if (gap == 59) begin
            $display("PASS: sample_tick period = %0d clock cycles (expected 59)", gap);
        end else begin
            $display("FAIL: sample_tick period = %0d clock cycles (expected 59)", gap);
            errors++;
        end
    endtask

    // ---- Check 2: CDC latency (hierarchical peek at internal sync FFs) ----
    task automatic check_cdc_latency();
        $display("=== Check 2: 2-FF CDC synchronizer latency ===");
        rfid_rx_bit = 0;
        @(posedge clk);
        rfid_rx_bit = 1; // raw async transition happens "now"
        @(posedge clk); // 1 cycle later
        if (dut.sync_0 !== 1'b1) begin
            $display("FAIL: sync_0 did not capture the new value after 1 cycle");
            errors++;
        end
        if (dut.sync_1 !== 1'b0) begin
            $display("FAIL: sync_1 changed too early (should still be old value after 1 cycle)");
            errors++;
        end
        @(posedge clk); // 2 cycles later
        if (dut.sync_1 !== 1'b1) begin
            $display("FAIL: sync_1 did not capture the new value after 2 cycles");
            errors++;
        end else begin
            $display("PASS: sync_0/sync_1 show the expected 2-cycle CDC latency");
        end
        rfid_rx_bit = 0;
        repeat (5) @(posedge clk);
    endtask

    // Holds rfid_rx_bit at `val` for a full sample_tick interval (59+ cycles),
    // so by the time the NEXT sample_tick fires, the CDC has long since
    // settled and that sample_tick's vote will observe `val`.
    task automatic hold_and_wait_one_tick(input bit val);
        rfid_rx_bit = val;
        @(posedge clk);
        while (sample_tick !== 1'b1) @(posedge clk);
    endtask

    // ---- Check 3: majority vote correctness ----
    task automatic check_majority_vote();
        $display("=== Check 3: 5-tap majority vote ===");
        rfid_rx_bit = 0;
        repeat (65) @(posedge clk); // flush out reset-state window with settled zeros

        // Drive window contents [1,1,1,0,0] across 5 consecutive ticks (3 ones -> majority 1)
        hold_and_wait_one_tick(1);
        hold_and_wait_one_tick(1);
        hold_and_wait_one_tick(1);
        hold_and_wait_one_tick(0);
        hold_and_wait_one_tick(0);
        @(posedge clk); // let the vote register settle post-tick
        if (rx_filtered_bit !== 1'b1) begin
            $display("FAIL: window [1,1,1,0,0] (3 ones) -> rx_filtered_bit=%b, expected 1", rx_filtered_bit);
            errors++;
        end else begin
            $display("PASS: window [1,1,1,0,0] (3 ones) -> rx_filtered_bit=1");
        end

        // Shift one more '0' in -> window becomes [1,1,0,0,0] (2 ones -> majority 0)
        hold_and_wait_one_tick(0);
        @(posedge clk);
        if (rx_filtered_bit !== 1'b0) begin
            $display("FAIL: window [1,1,0,0,0] (2 ones) -> rx_filtered_bit=%b, expected 0", rx_filtered_bit);
            errors++;
        end else begin
            $display("PASS: window [1,1,0,0,0] (2 ones) -> rx_filtered_bit=0");
        end
    endtask

    // ---- Check 4: single-cycle glitch rejection ----
    task automatic check_glitch_rejection();
        $display("=== Check 4: single-clock-cycle glitch rejection ===");
        rfid_rx_bit = 1;
        // The majority voter has a 5-sample window, so 65 system clocks
        // are not enough to guarantee five sample_ticks. Wait for five
        // actual sample ticks instead of assuming a fixed number of clocks.
        repeat (5) begin
            while (sample_tick !== 1'b1) @(posedge clk);
            @(posedge clk); // move past the tick/NBA update
        end

        if (rx_filtered_bit !== 1'b1) begin
            $display("FAIL: precondition not met -- rx_filtered_bit should be 1 before glitch test");
            errors++;
        end

        // Wait until just AFTER a sample_tick, so we're mid-interval and far
        // from the next tick, then inject a single-cycle glitch to 0.
        while (sample_tick !== 1'b1) @(posedge clk);
        @(posedge clk);
        repeat (10) @(posedge clk); // move well clear of the tick boundary
        rfid_rx_bit = 0;
        @(posedge clk);
        rfid_rx_bit = 1; // glitch lasted exactly 1 cycle
        repeat (50) @(posedge clk); // run out the rest of this tick interval

        if (rx_filtered_bit !== 1'b1) begin
            $display("FAIL: a single-cycle glitch (well clear of any sample_tick) flipped rx_filtered_bit to %b",
                      rx_filtered_bit);
            errors++;
        end else begin
            $display("PASS: single-cycle glitch did not propagate to rx_filtered_bit");
        end
    endtask

    initial begin
        reset_dut();
        check_sample_tick_period();
        reset_dut();
        check_cdc_latency();
        reset_dut();
        check_majority_vote();
        reset_dut();
        check_glitch_rejection();

        if (errors == 0)
            $display("*** tb_dbb_oversampler: ALL CASES PASSED ***");
        else
            $display("*** tb_dbb_oversampler: %0d FAILURE(S) ***", errors);

        $finish;
    end

endmodule

