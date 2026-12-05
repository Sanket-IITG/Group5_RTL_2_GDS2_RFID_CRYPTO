// =============================================================================
// tb_mode1_group_c.sv
// GROUP C -- APB write robustness
//
//   C0    Encoder self-check.
//   C1    (spec) 8xFF written in REVERSE order (DATA_17 .. DATA_0), then
//         DATA_17 written again to re-trigger on the fully loaded register.
//         Expect DATA_READY and frame_data = FFFF_FFFF_FFFF_FFFF.
//   C1REF (added) Forward-order load of a non-uniform payload
//         (0x0123456789ABCDEF) -- validates the TB encoder on arbitrary data
//         and is the reference for C1B.
//   C1B   (added) The same non-uniform payload written in reverse order.
//         WHY: for 8xFF every one of the 18 words is 32'h0F0F0F0F, so C1 would
//         also pass if writes landed in the wrong slice or were order-
//         dependent.  Only distinct per-word contents can expose that.
//   C2    (spec) After reset, only DATA_0 = F0F0F0F0 and DATA_17 = 0FF0F0F0
//         (trigger) written.  Expect no DATA_READY within 40,000 clocks,
//         decoder back in IDLE, register drained (no hang).
//   C2REC (added) Recovery after C2 without reset: a valid 8xFF frame must
//         decode -- "predictable degradation, not a hang" checked end-to-end.
//   C3    (spec) Mode 1 writes DATA_0 = DEADBEEF / DATA_1 = CAFEBABE, then
//         Mode 2 with KEY = 0, DATA_0 = 0, DATA_1 = 0 -> ciphertext must be
//         5579c1387b228445.
//   C3WB  (added, FINDING) The C3 black-box check cannot detect contamination:
//         the Mode 2 DATA_0/DATA_1 writes overwrite data_in_0/exec_data_reg
//         regardless.  This probes data_in_0 / exec_data_reg directly right
//         after the Mode 1 writes.
//   C3B   (added, FINDING) Black-box variant that CAN see a leak: after the
//         Mode 1 writes, go to Mode 2 and write only DATA_1 = 0.  With
//         isolation, PT = {0, data_in_0 reset value 0}; with a leak,
//         PT = 0x00000000_DEADBEEF.  A reference run with that PT is used to
//         identify the leak exactly.
//
//   C3WB / C3B report "FINDING" lines and do NOT increment `errors` unless
//   STRICT_C3 = 1 -- whether the Mode 2 staging register must be isolated from
//   Mode 1 writes is a spec decision, not something the prompt fixes.
//
// Run:
//   xrun -sv -access +rwc crypto_rfid_subsystem_FINAL_v3.v \
//        tb_mode1_group_c.sv -top tb_mode1_group_c
// =============================================================================
`timescale 1ns / 1ps

module tb_mode1_group_c;
    // =========================================================================
    // Address map (v3).  Outputs are at 0x5C / 0x60 -- NOT 0x1C / 0x20, which
    // are now loopback data registers (ADDR_DATA_2 / ADDR_DATA_3).
    // =========================================================================
    localparam ADDR_CTRL       = 32'h00;
    localparam ADDR_STATUS     = 32'h04;
    localparam ADDR_KEY_0      = 32'h08;
    localparam ADDR_KEY_1      = 32'h0C;
    localparam ADDR_KEY_2      = 32'h10;
    localparam ADDR_DATA_0     = 32'h14;  // Mode 2 PT[31:0]  / Mode 1 loopback_shift[31:0]
    localparam ADDR_DATA_1     = 32'h18;  // Mode 2 PT[63:32] (triggers cipher) / Mode 1 loopback_shift[63:32]
    localparam ADDR_DATA_17    = 32'h58;  // Mode 1 loopback_shift[575:544] -- fires mode1_trigger
    localparam ADDR_DATA_OUT_0 = 32'h5C;
    localparam ADDR_DATA_OUT_1 = 32'h60;

    localparam STATUS_DONE_BIT       = 0;
    localparam STATUS_DATA_READY_BIT = 1;
    localparam STATUS_BUSY_BIT       = 2;

    // =========================================================================
    // Timing constants
    //   One sample_tick = 59 clocks.  Full shift-out = 576 * 59 = 33,984 clocks.
    //
    //   NEG_WINDOW: how long a negative test ("DATA_READY must NOT assert")
    //   observes after the trigger.  The prompt's minimum is shift-out + 600 =
    //   34,584 clocks, but the measured trigger->frame_valid latency of a VALID
    //   frame is ~34,500-34,800 clocks (it depends on the tick phase at trigger
    //   and on the level of the final symbol, because the EOF watchdog needs
    //   >8 quiet ticks after the last edge).  A 34,584-clock window can
    //   therefore end BEFORE a (spurious) frame_valid would have fired, which
    //   would make a negative test pass vacuously.  40,000 gives >5,000 clocks
    //   of margin over the worst observed valid-frame latency.
    // =========================================================================
    localparam int CLKS_PER_TICK = 59;
    localparam int N_SAMPLES     = 576;
    localparam int SHIFTOUT_CLKS = N_SAMPLES * CLKS_PER_TICK;   // 33,984
    localparam int SPEC_NEG_MIN  = SHIFTOUT_CLKS + 600;         // 34,584
    localparam int NEG_WINDOW    = 40000;                       // >= SPEC_NEG_MIN
    localparam int POS_TIMEOUT   = 50000;                       // DATA_READY timeout

    // Reference stream for 8x 0x00 -- the Python-verified APB words from the
    // spec, packed {DATA_17, ..., DATA_0}.  Used only to self-check encode_frame().
    localparam logic [575:0] REF_STREAM_00 = {
        32'h0FF0F0F0, 32'hF0F0F0F0, 32'hF00FF0F0, 32'hF0F0F0F0, 32'hF0F00FF0, 32'hF0F0F0F0,
        32'hF0F0F00F, 32'hF0F0F0F0, 32'hF0F0F0F0, 32'h0FF0F0F0, 32'hF0F0F0F0, 32'hF00FF0F0,
        32'hF0F0F0F0, 32'hF0F00FF0, 32'hF0F0F0F0, 32'hF0F0F00F, 32'hF0F0F0F0, 32'hF0F0F0F0 };

    // =========================================================================
    // DUT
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
    always #10 clk = ~clk; // 50 MHz

    // =========================================================================
    // APB driver tasks -- identical to the existing integration testbenches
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

    task automatic reset_dut();
        rst_n = 0;
        psel = 0; penable = 0; pwrite = 0; paddr = 0; pwdata = 0;
        rfid_rx_bit = 0;
        repeat (3) @(posedge clk);
        rst_n = 1;
        @(posedge clk);
    endtask

    // =========================================================================
    // White-box monitors (read-only hierarchical probes).
    // They run on posedge and read PRE-edge values, i.e. exactly the values the
    // DUT's own always blocks act on at that edge.  They never drive anything.
    //   - fv_count      : dbb_frame_valid pulses (catches a pulse even if a
    //                     STATUS read cleared the sticky bit)
    //   - commit_count  : bytes committed into frame_data (parity OK)
    //   - relock_count  : IDLE -> RX_PAYLOAD transitions via the SOF-hunt path
    //                     (i.e. NOT via mode1_trigger)
    //   - last_exit_*   : why the decoder last left RX_PAYLOAD
    //   - cstart_count / busy_cycles : any cipher activity at all
    // =========================================================================
    longint unsigned cyc           = 0;
    longint unsigned last_trig_cyc = 0;
    longint unsigned last_fv_cyc   = 0;
    logic [63:0]     last_fv_data  = '0;
    int    fv_count     = 0;
    int    trig_count   = 0;
    int    commit_count = 0;
    int    relock_count = 0;
    int    abort_count  = 0;
    int    cstart_count = 0;
    int    busy_cycles  = 0;
    string last_exit_reason = "none";
    int    last_exit_byte   = -1;
    int    last_exit_bit    = -1;

    logic m_samp, m_viol, m_par, m_eof;

    always @(posedge clk) begin
        cyc <= cyc + 1;
        if (dut.rst_n_sync) begin
            if (dut.mode1_trigger)   begin trig_count++; last_trig_cyc = cyc; end
            if (dut.dbb_frame_valid) begin fv_count++; last_fv_cyc = cyc; last_fv_data = dut.dbb_frame_data; end
            if (dut.cipher_start)    cstart_count++;
            if (dut.crypto_busy)     busy_cycles++;

            if (dut.decoder_inst.sample_tick && !dut.decoder_inst.mode1_trigger) begin
                // SOF-hunt lock (IDLE branch of dbb_decoder)
                if (dut.decoder_inst.state == 2'd0 && dut.decoder_inst.enable &&
                    dut.decoder_inst.rx_edge && !dut.decoder_inst.rx_filtered_bit &&
                    dut.decoder_inst.armed)
                    relock_count++;

                // RX_PAYLOAD exits (mirrors the RX_PAYLOAD branch)
                if (dut.decoder_inst.state == 2'd1) begin
                    m_samp = (dut.decoder_inst.phase_cnt == 3'd6) &&
                             dut.decoder_inst.still_expecting_bits &&
                             !dut.decoder_inst.skip_first_check;
                    m_viol = m_samp && (dut.decoder_inst.first_half == dut.decoder_inst.rx_filtered_bit);
                    m_par  = m_samp && !m_viol && (dut.decoder_inst.bit_idx >= 4'd8) &&
                             (dut.decoder_inst.decoded_bit != dut.decoder_inst.parity_calc);
                    m_eof  = (dut.decoder_inst.silence_cnt > 4'd8);

                    if (m_samp && !m_viol && (dut.decoder_inst.bit_idx >= 4'd8) &&
                        (dut.decoder_inst.decoded_bit == dut.decoder_inst.parity_calc))
                        commit_count++;

                    if (m_viol || m_par || m_eof) begin
                        last_exit_byte = dut.decoder_inst.byte_cnt;
                        last_exit_bit  = dut.decoder_inst.bit_idx;
                        if (m_viol)                                last_exit_reason = "MANCHESTER_VIOLATION";
                        else if (m_par)                            last_exit_reason = "PARITY_ERROR";
                        else if (dut.decoder_inst.byte_cnt == 7'd8) last_exit_reason = "EOF_FRAME_OK";
                        else                                       last_exit_reason = "EOF_INCOMPLETE";
                        if (!(m_eof && dut.decoder_inst.byte_cnt == 7'd8)) abort_count++;
                    end
                end
            end
        end
    end

    // =========================================================================
    // Manchester stream encoder (OSR = 8, LSB-first, odd parity per byte)
    //   Logic 1 -> samples [1,1,1,1,0,0,0,0] -> packed LSB-first = 8'h0F
    //   Logic 0 -> samples [0,0,0,0,1,1,1,1] -> packed LSB-first = 8'hF0
    //   Symbol slot for byte b, bit i = b*9 + i   (i = 8 is the parity bit)
    //   Sample k of the stream = bit k of the 576-bit vector = bit k%32 of
    //   ADDR_DATA_(k/32).  payload[7:0] is the FIRST byte on air, and the
    //   decoder's shift ({current_byte, frame_data[63:8]}) puts it back in
    //   frame_data[7:0], so frame_data == payload for a clean frame.
    // =========================================================================
    function automatic logic [7:0] manch_sym(input logic v);
        return v ? 8'h0F : 8'hF0;
    endfunction

    function automatic int slot_of(input int byte_i, input int bit_i);
        return byte_i * 9 + bit_i;
    endfunction

    function automatic logic [575:0] encode_frame(input logic [63:0] payload);
        logic [575:0] s;
        logic         p;
        s = '0;
        for (int b = 0; b < 8; b++) begin
            p = 1'b1;
            for (int i = 0; i < 8; i++) begin
                s[slot_of(b, i)*8 +: 8] = manch_sym(payload[b*8 + i]);
                p = p ^ payload[b*8 + i];
            end
            s[slot_of(b, 8)*8 +: 8] = manch_sym(p);
        end
        return s;
    endfunction

    // =========================================================================
    // Helpers
    // =========================================================================
    task automatic check(input string label, input bit ok, input string detail);
        if (ok) $display("PASS [%s]: %s", label, detail);
        else begin
            $display("FAIL [%s]: %s", label, detail);
            errors++;
        end
    endtask

    // Forward load: DATA_0 .. DATA_17 in order; the DATA_17 write fires the
    // trigger.  Returns once the trigger pulse has actually been seen, so that
    // last_trig_cyc is valid for wait_after_trigger().
    task automatic load_stream_fwd(input logic [575:0] s);
        int base, n;
        base = trig_count;
        for (int i = 0; i < 18; i++)
            apb_write(ADDR_DATA_0 + i*4, s[i*32 +: 32]);
        n = 0;
        while (trig_count == base && n < 10) begin @(posedge clk); n++; end
        if (trig_count == base)
            $display("WARN: mode1_trigger not observed after DATA_17 write (is CTRL_REG = 1?)");
    endtask

    task automatic wait_after_trigger(input int n_clks);
        while (cyc < last_trig_cyc + n_clks) @(posedge clk);
    endtask

    // Clock-counted wait (no APB traffic, so the sticky STATUS bits are not
    // disturbed) until a new frame_valid pulse is seen or max_clks elapse.
    task automatic wait_frame_valid(input int base, input int max_clks,
                                    output bit seen, output int waited);
        waited = 0;
        while (fv_count == base && waited < max_clks) begin
            @(posedge clk);
            waited++;
        end
        seen = (fv_count != base);
        repeat (5) @(posedge clk); // let status_data_ready settle
    endtask

    task automatic read_status(output logic [31:0] st);
        apb_read(ADDR_STATUS, st);
    endtask

    task automatic clear_status();
        logic [31:0] dummy;
        apb_read(ADDR_STATUS, dummy);
    endtask

    task automatic read_result(output logic [63:0] r);
        logic [31:0] lo, hi;
        apb_read(ADDR_DATA_OUT_0, lo);
        apb_read(ADDR_DATA_OUT_1, hi);
        r = {hi, lo};
    endtask

    function automatic string dec_state_name();
        return (dut.decoder_inst.state == 2'd0) ? "IDLE" :
               (dut.decoder_inst.state == 2'd1) ? "RX_PAYLOAD" : "ILLEGAL";
    endfunction

    task automatic show_decoder(input string label);
        $display("INFO [%s]: decoder state=%s byte_cnt=%0d bit_idx=%0d phase_cnt=%0d silence_cnt=%0d frame_data=%h",
                 label, dec_state_name(), dut.decoder_inst.byte_cnt, dut.decoder_inst.bit_idx,
                 dut.decoder_inst.phase_cnt, dut.decoder_inst.silence_cnt, dut.dbb_frame_data);
    endtask

    // Sanity: the TB encoder must reproduce the spec's Python-verified words.
    task automatic encoder_self_check();
        logic [575:0] s;
        s = encode_frame(64'h0000000000000000);
        check("ENC-00", s === REF_STREAM_00,
              (s === REF_STREAM_00) ? "encode_frame(8x00) matches the 18 Python-verified APB words"
                                    : "encode_frame(8x00) does NOT match the spec's APB words -- TB encoder is wrong");
        s = encode_frame(64'hFFFFFFFFFFFFFFFF);
        check("ENC-FF", s === {18{32'h0F0F0F0F}},
              (s === {18{32'h0F0F0F0F}}) ? "encode_frame(8xFF) = 18 x 32'h0F0F0F0F as specified"
                                         : "encode_frame(8xFF) is not 18 x 32'h0F0F0F0F -- TB encoder is wrong");
    endtask

    task automatic print_summary(input string tb_name);
        $display("\n=================================================");
        if (errors == 0) $display("*** %s: ALL CHECKS PASSED ***", tb_name);
        else             $display("*** %s: %0d FAILURE(S) ***", tb_name, errors);
        $display("=================================================");
    endtask

    localparam bit          STRICT_C3 = 1'b0;   // 1 = count C3WB/C3B findings as failures
    localparam logic [63:0] PAY_DIST  = 64'h0123456789ABCDEF;
    localparam logic [63:0] CT_K0_P0  = 64'h5579c1387b228445; // PRESENT-80(key=0, pt=0)

    // Reverse-order load per the C1 procedure: DATA_17 (fires a trigger on a
    // partially loaded register), DATA_16 .. DATA_0, then DATA_17 again.
    task automatic load_stream_rev_retrigger(input logic [575:0] s);
        int base, n;
        for (int i = 17; i >= 0; i--)
            apb_write(ADDR_DATA_0 + i*4, s[i*32 +: 32]);
        base = trig_count;
        apb_write(ADDR_DATA_17, s[17*32 +: 32]);             // clean re-trigger
        n = 0;
        while (trig_count == base && n < 10) begin @(posedge clk); n++; end
    endtask

    task automatic poll_status_done(output logic [31:0] st, input int max_polls = 200);
        int  n;
        bit  done;
        n = 0; done = 0; st = 32'd0;
        while (!done && n <= max_polls) begin
            apb_read(ADDR_STATUS, st);
            if (st[STATUS_DONE_BIT] == 1'b1) done = 1;
            n++;
        end
        if (!done) begin
            $display("FAIL: STATUS_REG DONE bit never set after %0d polls", max_polls);
            errors++;
        end
    endtask

    task automatic mode2_run(input logic [31:0] d0, input bit write_d0, input logic [31:0] d1,
                             output logic [63:0] ct);
        logic [31:0] st;
        apb_write(ADDR_CTRL, 32'd2);
        apb_write(ADDR_KEY_0, 32'h0);
        apb_write(ADDR_KEY_1, 32'h0);
        apb_write(ADDR_KEY_2, 32'h0);
        if (write_d0) apb_write(ADDR_DATA_0, d0);
        apb_write(ADDR_DATA_1, d1);                 // triggers the cipher
        poll_status_done(st);
        read_result(ct);
        clear_status();
    endtask

    int findings = 0;

    task automatic finding(input string label, input bit ok,
                           input string pass_detail, input string finding_detail);
        if (ok) $display("PASS [%s]: %s", label, pass_detail);
        else begin
            findings++;
            if (STRICT_C3) begin
                $display("FAIL [%s]: %s", label, finding_detail);
                errors++;
            end else
                $display("FINDING [%s]: %s (not counted; set STRICT_C3=1 to make this a failure)",
                         label, finding_detail);
        end
    endtask

    initial begin
        logic [31:0] st;
        logic [63:0] fd, ct, ct_leak_ref;
        bit  seen;
        int  waited, fv0, tr0, rl0;

        $display("=== tb_mode1_group_c: APB write robustness ===");
        reset_dut();
        apb_write(ADDR_CTRL, 32'd1);

        $display("\n--- C0: encoder self-check ---");
        encoder_self_check();

        // ------------------------------------------------------------------
        // C1 -- reverse-order 8xFF (spec)
        // ------------------------------------------------------------------
        $display("\n--- C1: 8xFF written DATA_17..DATA_0, then DATA_17 re-trigger ---");
        reset_dut();                                   // frame_data = 0, so FF..FF is meaningful
        apb_write(ADDR_CTRL, 32'd1);
        fv0 = fv_count; tr0 = trig_count;
        load_stream_rev_retrigger(encode_frame(64'hFFFFFFFFFFFFFFFF));
        wait_frame_valid(fv0, POS_TIMEOUT, seen, waited);
        read_status(st);
        read_result(fd);
        check("C1", st[STATUS_DATA_READY_BIT] === 1'b1,
              $sformatf("DATA_READY set after clean re-trigger (STATUS=%h, waited %0d clocks)", st, waited));
        check("C1", fd === 64'hFFFFFFFFFFFFFFFF,
              $sformatf("frame_data=%h expected=ffffffffffffffff", fd));
        $display("INFO [C1]: mode1_trigger pulses=%0d (expect 2), frame_valid pulses=%0d",
                 trig_count - tr0, fv_count - fv0);

        // ------------------------------------------------------------------
        // C1REF -- forward-order non-uniform payload (reference)
        // ------------------------------------------------------------------
        $display("\n--- C1REF: forward-order load of %h ---", PAY_DIST);
        reset_dut();
        apb_write(ADDR_CTRL, 32'd1);
        fv0 = fv_count;
        load_stream_fwd(encode_frame(PAY_DIST));
        wait_frame_valid(fv0, POS_TIMEOUT, seen, waited);
        read_status(st);
        read_result(fd);
        check("C1REF", st[STATUS_DATA_READY_BIT] === 1'b1 && fd === PAY_DIST,
              $sformatf("DATA_READY=%0b frame_data=%h expected=%h",
                        st[STATUS_DATA_READY_BIT], fd, PAY_DIST));

        // ------------------------------------------------------------------
        // C1B -- reverse-order non-uniform payload
        // ------------------------------------------------------------------
        $display("\n--- C1B: reverse-order load of %h (18 distinct words) ---", PAY_DIST);
        reset_dut();
        apb_write(ADDR_CTRL, 32'd1);
        fv0 = fv_count;
        load_stream_rev_retrigger(encode_frame(PAY_DIST));
        wait_frame_valid(fv0, POS_TIMEOUT, seen, waited);
        read_status(st);
        read_result(fd);
        check("C1B", st[STATUS_DATA_READY_BIT] === 1'b1,
              $sformatf("DATA_READY set (STATUS=%h)", st));
        check("C1B", fd === PAY_DIST,
              $sformatf("frame_data=%h expected=%h (no write-order / slice-address dependency)", fd, PAY_DIST));

        // ------------------------------------------------------------------
        // C2 -- partial load: only DATA_0 and DATA_17
        // ------------------------------------------------------------------
        $display("\n--- C2: only DATA_0=F0F0F0F0 and DATA_17=0FF0F0F0 written after reset ---");
        reset_dut();                                   // loopback_shift = 0
        apb_write(ADDR_CTRL, 32'd1);                   // required: DATA_17 only triggers in Mode 1
        fv0 = fv_count; rl0 = relock_count;
        apb_write(ADDR_DATA_0,  32'hF0F0F0F0);
        apb_write(ADDR_DATA_17, 32'h0FF0F0F0);         // trigger
        repeat (40000) @(posedge clk);
        read_status(st);
        check("C2", st[STATUS_DATA_READY_BIT] === 1'b0,
              $sformatf("DATA_READY must not assert for a mostly-silent stream (STATUS=%h)", st));
        check("C2", fv_count == fv0,
              $sformatf("no frame_valid pulse (saw %0d)", fv_count - fv0));
        check("C2", dut.decoder_inst.state == 2'd0,
              $sformatf("decoder returned to IDLE -- not hung (state=%s)", dec_state_name()));
        check("C2", dut.loopback_shift == '0,
              $sformatf("loopback register fully drained (%0d ones left)", $countones(dut.loopback_shift)));
        $display("INFO [C2]: SOF-path relocks during run=%0d, last exit=%s (byte_cnt=%0d bit_idx=%0d)",
                 relock_count - rl0, last_exit_reason, last_exit_byte, last_exit_bit);

        // ------------------------------------------------------------------
        // C2REC -- recovery without reset
        // ------------------------------------------------------------------
        $display("\n--- C2REC: valid 8xFF frame immediately after C2, no reset ---");
        fv0 = fv_count;
        load_stream_fwd(encode_frame(64'hFFFFFFFFFFFFFFFF));
        wait_frame_valid(fv0, POS_TIMEOUT, seen, waited);
        read_status(st);
        read_result(fd);
        check("C2REC", st[STATUS_DATA_READY_BIT] === 1'b1 && fd === 64'hFFFFFFFFFFFFFFFF,
              $sformatf("DATA_READY=%0b frame_data=%h expected=ffffffffffffffff",
                        st[STATUS_DATA_READY_BIT], fd));

        // ------------------------------------------------------------------
        // C3 -- write isolation (spec procedure)
        // ------------------------------------------------------------------
        $display("\n--- C3: Mode 1 DATA_0/DATA_1 writes, then Mode 2 KEY=0 PT=0 ---");
        reset_dut();
        apb_write(ADDR_CTRL, 32'd1);
        apb_write(ADDR_DATA_0, 32'hDEADBEEF);
        apb_write(ADDR_DATA_1, 32'hCAFEBABE);

        // C3WB: direct probe right after the Mode 1 writes
        $display("INFO [C3WB]: after Mode 1 writes: data_in_0=%h exec_data_reg=%h",
                 dut.data_in_0, dut.exec_data_reg);
        finding("C3WB", dut.exec_data_reg === 64'h0,
                "exec_data_reg untouched by Mode 1 DATA_0/DATA_1 writes",
                $sformatf("Mode 1 DATA_0/DATA_1 writes modified exec_data_reg: %h (reset value 0)",
                          dut.exec_data_reg));
        finding("C3WB", dut.data_in_0 === 32'h0,
                "data_in_0 (Mode 2 PT[31:0] staging) untouched by Mode 1 DATA_0 write",
                $sformatf("Mode 1 DATA_0 write modified data_in_0 (Mode 2 PT[31:0] staging): %h (reset value 0)",
                          dut.data_in_0));

        mode2_run(32'h0, 1'b1, 32'h0, ct);
        check("C3", ct === CT_K0_P0,
              $sformatf("ciphertext=%h expected=%h (PRESENT-80 key=0 pt=0)", ct, CT_K0_P0));

        // ------------------------------------------------------------------
        // C3B -- black-box leak detector
        // ------------------------------------------------------------------
        $display("\n--- C3B: Mode 1 writes, then Mode 2 writes ONLY DATA_1=0 ---");
        reset_dut();
        mode2_run(32'hDEADBEEF, 1'b1, 32'h0, ct_leak_ref);  // reference: PT = 00000000_DEADBEEF
        reset_dut();                                         // data_in_0 back to 0
        apb_write(ADDR_CTRL, 32'd1);
        apb_write(ADDR_DATA_0, 32'hDEADBEEF);
        apb_write(ADDR_DATA_1, 32'hCAFEBABE);
        mode2_run(32'h0, 1'b0, 32'h0, ct);
        $display("INFO [C3B]: ciphertext=%h | isolated expectation %h | CT(pt=00000000_DEADBEEF)=%h",
                 ct, CT_K0_P0, ct_leak_ref);
        finding("C3B", ct === CT_K0_P0,
                "Mode 2 plaintext isolated from Mode 1 writes (PT = 0)",
                (ct === ct_leak_ref) ?
                  "Mode 1 DATA_0 write leaked into the Mode 2 plaintext staging register: cipher ran with PT=00000000_DEADBEEF" :
                  $sformatf("ciphertext %h matches neither the isolated nor the leaked prediction", ct));

        if (findings != 0)
            $display("\nNOTE: %0d FINDING(s) reported (C3WB/C3B) -- not counted as failures (STRICT_C3=0).", findings);
        print_summary("tb_mode1_group_c");
        $finish;
    end

endmodule

