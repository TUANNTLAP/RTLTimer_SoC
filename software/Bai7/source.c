/*
 * source.c - Bai 7: BAO CAO THUC HANH
 * Dong ho so HH:MM:SS dung Interval Timer + SW + HEX tren DE10-Standard
 * SW, HEX dung component Verilog tu viet (New Component), khong dung PIO:
 *   Switches_0    : doc SW9..SW0        -> IORD(SWITCHES_0_BASE, 0)
 *   Hex_Display_0 : ghi 6 so BCD        -> IOWR(HEX_DISPLAY_0_BASE, 0, bcd)
 *                   phan cung tu giai ma ra LED 7 doan
 *
 *   HEX5 HEX4 = gio  (00-23)
 *   HEX3 HEX2 = phut (00-59)
 *   HEX1 HEX0 = giay (00-59)
 *
 * CACH CHINH DONG HO (sinh vien tu quy dinh):
 *   SW9 = 0 : CHE DO CHAY  - Timer ngat moi 1 s, dong ho tang 1 giay.
 *   SW9 = 1 : CHE DO CHINH - Timer bi STOP, dong ho dung yen.
 *       SW5..SW0 : gia tri can nap, dang nhi phan (0..63)
 *       SW8 = 1  : nap gia tri vao GIO   (lon hon 23 thi lay 23)
 *       SW7 = 1  : nap gia tri vao PHUT  (lon hon 59 thi lay 59)
 *       SW6 = 1  : nap gia tri vao GIAY  (lon hon 59 thi lay 59)
 *   Gat SW9 ve 0 : nap lai chu ky va START Timer -> dong ho chay tiep tu
 *                  gia tri vua chinh, giay dau tien dai du 1 s.
 *   KEY0         : reset ca he thong, dong ho ve 00:00:00.
 *
 * Vi du chinh 23:59:50 de xem tran ngay:
 *   SW9=1 -> SW5..0=010111 (23), bat SW8 roi tat
 *         -> SW5..0=111011 (59), bat SW7 roi tat
 *         -> SW5..0=110010 (50), bat SW6 roi tat
 *   SW9=0 -> 23:59:51 ... 23:59:59 -> 00:00:00
 */

#include <stdint.h>
#include "io.h"
#include "system.h"
#include "altera_avalon_timer_regs.h"
#include "altera_avalon_jtag_uart_regs.h"
#include "sys/alt_irq.h"

#define TIMER_PERIOD   (50000000u - 1u)   /* clock 50 MHz -> ngat moi 1 s */

#define SW_MODE_SET    (1u << 9)          /* SW9: 1 = che do stop   */
#define SW_SEL_HOUR    (1u << 8)          /* SW8: chon GIO           */
#define SW_SEL_MIN     (1u << 7)          /* SW7: chon PHUT          */
#define SW_SEL_SEC     (1u << 6)          /* SW6: chon GIAY          */
#define SW_VALUE_MSK   (0x3Fu)            /* SW5..SW0: gia tri nap   */
#define SW_ALL_MSK     (0x3FFu)


/* Thanh ghi cua component tu viet (offset tinh theo word) */
#define SW_REG_DATA    0                  /* Switches_0   : bit [9:0] = SW     */
#define HEX_REG_BCD    0                  /* Hex_Display_0: 6 so BCD, 4 bit/so */

typedef struct {
    unsigned int hour;
    unsigned int min;
    unsigned int sec;
} hms_t;


static volatile unsigned int g_tick_count = 0;

static hms_t        g_time       = {0, 0, 0};
static unsigned int g_ticks_done = 0;   /* so tick main da xu ly     */
static int          g_setting    = 0;   /* 1 = dang o che do stop    */

/* TIMER */
static void timer_stop(void)
{
    IOWR_ALTERA_AVALON_TIMER_CONTROL(TIMER_0_BASE,
        ALTERA_AVALON_TIMER_CONTROL_STOP_MSK);
    IOWR_ALTERA_AVALON_TIMER_STATUS(TIMER_0_BASE, 0);
}

static void timer_start(void)
{
    timer_stop();
    /* Ghi periodl/periodh -> bo dem duoc nap lai tu dau chu ky */
    IOWR_ALTERA_AVALON_TIMER_PERIODL(TIMER_0_BASE, TIMER_PERIOD & 0xFFFFu);
    IOWR_ALTERA_AVALON_TIMER_PERIODH(TIMER_0_BASE, TIMER_PERIOD >> 16);
    IOWR_ALTERA_AVALON_TIMER_CONTROL(TIMER_0_BASE,
        ALTERA_AVALON_TIMER_CONTROL_CONT_MSK  |   /* dem lien tuc   */
        ALTERA_AVALON_TIMER_CONTROL_ITO_MSK   |   /* cho phep ngat  */
        ALTERA_AVALON_TIMER_CONTROL_START_MSK);   /* bat dau dem    */
}

static void timer_isr(void *context)
{
    (void)context;
    IOWR_ALTERA_AVALON_TIMER_STATUS(TIMER_0_BASE, 0);
    (void)IORD_ALTERA_AVALON_TIMER_STATUS(TIMER_0_BASE);
    g_tick_count++;
}

/* DONG HO */
static void clock_tick(hms_t *t)
{
    if (++t->sec < 60u)  return;
    t->sec = 0;
    if (++t->min < 60u)  return;
    t->min = 0;
    if (++t->hour < 24u) return;
    t->hour = 0;
}

static unsigned int clamp(unsigned int v, unsigned int max)
{
    return (v > max) ? max : v;
}

/* HIEN THI */
static void hex_show(const hms_t *t)
{
    /* Dong goi 6 so BCD: [3:0]=HEX0 ... [23:20]=HEX5, ghi 1 lan cho ca 6 LED */
    unsigned int bcd =
        ((t->hour / 10u) << 20) | ((t->hour % 10u) << 16) |
        ((t->min  / 10u) << 12) | ((t->min  % 10u) <<  8) |
        ((t->sec  / 10u) <<  4) |  (t->sec  % 10u);
    IOWR(HEX_DISPLAY_0_BASE, HEX_REG_BCD, bcd);
}

static void console_puts(const char *s, int len)
{
    unsigned int space =
        (IORD_ALTERA_AVALON_JTAG_UART_CONTROL(JTAG_UART_0_BASE)
         & ALTERA_AVALON_JTAG_UART_CONTROL_WSPACE_MSK)
        >> ALTERA_AVALON_JTAG_UART_CONTROL_WSPACE_OFST;
    int i;

    if (space < (unsigned int)len) return;
    for (i = 0; i < len; i++)
        IOWR_ALTERA_AVALON_JTAG_UART_DATA(JTAG_UART_0_BASE, s[i]);
}

static int put2(char *p, unsigned int v)
{
    p[0] = (char)('0' + v / 10u);
    p[1] = (char)('0' + v % 10u);
    return 2;
}

static void console_show(const hms_t *t, int setting)
{
    static const char tag[] = "[CHINH] ";
    char buf[24];
    int n = 0, i;

    if (setting)
        for (i = 0; tag[i] != '\0'; i++) buf[n++] = tag[i];
    n += put2(&buf[n], t->hour);  buf[n++] = ':';
    n += put2(&buf[n], t->min);   buf[n++] = ':';
    n += put2(&buf[n], t->sec);   buf[n++] = '\n';
    console_puts(buf, n);
}

/* VONG LAP CHINH */
static void clock_poll(void)
{
    unsigned int sw = IORD(SWITCHES_0_BASE, SW_REG_DATA) & SW_ALL_MSK;
    unsigned int v  = sw & SW_VALUE_MSK;
    hms_t before    = g_time;
    int mode_changed = 0;

    if (sw & SW_MODE_SET) {
        /* ---------- CHE DO STOP ---------- */
        if (!g_setting) {
            g_setting = 1;
            timer_stop();
            mode_changed = 1;
        }
        if (sw & SW_SEL_HOUR) g_time.hour = clamp(v, 23u);
        if (sw & SW_SEL_MIN)  g_time.min  = clamp(v, 59u);
        if (sw & SW_SEL_SEC)  g_time.sec  = clamp(v, 59u);
    } else {
        /* ---------- CHE DO RUN ---------- */
        if (g_setting) {
            g_setting = 0;
            g_ticks_done = g_tick_count;
            timer_start();
            mode_changed = 1;
        }
        while (g_ticks_done != g_tick_count) {
            g_ticks_done++;
            clock_tick(&g_time);
        }
    }

    if (mode_changed ||
        before.hour != g_time.hour ||
        before.min  != g_time.min  ||
        before.sec  != g_time.sec) {
        hex_show(&g_time);
        console_show(&g_time, g_setting);
    }
}

int main(void)
{
    static const char banner[] = "Bai 7 - Dong ho Nios II (SW9: run/stop)\n";

    hex_show(&g_time);
    console_puts(banner, (int)sizeof(banner) - 1);
    console_show(&g_time, 0);

    alt_ic_isr_register(TIMER_0_IRQ_INTERRUPT_CONTROLLER_ID, TIMER_0_IRQ,
                        timer_isr, (void *)0, (void *)0);
    timer_start();

    while (1)
        clock_poll();

    return 0;
}
