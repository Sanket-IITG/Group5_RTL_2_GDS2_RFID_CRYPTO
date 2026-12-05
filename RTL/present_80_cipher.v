// Project 4: Baseband and Cryptographic Subsystem -- FINAL v4
// Module: present_80_cipher
// Part of: crypto_rfid_top
// Instantiates: present_sbox (x17), present_pbox (x1)

module present_80_cipher (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [63:0] plaintext,
    input  wire [79:0] key_in,
    output reg  [63:0] ciphertext,
    output reg         done,
    output reg         busy
);
    localparam [4:0] NUM_ROUNDS = 5'd31;

    reg [4:0]  round;
    reg [63:0] state;
    reg [79:0] key_reg;
    reg        final_stage;

    wire [63:0] sbox_in, sbox_out, pbox_out;
    wire [79:0] key_rot, key_next;
    wire [3:0]  key_sbox_out;

    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : sbox_layer
            present_sbox sbox_inst (
                .in  (sbox_in [i*4 +: 4]),
                .out (sbox_out[i*4 +: 4])
            );
        end
    endgenerate

    assign sbox_in = state ^ key_reg[79:16];
    present_pbox pbox_inst (.in(sbox_out), .out(pbox_out));

    assign key_rot = {key_reg[18:0], key_reg[79:19]};

    present_sbox key_sbox_inst (
        .in  (key_rot[79:76]),
        .out (key_sbox_out)
    );

    assign key_next = {key_sbox_out, key_rot[75:20], key_rot[19:15] ^ round, key_rot[14:0]};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            round       <= 5'd0;
            state       <= 64'd0;
            key_reg     <= 80'd0;
            ciphertext  <= 64'd0;
            done        <= 1'b0;
            busy        <= 1'b0;
            final_stage <= 1'b0;
        end else begin
            done <= 1'b0;

            if (start && !busy) begin
                state       <= plaintext;
                key_reg     <= key_in;
                round       <= 5'd1;
                busy        <= 1'b1;
                final_stage <= 1'b0;
            end else if (busy) begin
                if (!final_stage) begin
                    state   <= pbox_out;
                    key_reg <= key_next;
                    if (round == NUM_ROUNDS)
                        final_stage <= 1'b1;
                    else
                        round <= round + 1'b1;
                end else begin
                    ciphertext  <= state ^ key_reg[79:16];
                    busy        <= 1'b0;
                    done        <= 1'b1;
                    round       <= 5'd0;
                    final_stage <= 1'b0;
                end
            end
        end
    end
endmodule
