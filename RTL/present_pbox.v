// Project 4: Baseband and Cryptographic Subsystem -- FINAL v4
// Module: present_pbox
// Part of: present_80_cipher (instantiated once in the round datapath)

module present_pbox (
    input  wire [63:0] in,
    output wire [63:0] out
);
    genvar i;
    generate
        for (i = 0; i < 64; i = i + 1) begin : pbox_loop
            if (i == 63)
                assign out[63] = in[63];
            else
                assign out[(i*16) % 63] = in[i];
        end
    endgenerate
endmodule
