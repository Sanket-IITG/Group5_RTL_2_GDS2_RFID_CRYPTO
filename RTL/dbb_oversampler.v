// Project 4: Baseband and Cryptographic Subsystem -- FINAL v4
// Module: dbb_oversampler
// Part of: crypto_rfid_top

module dbb_oversampler (
    input  wire clk,
    input  wire rst_n,
    input  wire rfid_rx_bit,

    output reg  rx_filtered_bit,
    output reg  sample_tick
);
    reg [5:0] div_cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            div_cnt     <= 6'd0;
            sample_tick <= 1'b0;
        end else if (div_cnt == 6'd58) begin
            div_cnt     <= 6'd0;
            sample_tick <= 1'b1;
        end else begin
            div_cnt     <= div_cnt + 1'b1;
            sample_tick <= 1'b0;
        end
    end

    reg sync_0, sync_1;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync_0 <= 1'b0;
            sync_1 <= 1'b0;
        end else begin
            sync_0 <= rfid_rx_bit;
            sync_1 <= sync_0;
        end
    end

    reg [4:0] window;

    wire [4:0] window_next  = {window[3:0], sync_1};
    wire [2:0] ones_count_n = window_next[0] + window_next[1] + window_next[2] +
                              window_next[3] + window_next[4];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            window          <= 5'd0;
            rx_filtered_bit <= 1'b0;
        end else if (sample_tick) begin
            window          <= window_next;
            rx_filtered_bit <= (ones_count_n >= 3'd3);
        end
    end
endmodule
