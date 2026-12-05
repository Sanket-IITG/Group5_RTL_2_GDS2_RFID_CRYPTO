// =============================================================================
// tb_crypto_rfid_top_mode0.sv
// Integration testbench: Mode 0 (Live) -- the full chain, exercised for real:
// a raw waveform driven onto the rfid_rx_bit PIN at genuine ~50 MHz core-clock
// timing (472 clock cycles per Manchester bit, matching the actual
// dbb_oversampler's div_cnt=59 * 8-samples-per-bit), through the real
// oversampler -> decoder -> cipher chain, read back via APB.
//
// Test payloads are deliberately chosen so the expected result is still one
// of the 4 PUBLISHED PRESENT-80 test vectors (all-zero-byte and all-FF-byte
// payloads are invariant to the frame_data byte-ordering convention, so
// there's no need to separately re-derive/guess which byte lands in which
// bit position -- the known vector's ciphertext is the answer regardless):
//   - payload = 8x 0x00, key = 0                     -> 5579c1387b228445
//   - payload = 8x 0xFF, key = 0                     -> a112ffc72f68417b
//   - payload = 8x 0x00, key = FF..FF (80 bits)       -> e72c46c0f5945049
//
// NOTE ON RUNTIME: each frame takes on the order of 35,000-40,000 core clock
// cycles to simulate (idle + SOF + 64 payload bits + 8 parity bits + idle, at
// 472 cycles/bit) -- this is normal and expected for a full-chain integration
// test; it is why the DECODER and OVERSAMPLER get their own much faster
// standalone unit tests, and this integration test is reserved for
// confirming the pieces genuinely work together end-to-end.
//
// Run:
//   xrun -sv -access +rwc \
//        ../rtl/crypto_rfid_subsystem_FINAL_v2.v \
//        tb_crypto_rfid_top_mode0.sv -top tb_crypto_rfid_top_mode0
// =============================================================================
`timescale 1ns / 1ps

module tb_crypto_rfid_top_mode0;

    localparam ADDR_CTRL       = 32'h00;
    localparam ADDR_STATUS     = 32'h04;
    localparam ADDR_KEY_0      = 32'h08;
    localparam ADDR_KEY_1      = 32'h0C;
    localparam ADDR_KEY_2      = 32'h10;
    localparam ADDR_DATA_OUT_0 = 32'h5C;  // updated: v3 address map
    localparam ADDR_DATA_OUT_1 = 32'h60;  // updated: v3 address map

    localparam int CLKS_PER_HALF_BIT = 236; // 472 total per bit, matching div_cnt=59 * 8 samples/bit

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
    always #10 clk = ~clk;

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

    task automatic reset_dut();
        rst_n = 0;
        psel = 0; penable = 0; pwrite = 0; paddr = 0; pwdata = 0;
        rfid_rx_bit = 0;
        repeat (3) @(posedge clk);
        rst_n = 1;
        @(posedge clk);
    endtask

    task automatic write_key(input [79:0] key);
        apb_write(ADDR_KEY_0, key[31:0]);
        apb_write(ADDR_KEY_1, key[63:32]);
        apb_write(ADDR_KEY_2, {16'd0, key[79:64]});
    endtask

    // ---- Raw waveform drive (real core-clock timing) ----
    task automatic drive_raw_bit(bit v);
        if (v) begin
            rfid_rx_bit = 1; repeat (CLKS_PER_HALF_BIT) @(posedge clk);
            rfid_rx_bit = 0; repeat (CLKS_PER_HALF_BIT) @(posedge clk);
        end else begin
            rfid_rx_bit = 0; repeat (CLKS_PER_HALF_BIT) @(posedge clk);
            rfid_rx_bit = 1; repeat (CLKS_PER_HALF_BIT) @(posedge clk);
        end
    endtask

    task automatic drive_raw_idle(int n_bit_periods);
        rfid_rx_bit = 0;
        repeat (n_bit_periods * 2 * CLKS_PER_HALF_BIT) @(posedge clk);
    endtask

    // payload: 8 bytes, all identical value (0x00 or 0xFF) -- order-invariant
    // by construction, so byte framing convention doesn't need to be modeled.
    task automatic drive_frame_uniform_byte(byte val);
        bit p;
        drive_raw_idle(3);
        drive_raw_bit(1); // SOF
        for (int byte_idx = 0; byte_idx < 8; byte_idx++) begin
            p = 1;
            for (int i = 0; i < 8; i++) begin
                drive_raw_bit(val[i]);
                p = p ^ val[i];
            end
            drive_raw_bit(p);
        end
        drive_raw_idle(3);
    endtask

    task automatic poll_status_done(output logic [31:0] status_val, input int max_polls = 500);
        int n;
        n = 0;
        status_val = 32'd0;
        forever begin
            apb_read(ADDR_STATUS, status_val);
            if (status_val[0] == 1'b1) return; // DONE bit (crypto complete)
            n++;
            if (n > max_polls) begin
                $display("FAIL: STATUS_REG DONE bit never set after %0d polls", max_polls);
                errors++;
                return;
            end
            repeat (50) @(posedge clk); // don't hammer APB every single cycle while waiting
        end
    endtask

    task automatic run_uniform_byte_vector(input byte val, input [79:0] key,
                                            input [63:0] expected_ct, input string label);
        logic [31:0] status_val, ct_lo, ct_hi;
        logic [63:0] ct;
        begin
            apb_write(ADDR_CTRL, 32'd0); // Mode 0: Live
            write_key(key);
            drive_frame_uniform_byte(val);

            poll_status_done(status_val);

            apb_read(ADDR_DATA_OUT_0, ct_lo);
            apb_read(ADDR_DATA_OUT_1, ct_hi);
            ct = {ct_hi, ct_lo};

            if (ct !== expected_ct) begin
                $display("FAIL [%s]: ciphertext=%h expected=%h", label, ct, expected_ct);
                errors++;
            end else begin
                $display("PASS [%s]: full chain (raw RF -> oversampler -> decoder -> cipher -> APB) produced %h",
                          label, ct);
            end
        end
    endtask

    initial begin
        $display("=== tb_crypto_rfid_top_mode0: full chain, real raw-waveform timing ===");
        $display("(each vector takes ~35-40k clock cycles to simulate -- this is expected)");
        reset_dut();

        run_uniform_byte_vector(8'h00, 80'h00000000000000000000,
                                 64'h5579c1387b228445, "payload=0x00x8 key=0");

        run_uniform_byte_vector(8'hFF, 80'h00000000000000000000,
                                 64'ha112ffc72f68417b, "payload=0xFFx8 key=0");

        run_uniform_byte_vector(8'h00, 80'hFFFFFFFFFFFFFFFFFFFF,
                                 64'he72c46c0f5945049, "payload=0x00x8 key=FF..FF");

        if (errors == 0)
            $display("*** tb_crypto_rfid_top_mode0: ALL CASES PASSED ***");
        else
            $display("*** tb_crypto_rfid_top_mode0: %0d FAILURE(S) ***", errors);

        $finish;
    end

endmodule
