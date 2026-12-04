`timescale 1ns/1ps
// ============================================================================
// tb_Bai7.v - Testbench mo phong mach dong ho Bai 7 tren ModelSim
//
// Phan cung THAT duoc mo phong:
//   - system_timer_0 : Interval Timer do Platform Designer sinh ra
//   - Switches       : switches.v    (component tu viet, doc SW)
//   - Hex_Display    : hex_display.v (component tu viet, giai ma LED 7 doan)
//
// Nios II duoc thay bang "CPU mo hinh" (bus functional model): cac task ben
// duoi doc/ghi thanh ghi qua bus Avalon theo DUNG trinh tu cua source.c
// (timer_start, timer_stop, timer_isr, clock_poll, hex_show).
//
// De mo phong nhanh: 1 "giay" = 100 chu ky clock (period = 99)
// thay vi 50 000 000 chu ky (period = 49 999 999) tren board.
// ============================================================================
module tb_Bai7();

// ==============================================
// Tham so
// ==============================================
parameter        PERIOD      = 10;                      // nua chu ky -> 20 ns = 50 MHz
parameter [31:0] TICK_PERIOD = 32'd99;                  // ghi vao periodl/periodh
parameter        SEC         = 2*PERIOD*(TICK_PERIOD+1); // 1 "giay" mo phong = 2000 ns

// ==============================================
// Tin hieu board
// ==============================================
reg        clk;
reg        reset_n;      // KEY0
reg  [9:0] SW;
wire [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;

// Bus Avalon -> Timer
reg  [2:0]  t_addr;
reg         t_cs;
reg         t_write_n;
reg  [15:0] t_wdata;
wire [15:0] t_rdata;
wire        t_irq;

// Bus Avalon -> Switches
reg         sw_cs_n;
reg         sw_rd_n;
wire [31:0] sw_rdata;

// Bus Avalon -> Hex_Display
reg         hex_cs_n;
reg         hex_wr_n;
reg  [31:0] hex_wdata;

// ==============================================
// Cac khoi phan cung
// ==============================================
system_timer_0 U_TIMER (
    .clk        (clk),
    .reset_n    (reset_n),
    .address    (t_addr),
    .chipselect (t_cs),
    .write_n    (t_write_n),
    .writedata  (t_wdata),
    .readdata   (t_rdata),
    .irq        (t_irq)
);

Switches U_SW (
    .iClk           (clk),
    .iReset_n       (reset_n),
    .iChip_select_n (sw_cs_n),
    .iRead_n        (sw_rd_n),
    .oReaddata      (sw_rdata),
    .iSW            (SW)
);

Hex_Display U_HEX (
    .iClk           (clk),
    .iReset_n       (reset_n),
    .iChip_select_n (hex_cs_n),
    .iWrite_n       (hex_wr_n),
    .iWritedata     (hex_wdata),
    .oHEX0 (HEX0), .oHEX1 (HEX1), .oHEX2 (HEX2),
    .oHEX3 (HEX3), .oHEX4 (HEX4), .oHEX5 (HEX5)
);

// ==============================================
// Clock 50 MHz va reset (KEY0)
// ==============================================
initial
begin
    clk = 1'b0;
    forever #(PERIOD) clk = ~clk;
end

initial
begin
    reset_n = 1'b0;
    #(20*PERIOD);
    @(negedge clk) reset_n = 1'b1;
end

// ==============================================
// Doc nguoc LED 7 doan -> chu so (de xem waveform / kiem tra)
// ==============================================
function [3:0] seg2dig;
    input [6:0] s;
    begin
        case (s)
            7'h40: seg2dig = 4'd0;
            7'h79: seg2dig = 4'd1;
            7'h24: seg2dig = 4'd2;
            7'h30: seg2dig = 4'd3;
            7'h19: seg2dig = 4'd4;
            7'h12: seg2dig = 4'd5;
            7'h02: seg2dig = 4'd6;
            7'h78: seg2dig = 4'd7;
            7'h00: seg2dig = 4'd8;
            7'h10: seg2dig = 4'd9;
            default: seg2dig = 4'hF;     // LED tat
        endcase
    end
endfunction

wire [3:0] dig0 = seg2dig(HEX0);
wire [3:0] dig1 = seg2dig(HEX1);
wire [3:0] dig2 = seg2dig(HEX2);
wire [3:0] dig3 = seg2dig(HEX3);
wire [3:0] dig4 = seg2dig(HEX4);
wire [3:0] dig5 = seg2dig(HEX5);

wire [6:0] disp_hh = dig5*10 + dig4;   // gio  dang hien tren HEX5 HEX4
wire [6:0] disp_mm = dig3*10 + dig2;   // phut dang hien tren HEX3 HEX2
wire [6:0] disp_ss = dig1*10 + dig0;   // giay dang hien tren HEX1 HEX0

// In ra Transcript moi khi LED doi
always @(U_HEX.digits)
begin
    #1;
    if (U_HEX.digits[3:0] != 4'hF)
        $display("%0t ns   HEX = %0d%0d:%0d%0d:%0d%0d",
                 $time, dig5, dig4, dig3, dig2, dig1, dig0);
end

// ==============================================
// CPU MO HINH: cac thao tac bus Avalon
// ==============================================
task bus_idle;
    begin
        t_addr   = 3'd0;  t_cs     = 1'b0;  t_write_n = 1'b1;  t_wdata = 16'd0;
        sw_cs_n  = 1'b1;  sw_rd_n  = 1'b1;
        hex_cs_n = 1'b1;  hex_wr_n = 1'b1;  hex_wdata = 32'd0;
    end
endtask

// Ghi 1 thanh ghi Timer (IOWR_ALTERA_AVALON_TIMER_xxx)
task timer_write;
    input [2:0]  a;
    input [15:0] d;
    begin
        @(negedge clk);
        t_addr = a;  t_wdata = d;  t_cs = 1'b1;  t_write_n = 1'b0;
        @(negedge clk);
        t_cs = 1'b0;  t_write_n = 1'b1;
    end
endtask

// Doc 1 thanh ghi Timer (IORD_ALTERA_AVALON_TIMER_xxx)
task timer_read;
    input  [2:0]  a;
    output [15:0] d;
    begin
        @(negedge clk);
        t_addr = a;  t_cs = 1'b1;
        @(negedge clk);              // readdata duoc thanh ghi o canh len
        d = t_rdata;
        t_cs = 1'b0;
    end
endtask

// Doc Switches: IORD(SWITCHES_0_BASE, 0)
task sw_read;
    output [31:0] d;
    begin
        @(negedge clk);
        sw_cs_n = 1'b0;  sw_rd_n = 1'b0;
        @(negedge clk);              // readWaitTime = 1
        @(negedge clk);
        d = sw_rdata;
        sw_cs_n = 1'b1;  sw_rd_n = 1'b1;
    end
endtask

// Ghi Hex_Display: IOWR(HEX_DISPLAY_0_BASE, 0, bcd)
task hex_write;
    input [31:0] d;
    begin
        @(negedge clk);
        hex_wdata = d;  hex_cs_n = 1'b0;  hex_wr_n = 1'b0;
        @(negedge clk);
        hex_cs_n = 1'b1;  hex_wr_n = 1'b1;
    end
endtask

// ==============================================
// CPU MO HINH: chuong trinh giong source.c
// ==============================================
integer    hh, mm, ss;          // g_time
integer    tick_count;          // g_tick_count (ISR tang)
integer    ticks_done;          // g_ticks_done
reg        setting;             // g_setting (1 = che do stop/chinh)
reg        changed;
reg [31:0] sw_val;
reg [15:0] dummy;

function [31:0] clamp;
    input [31:0] v;
    input [31:0] mx;
    begin
        clamp = (v > mx) ? mx : v;
    end
endfunction

task timer_stop;
    begin
        timer_write(3'd1, 16'h0008);               // control = STOP
        timer_write(3'd0, 16'h0000);               // status  = 0 -> xoa TO
    end
endtask

task timer_start;
    begin
        timer_stop;
        timer_write(3'd2, TICK_PERIOD[15:0]);      // periodl -> dung + nap lai
        timer_write(3'd3, TICK_PERIOD[31:16]);     // periodh
        timer_write(3'd1, 16'h0007);               // control = CONT | ITO | START
    end
endtask

task timer_isr;
    begin
        timer_write(3'd0, 16'h0000);               // xoa TO -> irq = 0
        timer_read (3'd0, dummy);                  // doc lai status
        tick_count = tick_count + 1;
    end
endtask

task clock_tick;
    begin
        ss = ss + 1;
        if (ss == 60) begin
            ss = 0;  mm = mm + 1;
            if (mm == 60) begin
                mm = 0;  hh = hh + 1;
                if (hh == 24) hh = 0;
            end
        end
    end
endtask

task hex_show;
    reg [31:0] bcd;
    begin
        bcd = ((hh/10) << 20) | ((hh%10) << 16) |
              ((mm/10) << 12) | ((mm%10) <<  8) |
              ((ss/10) <<  4) |  (ss%10);
        hex_write(bcd);
    end
endtask

task clock_poll;
    begin
        changed = 1'b0;
        sw_read(sw_val);
        if (sw_val[9]) begin
            // ---------- CHE DO STOP (chinh gio) ----------
            if (!setting) begin
                setting = 1'b1;
                timer_stop;
                changed = 1'b1;
                $display("%0t ns   CPU: SW9=1 -> STOP Timer, vao che do chinh", $time);
            end
            if (sw_val[8] && hh != clamp(sw_val[5:0], 23)) begin
                hh = clamp(sw_val[5:0], 23);  changed = 1'b1;
                $display("%0t ns   CPU: SW8=1 -> nap GIO  = %0d", $time, hh);
            end
            if (sw_val[7] && mm != clamp(sw_val[5:0], 59)) begin
                mm = clamp(sw_val[5:0], 59);  changed = 1'b1;
                $display("%0t ns   CPU: SW7=1 -> nap PHUT = %0d", $time, mm);
            end
            if (sw_val[6] && ss != clamp(sw_val[5:0], 59)) begin
                ss = clamp(sw_val[5:0], 59);  changed = 1'b1;
                $display("%0t ns   CPU: SW6=1 -> nap GIAY = %0d", $time, ss);
            end
        end
        else begin
            // ---------- CHE DO RUN ----------
            if (setting) begin
                setting    = 1'b0;
                ticks_done = tick_count;
                timer_start;
                changed    = 1'b1;
                $display("%0t ns   CPU: SW9=0 -> nap lai period, START Timer", $time);
            end
            while (ticks_done != tick_count) begin
                ticks_done = ticks_done + 1;
                clock_tick;
                changed = 1'b1;
            end
        end
        if (changed) hex_show;
    end
endtask

initial
begin
    bus_idle;
    hh = 0;  mm = 0;  ss = 0;
    tick_count = 0;  ticks_done = 0;  setting = 1'b0;

    @(posedge reset_n);
    hex_show;
    timer_start;
    $display("%0t ns   CPU: timer_start -> Timer chay, ngat moi %0d chu ky", $time, TICK_PERIOD+1);

    forever begin
        if (t_irq) timer_isr;      // Nios II nhan ngat giua cac lenh
        clock_poll;                // vong lap while(1) trong main()
    end
end

// ==============================================
// KICH BAN GAT CONG TAC + KIEM TRA
//   SW = {SW9, SW8, SW7, SW6, SW5..SW0}
// ==============================================
integer errors;

task expect_hex;
    input [6:0] h;
    input [6:0] m;
    input [6:0] s;
    begin
        if (disp_hh == h && disp_mm == m && disp_ss == s)
            $display("%0t ns   KIEM TRA DUNG: HEX = %0d%0d:%0d%0d:%0d%0d",
                     $time, dig5, dig4, dig3, dig2, dig1, dig0);
        else begin
            errors = errors + 1;
            $display("%0t ns   KIEM TRA SAI : HEX = %0d%0d:%0d%0d:%0d%0d, mong doi %0d:%0d:%0d",
                     $time, dig5, dig4, dig3, dig2, dig1, dig0, h, m, s);
        end
    end
endtask

initial
begin
    errors = 0;
    SW = 10'd0;
    @(posedge reset_n);

    // 1) Chay tu 00:00:00 khoang 5.5 giay
    #(5*SEC + SEC/2);
    expect_hex(0, 0, 5);

    // 2) SW9 = 1: Timer dung, dong ho dung yen 2 giay
    SW = {4'b1000, 6'd0};
    #(2*SEC);
    expect_hex(0, 0, 5);

    // 3) Chinh gio 23:59:50
    SW = {4'b1000, 6'd23};  #(SEC/4);   // dat gia tri truoc
    SW = {4'b1100, 6'd23};  #(SEC/2);   // bat SW8 -> GIO  = 23
    SW = {4'b1000, 6'd59};  #(SEC/4);
    SW = {4'b1010, 6'd59};  #(SEC/2);   // bat SW7 -> PHUT = 59
    SW = {4'b1000, 6'd50};  #(SEC/4);
    SW = {4'b1001, 6'd50};  #(SEC/2);   // bat SW6 -> GIAY = 50
    SW = {4'b1000, 6'd50};  #(SEC/4);
    expect_hex(23, 59, 50);

    // 4) SW9 = 0: chay lai, giay dau tien du 1 s
    SW = 10'd0;
    #(SEC - SEC/10);   expect_hex(23, 59, 50);  //  0.9 s: chua tang
    #(SEC/2 + SEC/10); expect_hex(23, 59, 51);  //  1.5 s: da tang 1

    // 5) Tran ngay: 23:59:59 -> 00:00:00
    #(8*SEC);          expect_hex(23, 59, 59);  //  9.5 s
    #(SEC);            expect_hex(0, 0, 0);     // 10.5 s: tran gio, phut, giay
    #(3*SEC);          expect_hex(0, 0, 3);     // 13.5 s

    if (errors == 0)
        $display("===== KET QUA: TAT CA KIEM TRA DEU DUNG =====");
    else
        $display("===== KET QUA: %0d KIEM TRA SAI =====", errors);
    $stop;
end

endmodule
