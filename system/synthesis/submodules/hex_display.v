// ============================================================================
// hex_display.v - Component "Hex_Display" cho Bai 7 (dong ho)
// Slave Avalon-MM chi ghi: Nios II ghi 6 so BCD, phan cung tu giai ma ra
// 6 LED 7 doan HEX5..HEX0 (tich cuc muc thap, DE10-Standard).
//
//   Thanh ghi (offset 0, 32 bit, chi ghi):
//     bit [3:0]   = so cho HEX0      bit [15:12] = so cho HEX3
//     bit [7:4]   = so cho HEX1      bit [19:16] = so cho HEX4
//     bit [11:8]  = so cho HEX2      bit [23:20] = so cho HEX5
//     bit [31:24] = khong dung
//   Gia tri 0..9 -> hien chu so; 10..15 -> tat LED do.
//   Sau reset: ca 6 LED tat.
//
//   Mot lan ghi cap nhat ca 6 LED cung luc -> khong bi hien so "nua cu nua moi".
// ============================================================================
module Hex_Display
(
    input             iClk,
    input             iReset_n,
    input             iChip_select_n,   // Avalon: chipselect (tich cuc muc thap)
    input             iWrite_n,         // Avalon: write      (tich cuc muc thap)
    input      [31:0] iWritedata,       // Avalon: writedata
    output     [6:0]  oHEX0,            // Conduit: noi ra HEX0..HEX5 cua board
    output     [6:0]  oHEX1,
    output     [6:0]  oHEX2,
    output     [6:0]  oHEX3,
    output     [6:0]  oHEX4,
    output     [6:0]  oHEX5
);

    reg [23:0] digits;   // 6 so BCD dang hien thi

    always @(posedge iClk or negedge iReset_n)
    begin
        if (~iReset_n)
            digits <= 24'hFFFFFF;                 // F = tat LED
        else if (~iChip_select_n & ~iWrite_n)
            digits <= iWritedata[23:0];
    end

    // Giai ma 1 so BCD -> 7 doan, thu tu bit 6..0 = g f e d c b a, muc 0 = sang
    function [6:0] seg7;
        input [3:0] d;
        begin
            case (d)
                4'd0:    seg7 = 7'h40;
                4'd1:    seg7 = 7'h79;
                4'd2:    seg7 = 7'h24;
                4'd3:    seg7 = 7'h30;
                4'd4:    seg7 = 7'h19;
                4'd5:    seg7 = 7'h12;
                4'd6:    seg7 = 7'h02;
                4'd7:    seg7 = 7'h78;
                4'd8:    seg7 = 7'h00;
                4'd9:    seg7 = 7'h10;
                default: seg7 = 7'h7F;            // tat
            endcase
        end
    endfunction

    assign oHEX0 = seg7(digits[3:0]);
    assign oHEX1 = seg7(digits[7:4]);
    assign oHEX2 = seg7(digits[11:8]);
    assign oHEX3 = seg7(digits[15:12]);
    assign oHEX4 = seg7(digits[19:16]);
    assign oHEX5 = seg7(digits[23:20]);

endmodule
