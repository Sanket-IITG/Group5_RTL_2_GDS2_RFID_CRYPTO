// =============================================================================
// tb_mode1_group_b.sv
// GROUP B -- Re-trigger and mode-switch behaviour
//
//   *** CHARACTERISATION TESTS -- OPEN DESIGN QUESTIONS ***
//   The intended behaviour for B1 / B2 is NOT specified.  These cases do not
//   assert pass/fail on the outcome; they print what the RTL actually does as
//   grep-able "BASELINE [..]:" lines.  The first run establishes the
//   regression baseline -- diff later runs' BASELINE lines against it.
//   (Only the TB encoder self-check, B0, is a hard check.)
//
//   B0    Encoder self-check (hard check).
//   B1    Re-trigger during shift-out: 8xFF loaded + triggered, then 100 ticks
//         (5,900 clocks) later a second 8xFF stream is loaded + triggered.
//         Records whether DATA_READY asserts within 70,000 clocks and the
//         resulting frame_data.
//   B1X   (added) Same as B1 but with two DIFFERENT payloads, so the outcome
//         identifies which stream "won".  With two identical 8xFF streams the
//         result FFFF_FFFF_FFFF_FFFF cannot distinguish "second stream decoded
//         cleanly" from "mixture of both streams".
//   B2    Mode switched away mid-payload: 8x00 loaded + triggered, CTRL_REG=0
//         written 100 ticks in, observed for 40,000 clocks.  frame_data is
//         primed with a sentinel first, so partial updates are visible.
//         NOTE: in Mode 0 the 0x5C/0x60 read mux returns CIPHERTEXT, not
//         frame_data, so frame_data is reported via hierarchical probe as well.
//   B2R   (added) Follow-on to B2: CTRL_REG=1 written again WITHOUT reloading.
//         loopback_shift is frozen (not cleared) while not in Mode 1, so the
//         stale remainder of the old stream resumes shifting.  Records what
//         the decoder does with it.
//
// Run:
//   xrun -sv -access +rwc crypto_rfid_subsystem_FINAL_v3.v \
//        tb_mode1_group_b.sv -top tb_mode1_group_b
// =============================================================================
`timescale 1ns / 1ps

module tb_mode1_group_b;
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
    localparam logic [63:0] PAY_X1   = 64'h0123456789ABCDEF;
    localparam logic [63:0] PAY_X2   = 64'h8877665544332211;
    localparam int RETRIG_CLKS   = 100 * CLKS_PER_TICK;   // 5,900
    localparam int B1_TIMEOUT    = 70000;
    localparam int B2_OBSERVE    = 40000;

    task automatic snapshot_counters(output int fv, output int cm, output int rl, output int ab, output int cs);
        fv = fv_count; cm = commit_count; rl = relock_count; ab = abort_count; cs = cstart_count;
    endtask

    initial begin
        logic [31:0] st;
        logic [63:0] fd, ct;
        bit  seen;
        int  waited, fv0, cm0, rl0, ab0, cs0, cm_at_retrig;

        $display("=== tb_mode1_group_b: re-trigger / mode-switch CHARACTERISATION ===");
        reset_dut();
        apb_write(ADDR_CTRL, 32'd1);

        $display("\n--- B0: encoder self-check ---");
        encoder_self_check();

        // ==================================================================
        // B1 -- CHARACTERISATION TEST / OPEN DESIGN QUESTION:
        // what should a second DATA_17 trigger do while a shift-out is in
        // progress?  No pass/fail -- this run records the baseline.
        // ==================================================================
        $display("\n--- B1: re-trigger 100 ticks into an 8xFF shift-out (CHARACTERISATION) ---");
        reset_dut();
        apb_write(ADDR_CTRL, 32'd1);
        snapshot_counters(fv0, cm0, rl0, ab0, cs0);
        load_stream_fwd(encode_frame(64'hFFFFFFFFFFFFFFFF));
        wait_after_trigger(RETRIG_CLKS);
        show_decoder("B1 @100 ticks, before re-trigger");
        cm_at_retrig = commit_count - cm0;
        load_stream_fwd(encode_frame(64'hFFFFFFFFFFFFFFFF));      // second load + trigger
        wait_frame_valid(fv_count, B1_TIMEOUT, seen, waited);
        read_status(st);
        read_result(fd);
        if (seen)
            $display("BASELINE [B1]: DATA_READY=%0b frame_data=%h | frame_valid %0d clocks after 2nd trigger | total fv pulses=%0d | bytes committed before re-trigger=%0d, total=%0d | SOF relocks=%0d",
                     st[STATUS_DATA_READY_BIT], fd, int'(last_fv_cyc - last_trig_cyc),
                     fv_count - fv0, cm_at_retrig, commit_count - cm0, relock_count - rl0);
        else
            $display("BASELINE [B1]: DATA_READY did NOT assert within %0d clocks of the 2nd trigger (STATUS=%h frame_data=%h, commits=%0d, relocks=%0d)",
                     B1_TIMEOUT, st, fd, commit_count - cm0, relock_count - rl0);

        // ==================================================================
        // B1X -- CHARACTERISATION: same, with distinguishable payloads
        // ==================================================================
        $display("\n--- B1X: re-trigger with distinguishable payloads (CHARACTERISATION) ---");
        reset_dut();
        apb_write(ADDR_CTRL, 32'd1);
        snapshot_counters(fv0, cm0, rl0, ab0, cs0);
        load_stream_fwd(encode_frame(PAY_X1));
        wait_after_trigger(RETRIG_CLKS);
        show_decoder("B1X @100 ticks, before re-trigger");
        cm_at_retrig = commit_count - cm0;
        load_stream_fwd(encode_frame(PAY_X2));
        wait_frame_valid(fv_count, B1_TIMEOUT, seen, waited);
        read_status(st);
        read_result(fd);
        $display("BASELINE [B1X]: 1st payload=%h 2nd payload=%h -> DATA_READY=%0b frame_data=%h (%s) | fv pulses=%0d | commits before re-trigger=%0d, total=%0d",
                 PAY_X1, PAY_X2, st[STATUS_DATA_READY_BIT], fd,
                 (fd === PAY_X2) ? "== 2nd payload: re-trigger restarts cleanly" :
                 (fd === PAY_X1) ? "== 1st payload" : "neither payload",
                 fv_count - fv0, cm_at_retrig, commit_count - cm0);

        // ==================================================================
        // B2 -- CHARACTERISATION TEST / OPEN DESIGN QUESTION:
        // what should happen when CTRL_REG leaves Mode 1 mid-payload?
        // ==================================================================
        $display("\n--- B2: CTRL_REG=0 written 100 ticks into an 8x00 shift-out (CHARACTERISATION) ---");
        reset_dut();
        apb_write(ADDR_CTRL, 32'd1);
        // Prime frame_data with a sentinel so partial updates are visible.
        fv0 = fv_count;
        load_stream_fwd(encode_frame(SENTINEL));
        wait_frame_valid(fv0, POS_TIMEOUT, seen, waited);
        clear_status();
        $display("INFO [B2]: frame_data primed to %h (fv seen=%0b)", dut.dbb_frame_data, seen);

        snapshot_counters(fv0, cm0, rl0, ab0, cs0);
        load_stream_fwd(encode_frame(64'h0000000000000000));
        wait_after_trigger(RETRIG_CLKS);
        show_decoder("B2 @100 ticks, before mode switch");
        apb_write(ADDR_CTRL, 32'd0);                    // switch to Mode 0 (Live)
        repeat (B2_OBSERVE) @(posedge clk);
        read_status(st);
        read_result(ct);                                // Mode 0 -> ciphertext mux
        show_decoder("B2 after 40,000 clocks in Mode 0");
        $display("BASELINE [B2]: STATUS=%h (DONE=%0b DATA_READY=%0b BUSY=%0b) | decoder frame_data=%h | APB 0x5C/0x60 (Mode 0 = ciphertext)=%h | decoder=%s | fv pulses=%0d cipher starts=%0d | commits=%0d | last exit=%s (byte_cnt=%0d) | loopback_shift frozen with %0d ones remaining",
                 st, st[STATUS_DONE_BIT], st[STATUS_DATA_READY_BIT], st[STATUS_BUSY_BIT],
                 dut.dbb_frame_data, ct, dec_state_name(), fv_count - fv0, cstart_count - cs0,
                 commit_count - cm0, last_exit_reason, last_exit_byte, $countones(dut.loopback_shift));

        // ==================================================================
        // B2R -- CHARACTERISATION: return to Mode 1 without reloading
        // ==================================================================
        $display("\n--- B2R: CTRL_REG=1 again WITHOUT reload -- stale stream resumes (CHARACTERISATION) ---");
        snapshot_counters(fv0, cm0, rl0, ab0, cs0);
        apb_write(ADDR_CTRL, 32'd1);
        read_result(fd);
        $display("INFO [B2R]: frame_data via APB immediately after returning to Mode 1 = %h", fd);
        repeat (B2_OBSERVE) @(posedge clk);
        read_status(st);
        read_result(fd);
        show_decoder("B2R after 40,000 clocks back in Mode 1");
        $display("BASELINE [B2R]: STATUS=%h DATA_READY=%0b | frame_data=%h | SOF-path relocks=%0d | commits=%0d | fv pulses=%0d | last exit=%s (byte_cnt=%0d bit_idx=%0d) | loopback_shift ones remaining=%0d",
                 st, st[STATUS_DATA_READY_BIT], fd, relock_count - rl0, commit_count - cm0,
                 fv_count - fv0, last_exit_reason, last_exit_byte, last_exit_bit,
                 $countones(dut.loopback_shift));

        print_summary("tb_mode1_group_b (hard checks = encoder only; see BASELINE lines)");
        $finish;
    end

endmodule

