module Bai7(
    input         CLOCK_50,
    input  [0:0]  KEY,      // KEY0: reset he thong
    input  [9:0]  SW,       // SW9..SW0: chon che do / chinh gio
    output [6:0]  HEX0,     // giay - hang don vi
    output [6:0]  HEX1,     // giay - hang chuc
    output [6:0]  HEX2,     // phut - hang don vi
    output [6:0]  HEX3,     // phut - hang chuc
    output [6:0]  HEX4,     // gio  - hang don vi
    output [6:0]  HEX5      // gio  - hang chuc
);
    // SW va HEX di qua 2 component tu viet bang Verilog (New Component):
    //   Switches_0    (switches.v)    : doc SW qua bus Avalon
    //   Hex_Display_0 (hex_display.v) : nhan 6 so BCD, giai ma ra LED 7 doan
    system Nios_system(
        .clk_clk                         (CLOCK_50),
        .reset_reset_n                   (KEY[0]),
        .switches_0_conduit_end_export   (SW),
        .hex_display_0_conduit_end_hex0  (HEX0),
        .hex_display_0_conduit_end_hex1  (HEX1),
        .hex_display_0_conduit_end_hex2  (HEX2),
        .hex_display_0_conduit_end_hex3  (HEX3),
        .hex_display_0_conduit_end_hex4  (HEX4),
        .hex_display_0_conduit_end_hex5  (HEX5)
    );

endmodule
