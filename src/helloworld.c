#include <stdio.h>
#include <stdint.h>
#include "xil_io.h"
#include "xparameters.h"

/* =========================================================
 *  TICK TIMER IP (AXI-Lite)
 *  - tick = 1ms
 *  - COUNT = 32-bit system time (ms)
 * ========================================================= */

// sửa đúng base address theo xparameters.h của bạn
#define TICK_BASE   XPAR_TICK_TIMER_0_S00_AXI_BASEADDR

#define REG_CTRL    0x00u
#define REG_PERIOD  0x04u
#define REG_COUNT   0x08u
#define REG_STATUS  0x0Cu

static inline void tick_write(uint32_t off, uint32_t val){
    Xil_Out32(TICK_BASE + off, val);
}

static inline uint32_t tick_read(uint32_t off){
    return Xil_In32(TICK_BASE + off);
}

// Khởi tạo tick 1ms @100MHz
static void tick_init_1ms(void){
    tick_write(REG_PERIOD, 100000u); // 100MHz / 1000
    tick_write(REG_CTRL,   0x2);     // CLR
    tick_write(REG_CTRL,   0x1);     // EN
}

// Đọc thời gian hiện tại (ms)
static inline uint32_t tick_ms(void){
    return tick_read(REG_COUNT);
}

// Kiểm tra đã trôi qua ms hay chưa (wrap-safe)
static inline int tick_elapsed(uint32_t start, uint32_t ms){
    return (uint32_t)(tick_ms() - start) >= ms;
}

/* =========================================================
 *  BUTTON (AXI GPIO)
 * ========================================================= */

#define GPIO_BASE   XPAR_AXI_GPIO_0_BASEADDR
#define GPIO_DATA   0x00u

static inline uint32_t button_read(void){
    return Xil_In32(GPIO_BASE + GPIO_DATA) & 0xF; // 4 nút
}

/* =========================================================
 *  Chờ sự kiện bấm nút + debounce
 *  → trả về timestamp (ms)
 * ========================================================= */
static uint32_t wait_button_event(void){
    // chờ nhấn
    while (button_read() == 0) {}
    uint32_t t_press = tick_ms();

    // chờ nhả
    while (button_read() != 0) {}

    // debounce 20ms
    uint32_t t0 = tick_ms();
    while (!tick_elapsed(t0, 20)) {}

    return t_press;
}

/* =========================================================
 *  DEMO 2: DOUBLE-CLICK
 *  - 2 lần bấm trong <= 250ms
 * ========================================================= */
static void demo_double_click(uint32_t t_now){
    static uint8_t  has_last = 0;
    static uint32_t last_t   = 0;

    if (has_last && (uint32_t)(t_now - last_t) <= 250){
        printf("[%lu ms] DOUBLE CLICK (dt=%lu ms)\r\n",
               (unsigned long)t_now,
               (unsigned long)(t_now - last_t));
        has_last = 0;
    } else {
        printf("[%lu ms] SINGLE click\r\n", (unsigned long)t_now);
        has_last = 1;
        last_t = t_now;
    }
}

/* =========================================================
 *  DEMO 3: I2C TIMEOUT (GIẢ LẬP)
 *  - dùng tick để timeout
 * ========================================================= */
static void demo_i2c_timeout(uint32_t timeout_ms){
    uint32_t t0 = tick_ms();
    printf("[%lu ms] I2C(fake): START\r\n", (unsigned long)t0);

    // giả lập I2C bị treo
    while (1){
        if (tick_elapsed(t0, timeout_ms)){
            uint32_t now = tick_ms();
            printf("[%lu ms] I2C(fake): TIMEOUT after %lu ms\r\n",
                   (unsigned long)now,
                   (unsigned long)(now - t0));
            return;
        }
    }
}

/* =========================================================
 *  MAIN
 * ========================================================= */
int main(){
    tick_init_1ms();

    printf("\r\n=== TICK TIMER IP DEMO ===\r\n");
    printf("Tick = 1ms, COUNT = 32-bit system time\r\n");
    printf("Press button to generate events\r\n");
    printf("- Log event with timestamp\r\n");
    printf("- Double click (<=250ms)\r\n");
    printf("- Fake I2C timeout (20ms)\r\n\r\n");

    while (1){
        uint32_t t = wait_button_event();

        // DEMO 1: log sự kiện
        printf("[%lu ms] Button event\r\n", (unsigned long)t);

        // DEMO 2: double-click
        demo_double_click(t);

        // DEMO 3: timeout I2C
        demo_i2c_timeout(20);
    }
}
