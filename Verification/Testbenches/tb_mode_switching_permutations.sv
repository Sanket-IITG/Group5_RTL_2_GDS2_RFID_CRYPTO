// =============================================================================
// tb_mode_switching_permutations.sv
//
// Test 5: Mode Switching Permutations
//
// Description:
//   Aggressively toggles between Mode 0, Mode 1, and Mode 2 using alternating
//   data payloads (All Zeros vs. All Ones).  Proves that the pipeline soft-reset
//   logic prevents stale state retention, ghost triggers, and data bleeding
//   across modes.
//
// Sub-cases (matching the screenshot exactly):
//   mode01  (Mode 0 -> Mode 1)
//     Step 1: Mode 0, Zeros Payload  -> expect cipher CT = 5579c1387b228445
//     Step 2: Mode 1, Ones  Payload  -> expect frame_data = ffffffffffffffff
//
//   mode10  (Mode 1 -> Mode 0)
//     Step 1: Mode 1, Zeros Payload  -> expect frame_data = 0000000000000000
//     Step 2: Mode 0, Ones  Payload  -> expect cipher CT = a112ffc72f68417b
//
//   mode12  (Mode 1 -> Mode 2)
//     Step 1: Mode 1, Zeros Payload  -> expect frame_data = 0000000000000000
//     Step 2: Mode 2, Ones  Payload  -> expect cipher CT = a112ffc72f68417b
//
// Key design choices (matching tb_crypto_rfid_top_mode0 exactly):
//   - SOF = drive_raw_bit(1): full 472-clock Manchester symbol (HIGH then LOW).
//     NOT a separate half-bit pulse.
//   - Idle before SOF = drive_raw_idle(3): 3 full bit-periods (3*472=1416 clks).
//     NOT sample-tick counting.
//   - Mode 0 frame drive is BLOCKING (no fork/join_none).
//     drive_frame_uniform_byte() runs to completion, THEN poll_status_done().
//     This is safe because the cipher takes only ~31 cycles after frame_valid,
//     well within any APB polling gap.
//   - poll_status_done() waits 50 clocks between APB reads (not 5) to avoid
//     hammering the bus while the cipher runs.
//
// Run:
//   xrun -sv -access +rwc \
//        ../rtl/crypto_rfid_subsystem_FINAL_v2.v \
//        ../tb/tb_mode_switching_permutations.sv \
//        -top tb_mode_switching_permutations
// =============================================================================
`timescale 1ns / 1ps

module tb_mode_switching_permutations;

    // =========================================================================
    // Address map (v3)
    // =========================================================================
    localparam ADDR_CTRL       = 32'h00;
    localparam ADDR_STATUS     = 32'h04;
    localparam ADDR_KEY_0      = 32'h08;
    localparam ADDR_KEY_1      = 32'h0C;
    localparam ADDR_KEY_2      = 32'h10;
    localparam ADDR_DATA_BASE  = 32'h14;   // DATA_0
    localparam ADDR_DATA_1     = 32'h18;   // DATA_1 (triggers Mode 2 cipher)
    localparam ADDR_DATA_TRIG  = 32'h58;   // DATA_17 (triggers Mode 1 FSM)
    localparam ADDR_DATA_OUT_0 = 32'h5C;
    localparam ADDR_DATA_OUT_1 = 32'h60;

    localparam STATUS_DONE_BIT       = 0;
    localparam STATUS_DATA_READY_BIT = 1;
    localparam STATUS_BUSY_BIT       = 2;

    localparam MODE_LIVE   = 32'd0;
    localparam MODE_DBB    = 32'd1;
    localparam MODE_CRYPTO = 32'd2;

    // =========================================================================
    // Expected results
    // Published PRESENT-80 vectors (KEY = 80'h0):
    //   PT = 0x0000000000000000 -> CT = 5579c1387b228445
    //   PT = 0xFFFFFFFFFFFFFFFF -> CT = a112ffc72f68417b
    // =========================================================================
    localparam [63:0] EXP_CT_ZEROS = 64'h5579c1387b228445;
    localparam [63:0] EXP_CT_ONES  = 64'ha112ffc72f68417b;
    localparam [63:0] EXP_FD_ZEROS = 64'h0000000000000000;
    localparam [63:0] EXP_FD_ONES  = 64'hFFFFFFFFFFFFFFFF;

    // =========================================================================
    // Mode 0 timing ¿ must match dbb_oversampler exactly:
    //   div_cnt counts 0..58 = 59 clocks per sample tick
    //   OSR = 8 samples per bit -> 59 * 8 = 472 clocks per bit
    //   CLKS_PER_HALF_BIT = 236
    // =========================================================================
    localparam int CLKS_PER_HALF_BIT = 236;

    // =========================================================================
    // DUT signals
    // =========================================================================
    reg         clk;
    reg         rst_n;
    reg         psel, penable, pwrite;
    reg  [31:0] paddr, pwdata;
    wire [31:0] prdata;
    wire        pready;
    reg         rfid_rx_bit;
    wire        rfid_tx_bit;

    int errors = 0;

    crypto_rfid_top dut (
        .clk         (clk),
        .rst_n       (rst_n),
        .psel        (psel),
        .penable     (penable),
        .pwrite      (pwrite),
        .paddr       (paddr),
        .pwdata      (pwdata),
        .prdata      (prdata),
        .pready      (pready),
        .rfid_rx_bit (rfid_rx_bit),
        .rfid_tx_bit (rfid_tx_bit)
    );

    initial clk = 0;
    always #10 clk = ~clk;   // 50 MHz

    // =========================================================================
    // APB driver tasks
    // =========================================================================
    task automatic apb_write(input [31:0] addr, input [31:0] data);
        @(posedge clk);
        psel = 1; penable = 0; pwrite = 1; paddr = addr; pwdata = data;
        @(posedge clk);
        penable = 1;
        @(posedge clk);
        psel = 0; penable = 0; pwrite = 0;
    endtask

    task automatic apb_read(input [31:0] addr, output [31:0] data);
        @(posedge clk);
        psel = 1; penable = 0; pwrite = 0; paddr = addr;
        @(posedge clk);
        penable = 1;
        @(posedge clk);
        data = prdata;
        psel = 0; penable = 0;
    endtask

    // =========================================================================
    // Reset ¿ 3 clocks asserted, release, 5 cycles for 2-FF sync-release
    // =========================================================================
    task automatic reset_dut();
        rst_n = 0;
        psel = 0; penable = 0; pwrite = 0; paddr = 0; pwdata = 0;
        rfid_rx_bit = 0;
        repeat (3) @(posedge clk);
        rst_n = 1;
        repeat (5) @(posedge clk);
    endtask

    // =========================================================================
    // Key write (80-bit key across 3 registers)
    // =========================================================================
    task automatic write_key(input [79:0] key);
        apb_write(ADDR_KEY_0, key[31:0]);
        apb_write(ADDR_KEY_1, key[63:32]);
        apb_write(ADDR_KEY_2, {16'd0, key[79:64]});
    endtask

    // =========================================================================
    // Mode 0: raw waveform drive tasks
    // Copied directly from tb_crypto_rfid_top_mode0 ¿ do not change timing.
    //
    // drive_raw_bit(1) = Logic 1 = HIGH half then LOW half  (H->L mid-bit)
    // drive_raw_bit(0) = Logic 0 = LOW  half then HIGH half (L->H mid-bit)
    //
    // SOF = drive_raw_bit(1):  the decoder arms on silence then transitions
    //   on the falling edge of this symbol into RX_PAYLOAD (skip_first_check=1).
    //
    // Idle = drive_raw_idle(3): 3 full bit-periods of LOW.
    //   SOF_IDLE_THRESH = 10 sample ticks; 3 bit-periods = 3*8 = 24 ticks >> 10.
    // =========================================================================
    task automatic drive_raw_bit(input bit v);
        if (v) begin
            rfid_rx_bit = 1; repeat (CLKS_PER_HALF_BIT) @(posedge clk);
            rfid_rx_bit = 0; repeat (CLKS_PER_HALF_BIT) @(posedge clk);
        end else begin
            rfid_rx_bit = 0; repeat (CLKS_PER_HALF_BIT) @(posedge clk);
            rfid_rx_bit = 1; repeat (CLKS_PER_HALF_BIT) @(posedge clk);
        end
    endtask

    task automatic drive_raw_idle(input int n_bit_periods);
        rfid_rx_bit = 0;
        repeat (n_bit_periods * 2 * CLKS_PER_HALF_BIT) @(posedge clk);
    endtask

    // Drive one complete uniform-byte frame (8 identical bytes + odd parity).
    // BLOCKING ¿ returns only after the final EOF idle period completes.
    // The cipher fires during the EOF idle and needs only ~31 extra cycles,
    // so poll_status_done() called immediately after will catch it.
    task automatic drive_frame_uniform_byte(input byte val);
        bit p;
        // 3 idle bit-periods -> arms the decoder (silence_cnt >= SOF_IDLE_THRESH=10)
        drive_raw_idle(3);
        // SOF: full Manchester Logic-1 symbol (rising then falling)
        drive_raw_bit(1);
        // 8 data bytes, LSB first, odd parity per byte
        for (int byte_idx = 0; byte_idx < 8; byte_idx++) begin
            p = 1;   // odd parity seed
            for (int i = 0; i < 8; i++) begin
                drive_raw_bit(val[i]);
                p = p ^ val[i];
            end
            drive_raw_bit(p);   // parity bit
        end
        // EOF: 3 idle bit-periods of LOW (silence_cnt > 8 ticks fires frame_valid)
        drive_raw_idle(3);
    endtask

    // =========================================================================
    // Mode 0: poll DONE (bit 0) and check ciphertext
    // =========================================================================
    task automatic poll_and_check_mode0(
        input  [63:0] expected,
        input  string label
    );
        logic [31:0] status_val, lo, hi;
        logic [63:0] ct;
        int n;

        n = 0;
        forever begin
            apb_read(ADDR_STATUS, status_val);
            if (status_val[STATUS_DONE_BIT] === 1'b1) break;
            n++;
            if (n > 500) begin
                $display("FAIL [%s]: DONE never set after %0d polls", label, n);
                errors++;
                return;
            end
            repeat (50) @(posedge clk);
        end

        apb_read(ADDR_DATA_OUT_0, lo);
        apb_read(ADDR_DATA_OUT_1, hi);
        ct = {hi, lo};

        if (ct !== expected) begin
            $display("FAIL [%s]: ciphertext=64'h%h  expected=64'h%h", label, ct, expected);
            errors++;
        end else begin
            $display("    [MODE 0] PASS! Output: %h", ct);
        end
    endtask

    // =========================================================================
    // Mode 1 stream data (Python-verified, identical to tb_mode1)
    // =========================================================================
    function automatic void fill_stream_00(output logic [31:0] w [0:17]);
        w[0]  = 32'hF0F0F0F0; w[1]  = 32'hF0F0F0F0; w[2]  = 32'hF0F0F00F;
        w[3]  = 32'hF0F0F0F0; w[4]  = 32'hF0F00FF0; w[5]  = 32'hF0F0F0F0;
        w[6]  = 32'hF00FF0F0; w[7]  = 32'hF0F0F0F0; w[8]  = 32'h0FF0F0F0;
        w[9]  = 32'hF0F0F0F0; w[10] = 32'hF0F0F0F0; w[11] = 32'hF0F0F00F;
        w[12] = 32'hF0F0F0F0; w[13] = 32'hF0F00FF0; w[14] = 32'hF0F0F0F0;
        w[15] = 32'hF00FF0F0; w[16] = 32'hF0F0F0F0; w[17] = 32'h0FF0F0F0;
    endfunction

    function automatic void fill_stream_ff(output logic [31:0] w [0:17]);
        for (int i = 0; i < 18; i++) w[i] = 32'h0F0F0F0F;
    endfunction

    // =========================================================================
    // Mode 1: load 576-bit stream and fire trigger, then poll and check
    // =========================================================================
    task automatic run_mode1(
        input logic [31:0] words [0:17],
        input [63:0]       expected,
        input string       label
    );
        logic [31:0] status_val, lo, hi;
        logic [63:0] fd;
        int n;

        // Write DATA_0..DATA_17; writing DATA_17 (0x58) fires mode1_trigger
        for (int i = 0; i < 18; i++)
            apb_write(ADDR_DATA_BASE + i*4, words[i]);

        // Poll DATA_READY (bit 1)
        n = 0;
        forever begin
            apb_read(ADDR_STATUS, status_val);
            if (status_val[STATUS_DATA_READY_BIT] === 1'b1) break;
            n++;
            if (n > 2000) begin
                $display("FAIL [%s]: DATA_READY never set after %0d polls", label, n);
                errors++;
                return;
            end
            repeat (100) @(posedge clk);
        end

        // Cipher must NOT have fired in Mode 1
        if (status_val[STATUS_DONE_BIT] === 1'b1) begin
            $display("FAIL [%s]: DONE bit set ¿ cipher must not fire in Mode 1", label);
            errors++;
        end
        if (status_val[STATUS_BUSY_BIT] === 1'b1) begin
            $display("FAIL [%s]: BUSY bit set ¿ cipher must not fire in Mode 1", label);
            errors++;
        end

        apb_read(ADDR_DATA_OUT_0, lo);
        apb_read(ADDR_DATA_OUT_1, hi);
        fd = {hi, lo};

        if (fd !== expected) begin
            $display("FAIL [%s]: frame_data=64'h%h  expected=64'h%h", label, fd, expected);
            errors++;
        end else begin
            $display("    [MODE 1] PASS! Output: %h", fd);
        end
    endtask

    // =========================================================================
    // Mode 2: write plaintext, trigger cipher, poll DONE and check ciphertext
    // =========================================================================
    task automatic run_mode2(
        input [63:0] pt,
        input [63:0] expected,
        input string label
    );
        logic [31:0] status_val, lo, hi;
        logic [63:0] ct;
        int n;

        // DATA_0 = PT[31:0] staging; DATA_1 = PT[63:32] + fires crypto_trigger
        apb_write(ADDR_DATA_BASE, pt[31:0]);
        apb_write(ADDR_DATA_1,    pt[63:32]);

        // Poll DONE (bit 0)
        n = 0;
        forever begin
            apb_read(ADDR_STATUS, status_val);
            if (status_val[STATUS_DONE_BIT] === 1'b1) break;
            n++;
            if (n > 500) begin
                $display("FAIL [%s]: DONE never set after %0d polls", label, n);
                errors++;
                return;
            end
            repeat (5) @(posedge clk);
        end

        apb_read(ADDR_DATA_OUT_0, lo);
        apb_read(ADDR_DATA_OUT_1, hi);
        ct = {hi, lo};

        if (ct !== expected) begin
            $display("FAIL [%s]: ciphertext=64'h%h  expected=64'h%h", label, ct, expected);
            errors++;
        end else begin
            $display("    [MODE 2] PASS! Output: %h", ct);
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        logic [31:0] words[0:17];

        $display("================================================================");
        $display(" tb_mode_switching_permutations: Test 5 - Mode Switching");
        $display("================================================================");

        // =====================================================================
        // TESTCASE: mode01  (Mode 0 -> Mode 1)
        // =====================================================================
        $display("\n--- TESTCASE: mode01 (Mode 0 -> Mode 1) ---");

        reset_dut();

        // Step 1: Mode 0, Zeros Payload
        $display("  > Switch to Mode 0 (Zeros Payload)");
        apb_write(ADDR_CTRL, MODE_LIVE);
        write_key(80'h0);
        drive_frame_uniform_byte(8'h00);          // blocking
        poll_and_check_mode0(EXP_CT_ZEROS, "mode01/Mode0/Zeros");

        // Step 2: Mode 1, Ones Payload
        $display("  > Switch to Mode 1 (Ones Payload)");
        apb_write(ADDR_CTRL, MODE_DBB);
        fill_stream_ff(words);
        run_mode1(words, EXP_FD_ONES, "mode01/Mode1/Ones");

        // =====================================================================
        // TESTCASE: mode10  (Mode 1 -> Mode 0)
        // =====================================================================
        $display("\n--- TESTCASE: mode10 (Mode 1 -> Mode 0) ---");

        reset_dut();

        // Step 1: Mode 1, Zeros Payload
        $display("  > Switch to Mode 1 (Zeros Payload)");
        apb_write(ADDR_CTRL, MODE_DBB);
        fill_stream_00(words);
        run_mode1(words, EXP_FD_ZEROS, "mode10/Mode1/Zeros");

        // Step 2: Mode 0, Ones Payload
        $display("  > Switch to Mode 0 (Ones Payload)");
        apb_write(ADDR_CTRL, MODE_LIVE);
        write_key(80'h0);
        drive_frame_uniform_byte(8'hFF);          // blocking
        poll_and_check_mode0(EXP_CT_ONES, "mode10/Mode0/Ones");

        // =====================================================================
        // TESTCASE: mode12  (Mode 1 -> Mode 2)
        // =====================================================================
        $display("\n--- TESTCASE: mode12 (Mode 1 -> Mode 2) ---");

        reset_dut();

        // Step 1: Mode 1, Zeros Payload
        $display("  > Switch to Mode 1 (Zeros Payload)");
        apb_write(ADDR_CTRL, MODE_DBB);
        fill_stream_00(words);
        run_mode1(words, EXP_FD_ZEROS, "mode12/Mode1/Zeros");

        // Step 2: Mode 2, Ones Payload
        $display("  > Switch to Mode 2 (Ones Payload)");
        apb_write(ADDR_CTRL, MODE_CRYPTO);
        write_key(80'h0);
        run_mode2(64'hFFFFFFFFFFFFFFFF, EXP_CT_ONES, "mode12/Mode2/Ones");

        // =====================================================================
        // Summary
        // =====================================================================
        $display("\n================================================================");
        if (errors == 0)
            $display("*** tb_mode_switching_permutations: ALL TESTS PASSED (0 errors) ***");
        else
            $display("*** tb_mode_switching_permutations: %0d FAILURE(S) ***", errors);
        $display("================================================================");
        $finish;
    end

endmodule
