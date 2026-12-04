// ============================================================================
// switches.v - Component "Switches" cho Bai 7 (dong ho)
// Slave Avalon-MM chi doc: Nios II doc trang thai 10 cong tac SW9..SW0.
//
//   Thanh ghi (offset 0, 32 bit, chi doc):
//     bit [9:0]   = SW9..SW0 (1 = gat len)
//     bit [31:10] = 0
//
//   SW la tin hieu co khi, khong dong bo voi clock 50 MHz -> qua 2 flip-flop
//   dong bo de tranh metastability truoc khi dua len bus.
// ============================================================================
module Switches
(
    input             iClk,
    input             iReset_n,
    input             iChip_select_n,   // Avalon: chipselect (tich cuc muc thap)
    input             iRead_n,          // Avalon: read       (tich cuc muc thap)
    output     [31:0] oReaddata,        // Avalon: readdata
    input      [9:0]  iSW               // Conduit: noi ra chan SW[9:0] cua board
);

    reg [9:0] sw_meta;   // tang dong bo 1
    reg [9:0] sw_sync;   // tang dong bo 2 (gia tri on dinh de doc)

    always @(posedge iClk or negedge iReset_n)
    begin
        if (~iReset_n)
        begin
            sw_meta <= 10'd0;
            sw_sync <= 10'd0;
        end
        else
        begin
            sw_meta <= iSW;
            sw_sync <= sw_meta;
        end
    end

    // Chi dua du lieu len bus khi CPU dang doc dung component nay
    assign oReaddata = (~iChip_select_n & ~iRead_n) ? {22'd0, sw_sync} : 32'd0;

endmodule
