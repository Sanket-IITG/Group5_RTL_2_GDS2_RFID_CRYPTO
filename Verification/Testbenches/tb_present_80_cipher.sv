// =============================================================================
// tb_present_80_cipher.sv
// Unit testbench for present_80_cipher.
//
// Test vectors are the 4 PUBLISHED PRESENT-80 test vectors (Bogdanov et al.,
// CHES 2007) -- these were independently cross-checked earlier against a
// from-scratch Python reference model built directly from the published
// algorithm spec (not copied from this RTL), so they are a trustworthy
// external oracle, not something this project invented.
//
// Checks:
//   1. Ciphertext correctness for all 4 vectors.
//   2. busy asserts the cycle after start, and deasserts the same cycle done
//      pulses (single-cycle done pulse, not sticky).
//   3. A spurious start pulse asserted WHILE busy is correctly ignored (does
//      not corrupt the in-flight computation) -- this exercises the
//      "if (start && !busy)" gating explicitly.
//   4. Observed start->done latency is reported (not hard-asserted to an
//      exact cycle count, since that count was derived by hand and deserves
//      independent simulator confirmation rather than baking in a guess that
//      could itself be wrong).
//
// Run:
//   xrun -sv -access +rwc \
//        ../rtl/crypto_rfid_subsystem_FINAL_v2.v \
//        tb_present_80_cipher.sv -top tb_present_80_cipher
// =============================================================================
`timescale 1ns / 1ps

module tb_present_80_cipher;

    reg         clk;
    reg         rst_n;
    reg         start;
    reg  [63:0] plaintext;
    reg  [79:0] key_in;
    wire [63:0] ciphertext;
    wire        done;
    wire        busy;

    int errors = 0;

    present_80_cipher dut (
        .clk        (clk),
        .rst_n      (rst_n),
        .start      (start),
        .plaintext  (plaintext),
        .key_in     (key_in),
        .ciphertext (ciphertext),
        .done       (done),
        .busy       (busy)
    );

    // 50 MHz-equivalent clock (period value is arbitrary for a unit test --
    // only edge count matters here, not absolute time)
    initial clk = 0;
    always #10 clk = ~clk;

    task automatic reset_dut();
        rst_n = 0;
        start = 0;
        plaintext = 64'd0;
        key_in    = 80'd0;
        repeat (3) @(posedge clk);
        rst_n = 1;
        @(posedge clk);
    endtask

    // Runs one vector, waits for done, checks ciphertext, reports latency.
    task automatic run_vector(input [63:0] pt, input [79:0] key,
                              input [63:0] expected_ct, input string label);
        int cycles;
        begin
            plaintext = pt;
            key_in    = key;
            @(posedge clk);
            start = 1;
            @(posedge clk);
            start = 0;
            cycles = 1;

            if (busy !== 1'b1) begin
                $display("FAIL [%s]: busy did not assert the cycle after start", label);
                errors++;
            end

            while (done !== 1'b1) begin
                @(posedge clk);
                cycles++;
                if (cycles > 200) begin
                    $display("FAIL [%s]: done never asserted after 200 cycles -- aborting", label);
                    errors++;
                    disable run_vector;
                end
            end

            $display("[%s] done asserted %0d cycles after start", label, cycles);

            if (ciphertext !== expected_ct) begin
                $display("FAIL [%s]: ciphertext=%h expected=%h", label, ciphertext, expected_ct);
                errors++;
            end else begin
                $display("PASS [%s]: ciphertext=%h matches expected", label, ciphertext);
            end

            @(posedge clk); // let done's single-cycle pulse clear
            if (done !== 1'b0) begin
                $display("FAIL [%s]: done did not deassert after one cycle (not a pulse)", label);
                errors++;
            end
            if (busy !== 1'b0) begin
                $display("FAIL [%s]: busy did not deassert once done", label);
                errors++;
            end
        end
    endtask

    initial begin
        $display("=== tb_present_80_cipher: 4 published PRESENT-80 test vectors ===");
        reset_dut();

        run_vector(64'h0000000000000000, 80'h00000000000000000000,
                   64'h5579c1387b228445, "key=0 pt=0");

        run_vector(64'h0000000000000000, 80'hFFFFFFFFFFFFFFFFFFFF,
                   64'he72c46c0f5945049, "key=FF..FF pt=0");

        run_vector(64'hFFFFFFFFFFFFFFFF, 80'h00000000000000000000,
                   64'ha112ffc72f68417b, "key=0 pt=FF..FF");

        run_vector(64'hFFFFFFFFFFFFFFFF, 80'hFFFFFFFFFFFFFFFFFFFF,
                   64'h3333dcd3213210d2, "key=FF..FF pt=FF..FF");

        $display("=== tb_present_80_cipher: start-while-busy protection check ===");
        begin
            plaintext = 64'h0000000000000000;
            key_in    = 80'h00000000000000000000;
            @(posedge clk);
            start = 1;
            @(posedge clk);
            start = 0;

            // Wait a few cycles into the computation, then fire a spurious
            // start with DIFFERENT plaintext/key -- this must be ignored,
            // since busy is already high.
            repeat (5) @(posedge clk);
            plaintext = 64'hDEADBEEFDEADBEEF; // should NOT affect the in-flight run
            key_in    = 80'hAAAAAAAAAAAAAAAAAAAA;
            start = 1;
            @(posedge clk);
            start = 0;

            while (done !== 1'b1) @(posedge clk);

            if (ciphertext !== 64'h5579c1387b228445) begin
                $display("FAIL: spurious start-while-busy corrupted the in-flight computation. got=%h expected=%h",
                          ciphertext, 64'h5579c1387b228445);
                errors++;
            end else begin
                $display("PASS: spurious start-while-busy correctly ignored, original computation completed intact");
            end
        end

        if (errors == 0)
            $display("*** tb_present_80_cipher: ALL CASES PASSED ***");
        else
            $display("*** tb_present_80_cipher: %0d FAILURE(S) ***", errors);

        $finish;
    end

endmodule
