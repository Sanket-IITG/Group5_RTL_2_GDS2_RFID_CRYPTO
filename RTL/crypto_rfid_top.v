// =============================================================================
// Project 4: Baseband and Cryptographic Subsystem  --  FINAL v4
//
// Changes from FINAL v3:
//
//   [OVERRUN PROTECTION]  Added STATUS_REG bit [3] = OVERRUN flag.
//
//   Problem: The PRESENT-80 cipher is a 31-cycle engine protected by a busy
//   flag.  When busy=1 any new cipher_start (frame_valid in Mode 0, or a
//   second DATA_1 write in Mode 2) is silently ignored.  The CPU had no way
//   to know that a valid decoded frame was dropped because the cipher was
//   still processing the previous one.
//
//   Fix: status_overrun (STATUS_REG[3]) is a new sticky bit that sets
//   whenever cipher_start is asserted while crypto_busy=1.  It clears on
//   a STATUS read, exactly like DONE and DATA_READY.  The CPU can poll
//   or interrupt on this bit to detect a missed frame.
//
//   Register map delta:
//     0x04  STATUS_REG  [0]=DONE  [1]=DATA_READY  [2]=BUSY  [3]=OVERRUN (NEW)
//
//   No other logic is changed.
//
// Changes from FINAL v2:
//
//   [MODE 1 REWORK] The previous Mode 1 loopback was a 64-bit shift register
//   fed one raw sample per sample_tick, which was inadequate (only ~8 Manchester
//   bit-periods, far too short to carry a full ISO 14443-A frame) and used the
//   wrong memory map.
//
//   The correct Mode 1 design, per the clarified spec:
//
//     Register:  576-bit loopback_shift (18 x 32-bit APB writes).
//     Addresses: ADDR_DATA_0 (0x14) .. ADDR_DATA_17 (0x58).
//                Writing ADDR_DATA_17 triggers the Mode 1 FSM.
//     Content:   Pre-oversampled raw samples at OSR=8.  Each of the 72 bit
//                slots (64 payload + 8 parity, 8 bytes of 9-bit frames) is
//                represented by exactly 8 samples:
//                  Logic 1 = [1,1,1,1,0,0,0,0]  (H->L mid-bit, Manchester)
//                  Logic 0 = [0,0,0,0,1,1,1,1]  (L->H mid-bit, Manchester)
//                Bit-0 of ADDR_DATA_0 is the FIRST sample clocked out.
//     Path:      loopback_shift[0] feeds dbb_input (the oversampler's antenna
//                input), bypassing the real rfid_rx_bit pin.  The existing
//                majority-voter + dbb_decoder chain then processes it exactly
//                as it would a live antenna signal.
//     Trigger:   Writing ADDR_DATA_17 also issues a one-cycle mode1_trigger
//                pulse that DIRECTLY initialises the dbb_decoder into its
//                RX_PAYLOAD state (phase_cnt=7, bit_idx=0, byte_cnt=0,
//                parity_calc=1, skip_first_check=0).  This bypasses the
//                silence-arming + SOF-detection stage, so the 576-sample
//                register can be used entirely for payload+parity samples --
//                exactly what the spec formula (64*OSR + 8*OSR = 576) implies.
//     Output:    ADDR_DATA_OUT_0 @ 0x5C, ADDR_DATA_OUT_1 @ 0x60.
//                In mode_dbb_loop these read dbb_frame_data; in all other
//                modes they read the PRESENT-80 ciphertext (unchanged from v2).
//
//   [ADDRESS MAP UPDATE]  Because Mode 1 now occupies 0x14..0x58 for loopback
//   data, the output registers have moved:
//     Old: RESULT_LO=0x1C, RESULT_HI=0x20
//     New: RESULT_LO=0x5C, RESULT_HI=0x60
//   Mode 2 plaintext registers (0x14 DATA_0, 0x18 DATA_1) are UNCHANGED;
//   they map to exec_data_reg, not loopback_shift, and their logic is
//   untouched.  The mode_dbb_loop write path for those same addresses loads
//   loopback_shift instead (guarded by mode).
//
//   [dbb_decoder EXTENSION]  A new input `mode1_trigger` (synchronous, active
//   high for one cycle) allows the top level to inject the direct-to-
//   RX_PAYLOAD initialisation described above without touching any other
//   decoder logic.  Mode 0 (Live) and Mode 2 (Crypto Loopback) are entirely
//   unaffected.
//
// All other fixes from v2 (PRESENT-80 test-vector verification, oversampler
// voter fix, dbb_decoder SOF_IDLE_THRESH=10 / FIX-E still_expecting_bits,
// Status register read-to-clear, APB read mux for Modes 0/2) are carried
// over unchanged.
//
// Updated complete memory map:
//
//   Offset  Register            R/W  Description
//   0x00    CTRL_REG            R/W  Bits [1:0]: Mode (0=Live,1=DBB,2=Crypto)
//   0x04    STATUS_REG          R/O  [0]=DONE(crypto) [1]=DATA_READY(DBB) [2]=BUSY [3]=OVERRUN(new)
//   0x08    ADDR_KEY_0          W/O  Lower  32 bits of PRESENT-80 key
//   0x0C    ADDR_KEY_1          W/O  Middle 32 bits of PRESENT-80 key
//   0x10    ADDR_KEY_2          W/O  Upper  16 bits of PRESENT-80 key (bits[15:0])
//   0x14    ADDR_DATA_0         W/O  Plaintext[31:0]  / loopback_shift[31:0]
//   0x18    ADDR_DATA_1         W/O  Plaintext[63:32] (triggers Mode 2 FSM)
//                                    / loopback_shift[63:32]
//   0x1C    ADDR_DATA_2         W/O  loopback_shift[95:64]
//   0x20    ADDR_DATA_3         W/O  loopback_shift[127:96]
//   0x24    ADDR_DATA_4         W/O  loopback_shift[159:128]
//   0x28    ADDR_DATA_5         W/O  loopback_shift[191:160]
//   0x2C    ADDR_DATA_6         W/O  loopback_shift[223:192]
//   0x30    ADDR_DATA_7         W/O  loopback_shift[255:224]
//   0x34    ADDR_DATA_8         W/O  loopback_shift[287:256]
//   0x38    ADDR_DATA_9         W/O  loopback_shift[319:288]
//   0x3C    ADDR_DATA_10        W/O  loopback_shift[351:320]
//   0x40    ADDR_DATA_11        W/O  loopback_shift[383:352]
//   0x44    ADDR_DATA_12        W/O  loopback_shift[415:384]
//   0x48    ADDR_DATA_13        W/O  loopback_shift[447:416]
//   0x4C    ADDR_DATA_14        W/O  loopback_shift[479:448]
//   0x50    ADDR_DATA_15        W/O  loopback_shift[511:480]
//   0x54    ADDR_DATA_16        W/O  loopback_shift[543:512]
//   0x58    ADDR_DATA_17        W/O  loopback_shift[575:544] + triggers Mode 1 FSM
//   0x5C    ADDR_DATA_OUT_0     R/O  Lower  32 bits: ciphertext (M0/M2) / frame_data (M1)
//   0x60    ADDR_DATA_OUT_1     R/O  Upper  32 bits: ciphertext (M0/M2) / frame_data (M1)
// =============================================================================

// =============================================================================
// present_sbox.v  (unchanged from v2)
// =============================================================================
`timescale 1ns / 1ps


// Instantiates: dbb_oversampler, dbb_decoder, present_80_cipher
//               (present_80_cipher in turn instantiates present_sbox x17, present_pbox x1)

module crypto_rfid_top (
    input  wire        clk,
    input  wire        rst_n,

    // APB Slave Interface
    input  wire        psel,
    input  wire        penable,
    input  wire        pwrite,
    input  wire [31:0] paddr,
    input  wire [31:0] pwdata,
    output reg  [31:0] prdata,
    output wire        pready,

    // External RF Interface
    input  wire        rfid_rx_bit,
    output wire        rfid_tx_bit
);
    assign rfid_tx_bit = 1'b0;
    assign pready      = 1'b1;

    // ---------------- 2-FF reset synchroniser ----------------
    // The raw rst_n pin may be released (go HIGH) asynchronously relative to
    // clk, risking metastability in every downstream flip-flop.  The synchroniser
    // solves this with the standard "assert async, release sync" pattern:
    //
    //   rst_n goes LOW  -> both sync FFs are async-cleared instantly (no clock needed).
    //                      rst_n_sync = 0 propagates to the whole design immediately.
    //   rst_n goes HIGH -> constant 1'b1 propagates through the two FFs over two
    //                      clock edges.  Any metastability from the async release is
    //                      absorbed in rst_sync_0 and never reaches the rest of the
    //                      design.  rst_n_sync goes high cleanly and synchronously.
    //
    // This is exactly the same 2-FF structure already used in dbb_oversampler for
    // the rfid_rx_bit CDC path (sync_0 / sync_1), just with a constant-1 input
    // instead of an external data signal.
    //
    // ALL internal always blocks and sub-module instantiations use rst_n_sync.
    // The raw rst_n is never connected to anything else inside this module.
    reg rst_sync_0, rst_sync_1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rst_sync_0 <= 1'b0;
            rst_sync_1 <= 1'b0;
        end else begin
            rst_sync_0 <= 1'b1;
            rst_sync_1 <= rst_sync_0;
        end
    end

    wire rst_n_sync = rst_sync_1;

    // ---------------- Memory-mapped registers ----------------
    reg [1:0]  ctrl_mode;
    reg [79:0] key_reg;
    reg [31:0] data_in_0;           // Mode 2 plaintext lower half (APB staging)

    reg        status_data_ready;
    reg        status_done;
    reg        status_overrun;   // [NEW v4] set when cipher_start fires while busy
    reg        status_read_d;

    reg [63:0] exec_data_reg;       // Mode 2 shadow (64-bit atomic snapshot)
    reg        crypto_trigger;

    // ---- Mode 1: 576-bit loopback shift register (OSR=8, 72 bit-slots) ----
    // Bit[0] is the FIRST sample shifted out on sample_tick.
    // APB writes fill it [31:0] first (ADDR_DATA_0 @ 0x14) through [575:544]
    // last (ADDR_DATA_17 @ 0x58).  Writing ADDR_DATA_17 also fires mode1_trigger.
    reg [575:0] loopback_shift;
    reg         mode1_trigger;      // one-cycle pulse to dbb_decoder

    // ---------------- Subblock interconnect ----------------
    wire        rx_filtered, sample_tick;
    wire [63:0] dbb_frame_data;
    wire        dbb_frame_valid;
    wire [63:0] ciphertext_out;
    wire        crypto_done, crypto_busy;

    wire mode_live        = (ctrl_mode == 2'b00);
    wire mode_dbb_loop    = (ctrl_mode == 2'b01);
    wire mode_crypto_loop = (ctrl_mode == 2'b10);

    wire exec_busy = crypto_busy;

    // dbb_input: live antenna in Modes 0 & 2; loopback[0] in Mode 1
    wire dbb_input = mode_dbb_loop ? loopback_shift[0] : rfid_rx_bit;

    // ---------------- Subblock instantiations ----------------
    // NOTE: loopback_shift and mode1_trigger are driven ONLY from the single
    // main APB always block below.  There is no separate shift-out always block:
    // splitting the two into separate always blocks would create a multi-driver
    // conflict (illegal in Verilog), causing Xcelium to X the entire block and
    // corrupt all registers it drives (key_reg, crypto_trigger, etc.), breaking
    // Modes 0 and 2 even when they don't use the loopback at all.
    dbb_oversampler oversampler_inst (
        .clk             (clk),
        .rst_n           (rst_n_sync),
        .rfid_rx_bit     (dbb_input),
        .rx_filtered_bit (rx_filtered),
        .sample_tick     (sample_tick)
    );

    dbb_decoder decoder_inst (
        .clk             (clk),
        .rst_n           (rst_n_sync),
        .sample_tick     (sample_tick),
        .rx_filtered_bit (rx_filtered),
        .enable          (mode_live || mode_dbb_loop),
        .mode1_trigger   (mode1_trigger),
        .frame_data      (dbb_frame_data),
        .frame_valid     (dbb_frame_valid)
    );

    // Cipher plaintext: Mode 2 -> exec_data_reg; Mode 0 -> live decoded frame
    wire [63:0] cipher_pt    = mode_crypto_loop ? exec_data_reg : dbb_frame_data;
    // Cipher start: Mode 2 -> software trigger; Mode 0 -> auto on frame_valid
    // Mode 1 intentionally excluded (dbb_frame_valid in Mode 1 must NOT kick the cipher)
    wire        cipher_start = mode_crypto_loop ? crypto_trigger :
                                (mode_live && dbb_frame_valid);

    present_80_cipher cipher_inst (
        .clk        (clk),
        .rst_n      (rst_n_sync),
        .start      (cipher_start),
        .plaintext  (cipher_pt),
        .key_in     (key_reg),
        .ciphertext (ciphertext_out),
        .done       (crypto_done),
        .busy       (crypto_busy)
    );

    // ---------------- APB write & control logic ----------------
    wire apb_write = psel && penable &&  pwrite;
    wire apb_read  = psel && penable && !pwrite;

    always @(posedge clk or negedge rst_n_sync) begin
        if (!rst_n_sync) begin
            ctrl_mode         <= 2'b00;
            key_reg           <= 80'd0;
            data_in_0         <= 32'd0;
            exec_data_reg     <= 64'd0;
            crypto_trigger    <= 1'b0;
            status_data_ready <= 1'b0;
            status_done       <= 1'b0;
            status_overrun    <= 1'b0;   // [NEW v4]
            status_read_d     <= 1'b0;
            loopback_shift    <= 576'd0;   // FIX: single always block owns loopback_shift
            mode1_trigger     <= 1'b0;     // FIX: single always block owns mode1_trigger
        end else begin
            crypto_trigger <= 1'b0; // default pulse low
            mode1_trigger  <= 1'b0; // default pulse low

            // Sticky status set
            if (dbb_frame_valid)              status_data_ready <= 1'b1;
            if (crypto_done)                  status_done       <= 1'b1;
            // [NEW v4] OVERRUN: cipher_start attempted while cipher is still busy
            if (cipher_start && crypto_busy)  status_overrun    <= 1'b1;

            // Sticky status clear-on-read (one cycle delayed so prdata captures
            // the '1' before the register is cleared)
            status_read_d <= (apb_read && paddr[7:0] == 8'h04);
            if (status_read_d) begin
                if (!dbb_frame_valid)             status_data_ready <= 1'b0;
                if (!crypto_done)                 status_done       <= 1'b0;
                if (!(cipher_start && crypto_busy)) status_overrun  <= 1'b0;  // [NEW v4]
            end

            // Loopback shift-out: advance one raw sample per sample_tick in Mode 1.
            // Runs unconditionally when mode_dbb_loop && sample_tick; an APB write
            // to a loopback register in the same cycle is handled by the case block
            // below, whose non-blocking assignments are evaluated last and will WIN
            // over this shift assignment (Verilog semantics: all NBA in the same block
            // resolve in order, last write wins for the same bit/slice).
            if (mode_dbb_loop && sample_tick)
                loopback_shift <= {1'b0, loopback_shift[575:1]};

            if (apb_write) begin
                case (paddr[7:0])
                    // ---- Control / Key (shared all modes) ----
                    8'h00: ctrl_mode      <= pwdata[1:0];
                    8'h08: key_reg[31:0]  <= pwdata;
                    8'h0C: key_reg[63:32] <= pwdata;
                    8'h10: key_reg[79:64] <= pwdata[15:0];

                    // ---- 0x14: DATA_0 ----
                    // Mode 2: lower half of plaintext (staging reg)
                    // Mode 1: loopback_shift[31:0]
                    8'h14: begin
                        if (!exec_busy) data_in_0 <= pwdata;
                        if (mode_dbb_loop) loopback_shift[31:0] <= pwdata;
                    end

                    // ---- 0x18: DATA_1 ----
                    // Mode 2: upper half of plaintext -> atomic snapshot -> triggers cipher
                    // Mode 1: loopback_shift[63:32]
                    8'h18: begin
                        if (!exec_busy) begin
                            exec_data_reg <= {pwdata, data_in_0};
                            if (mode_crypto_loop) crypto_trigger <= 1'b1;
                        end
                        if (mode_dbb_loop) loopback_shift[63:32] <= pwdata;
                    end

                    // ---- 0x1C..0x54: DATA_2..DATA_16 (Mode 1 loopback only) ----
                    8'h1C: loopback_shift[95:64]   <= pwdata;
                    8'h20: loopback_shift[127:96]  <= pwdata;
                    8'h24: loopback_shift[159:128] <= pwdata;
                    8'h28: loopback_shift[191:160] <= pwdata;
                    8'h2C: loopback_shift[223:192] <= pwdata;
                    8'h30: loopback_shift[255:224] <= pwdata;
                    8'h34: loopback_shift[287:256] <= pwdata;
                    8'h38: loopback_shift[319:288] <= pwdata;
                    8'h3C: loopback_shift[351:320] <= pwdata;
                    8'h40: loopback_shift[383:352] <= pwdata;
                    8'h44: loopback_shift[415:384] <= pwdata;
                    8'h48: loopback_shift[447:416] <= pwdata;
                    8'h4C: loopback_shift[479:448] <= pwdata;
                    8'h50: loopback_shift[511:480] <= pwdata;
                    8'h54: loopback_shift[543:512] <= pwdata;

                    // ---- 0x58: DATA_17 -- last loopback word + Mode 1 trigger ----
                    8'h58: begin
                        loopback_shift[575:544] <= pwdata;
                        if (mode_dbb_loop) mode1_trigger <= 1'b1;
                    end

                    default: ; // reserved: no effect
                endcase
            end
        end
    end

    // ---------------- APB read data mux ----------------
    // Mode 1 (DBB loopback): output registers return raw decoded frame_data.
    // Modes 0 & 2: output registers return PRESENT-80 ciphertext.
    always @(*) begin
        prdata = 32'd0;
        if (apb_read) begin
            case (paddr[7:0])
                8'h00: prdata = {30'd0, ctrl_mode};
                8'h04: prdata = {28'd0, status_overrun, exec_busy, status_data_ready, status_done};  // [NEW v4] bit[3]=OVERRUN
                8'h5C: prdata = mode_dbb_loop ? dbb_frame_data[31:0]  : ciphertext_out[31:0];
                8'h60: prdata = mode_dbb_loop ? dbb_frame_data[63:32] : ciphertext_out[63:32];
                default: prdata = 32'd0;
            endcase
        end
    end
endmodule
