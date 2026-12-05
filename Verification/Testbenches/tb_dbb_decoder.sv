// =============================================================================
// tb_dbb_decoder.sv
// Unit testbench for dbb_decoder
//
// IMPORTANT:
//   - dbb_oversampler is bypassed.
//   - sample_tick is asserted every clock.
//   - Each Manchester bit is represented by 8 samples.
//   - A 12-sample IDLE period is inserted before every SOF.
//   - Stimulus is changed on negedge so DUT samples stable data on posedge.
//
// Tests:
//   1. Clean frame
//   2. Corrupted parity
//   3. Manchester violation
//   4. Early EOF
//   5. Recovery after aborted frame
//   6. Two clean frames back-to-back
// =============================================================================

`timescale 1ns / 1ps

module tb_dbb_decoder;

    reg clk;
    reg rst_n;
    reg sample_tick;
    reg rx_filtered_bit;
    reg enable;

    wire [63:0] frame_data;
    wire        frame_valid;

    integer errors;

    // -------------------------------------------------------------------------
    // DUT
    // -------------------------------------------------------------------------

    dbb_decoder dut (
        .clk             (clk),
        .rst_n           (rst_n),
        .sample_tick     (sample_tick),
        .rx_filtered_bit (rx_filtered_bit),
        .enable          (enable),
        .frame_data      (frame_data),
        .frame_valid     (frame_valid)
    );

    // -------------------------------------------------------------------------
    // Clock
    // -------------------------------------------------------------------------

    initial clk = 0;
    always #10 clk = ~clk;

    // -------------------------------------------------------------------------
    // Scoreboard
    // -------------------------------------------------------------------------

    reg [63:0] captured_frame_data;
    integer frame_valid_count;

    always @(posedge clk) begin
        if (frame_valid) begin
            captured_frame_data <= frame_data;
            frame_valid_count   <= frame_valid_count + 1;
        end
    end

    // Debug monitor
    always @(posedge clk) begin
        if (frame_valid) begin
            $display("FRAME_VALID at T=%0t DATA=%h",
                     $time, frame_data);
        end
    end

    // -------------------------------------------------------------------------
    // Reset
    // -------------------------------------------------------------------------

    task reset_dut;
        begin
            rst_n               = 0;
            sample_tick         = 1;
            rx_filtered_bit     = 0;
            enable              = 1;
            frame_valid_count   = 0;
            captured_frame_data = 64'd0;

            repeat (3) @(posedge clk);

            rst_n = 1;

            @(posedge clk);
        end
    endtask

    // -------------------------------------------------------------------------
    // Manchester waveform
    //
    // Logic 1 = 11110000
    // Logic 0 = 00001111
    //
    // 8 samples per Manchester bit.
    // -------------------------------------------------------------------------

    typedef bit queue_t[$];

    function automatic queue_t bit_wave(input bit v);

        begin

            if (v)
                bit_wave = '{1,1,1,1,0,0,0,0};
            else
                bit_wave = '{0,0,0,0,1,1,1,1};

        end

    endfunction

    // -------------------------------------------------------------------------
    // Build complete frame
    //
    // 12 idle samples are inserted BEFORE SOF.
    //
    // SOF waveform:
    //
    //       11110000
    //
    // -------------------------------------------------------------------------

    function automatic queue_t frame_wave(
        input byte payload[8],
        input integer corrupt_byte_parity
    );

        queue_t w;

        integer idx;
        integer i;
        integer j;

        byte b;
        bit p;
        bit bitval;

        queue_t bw;

        begin

            w = {};

            // -------------------------------------------------------------
            // IDLE BEFORE SOF
            // -------------------------------------------------------------

            for (i = 0; i < 12; i = i + 1)
                w.push_back(1'b0);

            // -------------------------------------------------------------
            // SOF
            //
            // Manchester encoded logic 1:
            // 11110000
            // -------------------------------------------------------------

            bw = bit_wave(1);

            for (j = 0; j < bw.size(); j = j + 1)
                w.push_back(bw[j]);

            // -------------------------------------------------------------
            // 8 bytes
            //
            // Each byte:
            //   8 data bits, LSB first
            //   1 odd parity bit
            // -------------------------------------------------------------

            for (idx = 0; idx < 8; idx = idx + 1) begin

                b = payload[idx];

                // Odd parity base
                p = 1'b1;

                for (i = 0; i < 8; i = i + 1) begin

                    bitval = b[i];

                    bw = bit_wave(bitval);

                    for (j = 0; j < bw.size(); j = j + 1)
                        w.push_back(bw[j]);

                    p = p ^ bitval;

                end

                // Corrupt selected byte's parity if requested
                if (corrupt_byte_parity == idx)
                    p = ~p;

                bw = bit_wave(p);

                for (j = 0; j < bw.size(); j = j + 1)
                    w.push_back(bw[j]);

            end

            frame_wave = w;

        end

    endfunction

    // -------------------------------------------------------------------------
    // Expected 64-bit frame_data
    // -------------------------------------------------------------------------

    function automatic [63:0] expect_val(input byte payload[8]);

        reg [63:0] v;

        integer i;

        begin

            v = 64'd0;

            for (i = 0; i < 8; i = i + 1)
                v[8*i +: 8] = payload[i];

            expect_val = v;

        end

    endfunction

    // -------------------------------------------------------------------------
    // Drive samples
    //
    // IMPORTANT:
    // Change input on NEGEDGE.
    // DUT samples it on POSITIVE EDGE.
    //
    // At the end, line is explicitly returned to 0 before the final
    // sampling edge so the EOF/silence detector starts from a known
    // idle level.
    // -------------------------------------------------------------------------

    task drive_samples(input queue_t w);

        integer i;

        begin

            for (i = 0; i < w.size(); i = i + 1) begin

                @(negedge clk);

                rx_filtered_bit = w[i];

            end

            // Return line to idle before final sampling edge
            @(negedge clk);
            rx_filtered_bit = 1'b0;

            // Give DUT one final sampling edge
            @(posedge clk);

        end

    endtask

    // -------------------------------------------------------------------------
    // Drive idle
    // -------------------------------------------------------------------------

    task drive_idle(input integer n);

        integer i;

        begin

            rx_filtered_bit = 1'b0;

            for (i = 0; i < n; i = i + 1)
                @(negedge clk);

            @(posedge clk);

        end

    endtask

    // =========================================================================
    // TEST 1
    // =========================================================================

    task test_clean_frame;

        byte payload[8];

        queue_t w;

        integer before_count;

        begin

            payload[0] = 8'h00;
            payload[1] = 8'h23;
            payload[2] = 8'h45;
            payload[3] = 8'h67;
            payload[4] = 8'h89;
            payload[5] = 8'hAB;
            payload[6] = 8'hCD;
            payload[7] = 8'hEF;

            $display("");
            $display("================================================");
            $display("TEST 1: CLEAN FRAME");
            $display("================================================");

            before_count = frame_valid_count;

            drive_idle(20);

            w = frame_wave(payload, -1);

            $display("Frame waveform length = %0d samples", w.size());
            $display("Expected frame_data   = %h",
                     expect_val(payload));

            drive_samples(w);

            drive_idle(20);

            if (frame_valid_count == before_count) begin

                $display("FAIL: clean frame never asserted frame_valid");
                errors = errors + 1;

            end
            else if (captured_frame_data !== expect_val(payload)) begin

                $display("FAIL: decoded frame = %h",
                         captured_frame_data);
                $display("      expected      = %h",
                         expect_val(payload));

                errors = errors + 1;

            end
            else begin

                $display("PASS: clean frame decoded correctly");
                $display("      frame_data = %h",
                         captured_frame_data);

            end

        end

    endtask

    // =========================================================================
    // TEST 2
    // =========================================================================

    task test_corrupted_parity;

        byte payload[8];

        queue_t w;

        integer before_count;

        begin

            payload[0] = 8'h11;
            payload[1] = 8'h22;
            payload[2] = 8'h33;
            payload[3] = 8'h44;
            payload[4] = 8'h55;
            payload[5] = 8'h66;
            payload[6] = 8'h77;
            payload[7] = 8'h88;

            $display("");
            $display("================================================");
            $display("TEST 2: CORRUPTED PARITY");
            $display("================================================");

            before_count = frame_valid_count;

            drive_idle(20);

            // Corrupt parity of byte 3
            w = frame_wave(payload, 3);

            drive_samples(w);

            drive_idle(20);

            if (frame_valid_count != before_count) begin

                $display("FAIL: corrupted-parity frame was accepted");

                errors = errors + 1;

            end
            else begin

                $display("PASS: corrupted-parity frame correctly dropped");

            end

        end

    endtask

    // =========================================================================
    // TEST 3
    // =========================================================================

    task test_manchester_violation;

        byte payload[8];

        queue_t w;

        integer before_count;
        integer i;

        begin

            payload[0] = 8'hAA;
            payload[1] = 8'h55;
            payload[2] = 8'hAA;
            payload[3] = 8'h55;
            payload[4] = 8'hAA;
            payload[5] = 8'h55;
            payload[6] = 8'hAA;
            payload[7] = 8'h55;

            $display("");
            $display("================================================");
            $display("TEST 3: MANCHESTER VIOLATION");
            $display("================================================");

            before_count = frame_valid_count;

            drive_idle(20);

            w = frame_wave(payload, -1);

            // Destroy one Manchester symbol
            // by forcing 8 samples to constant 0.
            for (i = 0; i < 8; i = i + 1)
                w[40+i] = 1'b0;

            drive_samples(w);

            drive_idle(20);

            if (frame_valid_count != before_count) begin

                $display("FAIL: Manchester violation was accepted");

                errors = errors + 1;

            end
            else begin

                $display("PASS: Manchester violation correctly dropped");

            end

        end

    endtask

    // =========================================================================
    // TEST 4
    // =========================================================================

    task test_short_eof;

        byte payload[8];

        queue_t w;

        integer before_count;
        integer i;

        begin

            payload[0] = 8'h01;
            payload[1] = 8'h02;
            payload[2] = 8'h03;
            payload[3] = 8'h04;
            payload[4] = 8'h05;
            payload[5] = 8'h06;
            payload[6] = 8'h07;
            payload[7] = 8'h08;

            $display("");
            $display("================================================");
            $display("TEST 4: EARLY EOF");
            $display("================================================");

            before_count = frame_valid_count;

            drive_idle(20);

            w = frame_wave(payload, -1);

            // Only transmit first 200 samples.
            // Then line becomes idle.
            for (i = 0; i <= 200; i = i + 1) begin

                @(negedge clk);

                rx_filtered_bit = w[i];

            end

            drive_idle(20);

            if (frame_valid_count != before_count) begin

                $display("FAIL: early-EOF frame was accepted");

                errors = errors + 1;

            end
            else begin

                $display("PASS: early-EOF frame correctly dropped");

            end

        end

    endtask

    // =========================================================================
    // TEST 5
    // =========================================================================

    task test_recovery_after_abort;

        byte payload[8];

        queue_t bad_frame;
        queue_t clean_frame;

        integer before_count;

        begin

            payload[0] = 8'h01;
            payload[1] = 8'h23;
            payload[2] = 8'h45;
            payload[3] = 8'h67;
            payload[4] = 8'h89;
            payload[5] = 8'hAB;
            payload[6] = 8'hCD;
            payload[7] = 8'hEF;

            $display("");
            $display("================================================");
            $display("TEST 5: RECOVERY AFTER ABORT");
            $display("================================================");

            before_count = frame_valid_count;

            // -------------------------------------------------------------
            // Small glitch
            // -------------------------------------------------------------

            drive_idle(20);

            @(negedge clk);
            rx_filtered_bit = 1;

            @(negedge clk);
            rx_filtered_bit = 1;

            @(negedge clk);
            rx_filtered_bit = 0;

            @(negedge clk);
            rx_filtered_bit = 0;

            @(negedge clk);
            rx_filtered_bit = 1;

            drive_idle(20);

            // -------------------------------------------------------------
            // Bad frame
            // -------------------------------------------------------------

            bad_frame = frame_wave(payload, 3);

            drive_samples(bad_frame);

            drive_idle(20);

            // -------------------------------------------------------------
            // Clean frame after bad frame
            // -------------------------------------------------------------

            clean_frame = frame_wave(payload, -1);

            drive_samples(clean_frame);

            drive_idle(20);

            if (frame_valid_count != before_count + 1) begin

                $display("FAIL: expected exactly one valid frame");
                $display("      new frame_valid events = %0d",
                         frame_valid_count - before_count);

                errors = errors + 1;

            end
            else if (captured_frame_data !== expect_val(payload)) begin

                $display("FAIL: recovered frame data = %h",
                         captured_frame_data);

                $display("      expected             = %h",
                         expect_val(payload));

                errors = errors + 1;

            end
            else begin

                $display("PASS: decoder recovered correctly");

            end

        end

    endtask

    // =========================================================================
    // TEST 6
    // =========================================================================

    task test_back_to_back;

        byte payload_a[8];
        byte payload_b[8];

        queue_t frame_a;
        queue_t frame_b;

        integer before_count;

        begin

            payload_a[0] = 8'hCA;
            payload_a[1] = 8'hFE;
            payload_a[2] = 8'hBA;
            payload_a[3] = 8'hBE;
            payload_a[4] = 8'h13;
            payload_a[5] = 8'h37;
            payload_a[6] = 8'h42;
            payload_a[7] = 8'h99;

            payload_b[0] = 8'h00;
            payload_b[1] = 8'hFF;
            payload_b[2] = 8'hA5;
            payload_b[3] = 8'h3C;
            payload_b[4] = 8'h01;
            payload_b[5] = 8'h80;
            payload_b[6] = 8'h7E;
            payload_b[7] = 8'h99;

            $display("");
            $display("================================================");
            $display("TEST 6: TWO CLEAN FRAMES");
            $display("================================================");

            before_count = frame_valid_count;

            drive_idle(20);

            // -------------------------------------------------------------
            // First frame
            // -------------------------------------------------------------

            frame_a = frame_wave(payload_a, -1);

            drive_samples(frame_a);

            drive_idle(20);

            if ((frame_valid_count != before_count + 1) ||
                (captured_frame_data !== expect_val(payload_a))) begin

                $display("FAIL: first frame incorrect");

                errors = errors + 1;

            end
            else begin

                $display("PASS: first frame correct");

            end

            // -------------------------------------------------------------
            // Second frame
            // -------------------------------------------------------------

            frame_b = frame_wave(payload_b, -1);

            drive_samples(frame_b);

            drive_idle(20);

            if ((frame_valid_count != before_count + 2) ||
                (captured_frame_data !== expect_val(payload_b))) begin

                $display("FAIL: second frame incorrect");

                errors = errors + 1;

            end
            else begin

                $display("PASS: second frame correct");

            end

        end

    endtask

    // =========================================================================
    // MAIN
    // =========================================================================

    initial begin

        errors = 0;

        reset_dut();
        test_clean_frame();

        reset_dut();
        test_corrupted_parity();

        reset_dut();
        test_manchester_violation();

        reset_dut();
        test_short_eof();

        reset_dut();
        test_recovery_after_abort();

        reset_dut();
        test_back_to_back();

        $display("");
        $display("================================================");
        $display("FINAL RESULT");
        $display("================================================");

        if (errors == 0)
            $display("*** tb_dbb_decoder: ALL 6 CASES PASSED ***");
        else
            $display("*** tb_dbb_decoder: %0d FAILURE(S) ***", errors);

        $finish;

    end

endmodule
