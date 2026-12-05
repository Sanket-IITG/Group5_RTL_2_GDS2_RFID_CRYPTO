// =============================================================================
// tb_mode1_group_a.sv
// GROUP A -- Mode 1 abort and re-lock behaviour
//
//   A0   Encoder self-check (TB infrastructure; encode_frame() must reproduce
//        the spec's Python-verified APB words for 8x00 and 8xFF).
//   AREF Positive control: a valid frame (payload 0x0123456789ABCDEF) decodes,
//        and the measured trigger->frame_valid latency lies inside NEG_WINDOW.
//        This (i) proves the negative tests below observe long enough to
//        catch a frame if one were produced, and (ii) leaves a known SENTINEL
//        value in frame_data so "frame_data not updated" is a real check.
//   A1   Mid-stream parity abort (byte 0 parity symbol inverted): no
//        DATA_READY, frame_data unchanged, no spurious SOF-path re-lock, and
//        the abort really is a PARITY_ERROR at byte 0.
//   A2   Manchester violation (byte 3, bit 4 forced to 8 x HIGH): no
//        DATA_READY, and the abort really is a MANCHESTER_VIOLATION at
//        byte 3 / bit 4.  Byte 3 is chosen as 0x5A so that bit 3 is a Logic 1
//        (ends LOW): the forced-HIGH symbol then starts with a rising edge and
//        the phase_cnt==6 violation check is what drops the frame.
//   A2B  Same violation, but byte 3 = 0x44 (bit 3 = Logic 0, ends HIGH), so the
//        line is HIGH for 12 samples.  Hard check: no DATA_READY.  Info only:
//        which mechanism dropped it (expected: EOF watchdog fires at
//        silence_cnt = 9, one tick BEFORE the phase_cnt==6 violation check).
//
// Checkers print PASS/FAIL and increment `errors`; INFO lines are not checks.
// White-box checks use read-only hierarchical probes of dut.decoder_inst.
//
// Run:
//   xrun -sv -access +rwc crypto_rfid_subsystem_FINAL_v3.v \
//        tb_mode1_group_a.sv -top tb_mode1_group_a
// =============================================================================
`timescale 1ns / 1ps

module tb_mode1_group_a;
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

    localparam logic [63:0] SENTINEL = 64'h0123456789ABCDEF;
    localparam logic [63:0] PAY_A1   = 64'h8877665544332211; // byte0 = 0x11
    localparam logic [63:0] PAY_A2   = 64'h887766555A332211; // byte3 = 0x5A (bit3 = 1)
    localparam logic [63:0] PAY_A2B  = 64'h8877665544332211; // byte3 = 0x44 (bit3 = 0)

    // -------------------------------------------------------------------------
    // Shared negative-test body: load a corrupt stream, observe NEG_WINDOW
    // clocks with NO APB traffic, then ONE STATUS read.
    // -------------------------------------------------------------------------
    task automatic run_negative(input logic [575:0] s, input string label,
                                output logic [31:0] st, output logic [63:0] fd,
                                output int d_fv, output int d_commit, output int d_relock);
        int fv0, cm0, rl0;
        clear_status();                         // start from a clean sticky state
        fv0 = fv_count; cm0 = commit_count; rl0 = relock_count;
        load_stream_fwd(s);
        wait_after_trigger(NEG_WINDOW);
        read_status(st);                        // single STATUS read
        read_result(fd);                        // Mode 1 -> frame_data
        d_fv     = fv_count     - fv0;
        d_commit = commit_count - cm0;
        d_relock = relock_count - rl0;
        $display("INFO [%s]: STATUS=%h frame_data=%h fv_pulses=%0d byte_commits=%0d sof_relocks=%0d last_exit=%s (byte_cnt=%0d bit_idx=%0d)",
                 label, st, fd, d_fv, d_commit, d_relock, last_exit_reason, last_exit_byte, last_exit_bit);
    endtask

    initial begin
        logic [31:0] st;
        logic [63:0] fd, expect_partial;
        logic [575:0] s;
        bit  seen;
        int  waited, fv0, cm0, latency;
        int  d_fv, d_commit, d_relock;

        $display("=== tb_mode1_group_a: Mode 1 abort / re-lock behaviour ===");
        reset_dut();
        apb_write(ADDR_CTRL, 32'd1);

        // ------------------------------------------------------------------
        // A0 -- encoder self-check
        // ------------------------------------------------------------------
        $display("\n--- A0: encoder self-check ---");
        encoder_self_check();

        // ------------------------------------------------------------------
        // AREF -- positive control + sentinel
        // ------------------------------------------------------------------
        $display("\n--- AREF: positive control (payload %h) ---", SENTINEL);
        clear_status();
        fv0 = fv_count; cm0 = commit_count;
        load_stream_fwd(encode_frame(SENTINEL));
        wait_frame_valid(fv0, POS_TIMEOUT, seen, waited);
        latency = int'(last_fv_cyc - last_trig_cyc);
        read_status(st);
        read_result(fd);
        check("AREF", st[STATUS_DATA_READY_BIT] === 1'b1,
              $sformatf("DATA_READY after valid frame (STATUS=%h)", st));
        check("AREF", fd === SENTINEL,
              $sformatf("frame_data=%h expected=%h", fd, SENTINEL));
        check("AREF", (commit_count - cm0) == 8 && last_exit_reason == "EOF_FRAME_OK",
              $sformatf("monitor sanity: %0d byte commits (exp 8), exit=%s (exp EOF_FRAME_OK)",
                        commit_count - cm0, last_exit_reason));
        check("AREF", seen && latency < NEG_WINDOW - 1000,
              $sformatf("trigger->frame_valid latency = %0d clocks; NEG_WINDOW = %0d (spec minimum %0d) must exceed it with >=1000 margin",
                        latency, NEG_WINDOW, SPEC_NEG_MIN));
        clear_status();
        read_status(st);
        check("AREF", st[STATUS_DATA_READY_BIT] === 1'b0,
              $sformatf("DATA_READY cleared before the negative tests (STATUS=%h)", st));

        // ------------------------------------------------------------------
        // A1 -- parity abort on byte 0
        // ------------------------------------------------------------------
        $display("\n--- A1: byte-0 parity symbol inverted (payload %h) ---", PAY_A1);
        s = encode_frame(PAY_A1);
        s[slot_of(0, 8)*8 +: 8] = ~s[slot_of(0, 8)*8 +: 8];   // flip all 8 parity samples
        run_negative(s, "A1", st, fd, d_fv, d_commit, d_relock);

        check("A1a", st[STATUS_DATA_READY_BIT] === 1'b0,
              $sformatf("DATA_READY must stay clear after shift-out + %0d clocks (STATUS=%h)",
                        NEG_WINDOW - SHIFTOUT_CLKS, st));
        check("A1a", d_fv == 0,
              $sformatf("no frame_valid pulse at all during the window (saw %0d)", d_fv));
        check("A1b", fd === SENTINEL,
              $sformatf("frame_data must keep the previous value %h, got %h", SENTINEL, fd));
        check("A1b", d_commit == 0,
              $sformatf("no byte committed into frame_data (saw %0d commits)", d_commit));
        check("A1c", d_relock == 0,
              $sformatf("no spurious SOF-path re-lock on the trailing samples (saw %0d)", d_relock));
        check("A1-validity", last_exit_reason == "PARITY_ERROR" && last_exit_byte == 0,
              $sformatf("abort mechanism exercised = %s at byte_cnt=%0d (expected PARITY_ERROR at byte 0)",
                        last_exit_reason, last_exit_byte));
        check("A1", dut.decoder_inst.state == 2'd0,
              $sformatf("decoder parked in IDLE at end of window (state=%s)", dec_state_name()));

        // ------------------------------------------------------------------
        // A2 -- Manchester violation at byte 3 bit 4
        // ------------------------------------------------------------------
        $display("\n--- A2: byte 3 bit 4 forced to 8x HIGH (payload %h, byte3=0x5A) ---", PAY_A2);
        s = encode_frame(PAY_A2);
        s[slot_of(3, 4)*8 +: 8] = 8'hFF;
        run_negative(s, "A2", st, fd, d_fv, d_commit, d_relock);

        check("A2", st[STATUS_DATA_READY_BIT] === 1'b0,
              $sformatf("DATA_READY must stay clear after shift-out + %0d clocks (STATUS=%h)",
                        NEG_WINDOW - SHIFTOUT_CLKS, st));
        check("A2", d_fv == 0,
              $sformatf("no frame_valid pulse at all during the window (saw %0d)", d_fv));
        check("A2-validity", last_exit_reason == "MANCHESTER_VIOLATION" &&
                             last_exit_byte == 3 && last_exit_bit == 4,
              $sformatf("abort mechanism exercised = %s at byte_cnt=%0d bit_idx=%0d (expected MANCHESTER_VIOLATION at 3/4)",
                        last_exit_reason, last_exit_byte, last_exit_bit));
        check("A2", d_relock == 0,
              $sformatf("no spurious SOF-path re-lock on the trailing samples (saw %0d)", d_relock));
        // Not a requirement in the spec -- documented behaviour: bytes 0..2
        // were committed before the abort, so frame_data has been shifted by
        // three bytes even though no frame was ever reported.
        expect_partial = {PAY_A2[23:0], SENTINEL[63:24]};
        $display("INFO [A2]: frame_data after dropped frame = %h (byte commits=%0d). %s",
                 fd, d_commit,
                 (fd === expect_partial) ?
                 "Bytes 0-2 of the dropped frame were shifted into frame_data before the abort (partial update; DATA_READY correctly clear)." :
                 "Differs from the 3-byte partial-shift prediction -- inspect.");

        // ------------------------------------------------------------------
        // A2B -- same violation, but preceded by a symbol that ends HIGH
        // ------------------------------------------------------------------
        $display("\n--- A2B: byte 3 bit 4 forced to 8x HIGH, byte3=0x44 (12-sample HIGH run) ---");
        s = encode_frame(PAY_A2B);
        s[slot_of(3, 4)*8 +: 8] = 8'hFF;
        run_negative(s, "A2B", st, fd, d_fv, d_commit, d_relock);
        check("A2B", st[STATUS_DATA_READY_BIT] === 1'b0 && d_fv == 0,
              $sformatf("frame dropped: DATA_READY clear (STATUS=%h), frame_valid pulses=%0d", st, d_fv));
        $display("INFO [A2B]: drop mechanism = %s at byte_cnt=%0d bit_idx=%0d (a violation symbol that extends a HIGH run past 8 ticks is caught by the EOF watchdog, not the phase_cnt==6 check)",
                 last_exit_reason, last_exit_byte, last_exit_bit);

        print_summary("tb_mode1_group_a");
        $finish;
    end

endmodule

