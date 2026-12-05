// Project 4: Baseband and Cryptographic Subsystem -- FINAL v4
// Module: dbb_decoder
// Part of: crypto_rfid_top

module dbb_decoder (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        sample_tick,
    input  wire        rx_filtered_bit,
    input  wire        enable,
    // MODE 1 EXTENSION: synchronous single-cycle pulse; bypasses SOF detection
    // and initialises the FSM directly into RX_PAYLOAD.  Tie to 0 in Mode 0/2.
    input  wire        mode1_trigger,

    output reg  [63:0] frame_data,
    output reg         frame_valid
);
    localparam IDLE = 2'd0, RX_PAYLOAD = 2'd1;

    localparam [3:0] SOF_IDLE_THRESH = 4'd10;
    localparam [2:0] ARM_TIMEOUT     = 3'd5;

    reg [1:0]  state;
    reg [2:0]  phase_cnt;
    reg [3:0]  silence_cnt;
    reg [3:0]  bit_idx;
    reg [6:0]  byte_cnt;
    reg [7:0]  current_byte;
    reg        parity_calc;
    reg        prev_rx;
    reg        first_half;

    reg        armed;
    reg [2:0]  armed_wait;
    reg        skip_first_check;

    wire rx_edge     = (rx_filtered_bit != prev_rx);
    wire decoded_bit = first_half & ~rx_filtered_bit;

    wire still_expecting_bits = (byte_cnt < 7'd8);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= IDLE;
            phase_cnt    <= 3'd0;
            silence_cnt  <= 4'd0;
            bit_idx      <= 4'd0;
            byte_cnt     <= 7'd0;
            current_byte <= 8'd0;
            parity_calc  <= 1'b0;
            prev_rx      <= 1'b0;
            first_half   <= 1'b0;
            armed        <= 1'b0;
            armed_wait   <= 3'd0;
            skip_first_check <= 1'b0;
            frame_data   <= 64'd0;
            frame_valid  <= 1'b0;
        end else begin
            frame_valid <= 1'b0; // default pulse low

            // ------------------------------------------------------------------
            // MODE 1 TRIGGER: synchronous single-cycle initialisation.
            // Directly enters RX_PAYLOAD, skipping silence-arm + SOF detection.
            // Takes priority over sample_tick this cycle (trigger is written via
            // APB and sample_tick is an internal clock-domain signal; both can
            // arrive on the same edge, but the trigger wins to guarantee a clean
            // state snapshot before the first loopback sample is clocked out).
            // ------------------------------------------------------------------
            if (mode1_trigger) begin
                state            <= RX_PAYLOAD;
                phase_cnt        <= 3'd7;  // first sample_tick -> phase=0 (start of symbol)
                silence_cnt      <= 4'd0;
                bit_idx          <= 4'd0;
                byte_cnt         <= 7'd0;
                current_byte     <= 8'd0;
                parity_calc      <= 1'b1;  // odd-parity base
                prev_rx          <= 1'b0;
                first_half       <= 1'b0;
                armed            <= 1'b0;
                armed_wait       <= 3'd0;
                skip_first_check <= 1'b0;
            end else if (sample_tick) begin
                prev_rx <= rx_filtered_bit;

                if (rx_edge) begin
                    silence_cnt <= 4'd0;
                end else if (silence_cnt != 4'hF) begin
                    silence_cnt <= silence_cnt + 1'b1;
                end

                case (state)
                    //----------------------------------------------------------
                    // HUNT FOR SOF (Mode 0 / Mode 2 live path)
                    //----------------------------------------------------------
                    IDLE: begin
                        if (enable) begin
                            if (rx_edge) begin
                                if (rx_filtered_bit == 1'b1) begin
                                    armed      <= (silence_cnt >= SOF_IDLE_THRESH);
                                    armed_wait <= 3'd0;
                                end else begin
                                    if (armed) begin
                                        state       <= RX_PAYLOAD;
                                        phase_cnt   <= 3'd5;
                                        bit_idx     <= 4'd0;
                                        byte_cnt    <= 7'd0;
                                        parity_calc <= 1'b1;
                                        armed       <= 1'b0;
                                        skip_first_check <= 1'b1;
                                    end
                                end
                            end else if (armed) begin
                                if (armed_wait == ARM_TIMEOUT) begin
                                    armed <= 1'b0;
                                end else begin
                                    armed_wait <= armed_wait + 1'b1;
                                end
                            end
                        end
                    end

                    //----------------------------------------------------------
                    // RECEIVE PAYLOAD (all modes)
                    //----------------------------------------------------------
                    RX_PAYLOAD: begin
                        if (rx_edge) begin
                            if (phase_cnt >= 3'd3 && phase_cnt <= 3'd5)
                                phase_cnt <= 3'd4;
                            else
                                phase_cnt <= phase_cnt + 1'b1;
                        end else begin
                            phase_cnt <= phase_cnt + 1'b1;
                        end

                        // EOF: line quiet for more than one full bit period (8 ticks)
                        if (silence_cnt > 4'd8) begin
                            if (byte_cnt == 7'd8) frame_valid <= 1'b1;
                            state <= IDLE;
                        end

                        // Sample at 25% point
                        if (phase_cnt == 3'd2 && still_expecting_bits) begin
                            first_half <= rx_filtered_bit;
                        end

                        // Sample at 75% point
                        if (phase_cnt == 3'd6 && still_expecting_bits) begin
                            if (skip_first_check) begin
                                skip_first_check <= 1'b0;
                            end else begin
                                if (first_half == rx_filtered_bit) begin
                                    // Manchester violation -> drop frame
                                    state <= IDLE;
                                end else if (bit_idx < 4'd8) begin
                                    current_byte[bit_idx] <= decoded_bit;
                                    parity_calc            <= parity_calc ^ decoded_bit;
                                    bit_idx                <= bit_idx + 1'b1;
                                end else begin
                                    if (decoded_bit == parity_calc) begin
                                        frame_data <= {current_byte, frame_data[63:8]};
                                        byte_cnt   <= byte_cnt + 1'b1;
                                        bit_idx    <= 4'd0;
                                        parity_calc<= 1'b1;
                                    end else begin
                                        state <= IDLE;
                                    end
                                end
                            end
                        end
                    end

                    default: state <= IDLE;
                endcase
            end
        end
    end
endmodule
