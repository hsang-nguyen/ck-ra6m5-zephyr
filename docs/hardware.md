# Phần cứng CK-RA6M5 v1: bảng chân

Nguồn: schematic D018162_04 rev 3.10 (`reference/ck-ra6m5-v1-schematic.pdf` trong workspace, không commit). Cột "Trang" là số trang trong schematic.

Bảng này được trích từ bản text của PDF, nên phần bảng có thể bị vỡ. **Trước khi đưa chân nào vào `.dts`, mở PDF kiểm lại**, rồi điền cột "Đã xác nhận":

- `sch`: đã đối chiếu với bản vẽ PDF
- `board`: đã chạy đúng trên board thật
- `?`: chưa kiểm

## MCU và clock

| Mục | Giá trị | Trang | Đã xác nhận |
| --- | --- | --- | --- |
| MCU | R7FA6M5BH3CFC, Cortex-M33, LQFP176 | 2 | ? |
| XTAL chính | 24.000 MHz, X1 trên P212 (EXTAL) / P213 (XTAL). **X1, C18, C19 đều ghi DNF** → board dùng HOCO 20 MHz làm nguồn PLL | 3 | sch, board (đã kiểm mắt thường: pad X1 trống) |
| Sub-clock | 32.768 kHz, X2 trên XCIN/XCOUT. Chỉ C20/C21 ghi DNF, X2 không ghi DNF. Chưa bật trong DTS | 3 | sch |
| Reset | RESET#, nút S1 | 5 | ? |
| Boot mode | P201/MD | 5, 7 | ? |

## Console và debug

| Chức năng | Chân | Ghi chú | Trang | Đã xác nhận |
| --- | --- | --- | --- | --- |
| SCI5 TXD5 | P501 | → RL78G1C (USB-serial, J20) | 15 | ? |
| SCI5 RXD5 | P502 | ← RL78G1C | 15 | ? |
| SCI5 RTS5 | P508 | Không cần cho console | 15 | ? |
| SCI5 CTS5 | P500 | Không cần cho console | 15 | ? |
| SWDIO | P108 | J-Link OB (S124), USB J14 | 7 | ? |
| SWCLK | P300 | | 7 | ? |
| SWO / TDO | P109 | | 7 | ? |
| TDI | P110 | | 7 | ? |

Jumper J16: cắm khi dùng JTAG ngoài (giữ S124 ở reset). Jumper J15 nối chân MD của RA6M5 vào debugger. User manual v1 tự mâu thuẫn ở điểm này: Table 2 ghi mặc định **Open** ("Enable TrustZone support"), còn Table 4 và Table 6 ghi **Closed** cho chế độ debug on-board. Cứ để nguyên như lúc nhận board. Nếu `west flash` không kết nối được thì thử cắm J15.

Console: user manual v1 không nhắc tới bộ chuyển USB-serial. Theo schematic trang 15, SCI5 (P501/P502) đi qua RL78G1C ra **J20**; J14 chỉ nối với J-Link OB (S124). Cần xác nhận trên board rằng console ra cổng J20.

## 3 cổng USB và bảng Jumper

### 3 cổng Micro-USB (tr.6, 7, 15)

| Cổng | Vị trí | Nối tới | Công dụng | Cấp nguồn cho RA6M5? |
| --- | --- | --- | --- | --- |
| **J14 (`DEBUG1`)** | Mép phải, cạnh RJ45 | S124 (J-Link OB) | Nạp code & debug SWD (`west flash -r jlink`) | **Có** (+5 V qua D2) |
| **J20** | Mép trái phía trên, cạnh D12 | RL78/G1C → SCI5 (`P501`/`P502`) | UART console (115200 8N1) | **Không** (chỉ nuôi riêng RL78) |
| **J13 (`USB FS`)** | Mép trái phía dưới | Trực tiếp `USB_DM`/`USB_DP` của RA6M5 | USB Device / Host của firmware | **Có** nếu J21 đóng |

### Bảng Jumper mặc định (tr.4–7, 10, UM Table 2/4/6/7)

| Jumper | Tín hiệu & mức logic | Mặc định (Debug OB) | Chức năng |
| --- | --- | --- | --- |
| **J2** | `+3V3` → `VCC` của RA6M5 | **Đóng (Closed)** | Đo dòng MCU. **Nếu hở, RA6M5 mất nguồn** dù LED6 trắng vẫn sáng |
| **J11 (`BOOT/MD`)** | `P201/MD` (pull-up R89 22 kΩ): Hở = **1** (3.3 V), Đóng = **0** (GND qua R90 1 kΩ) | **Hở (Open)** (`MD = 1`) | Hở = Normal Boot (chạy Flash); Đóng = SCI/USB Boot mode |
| **J16** | `RES` của S124 (pull-up R32 10 kΩ): Hở = **1**, Đóng = **0** (GND) | **Hở (Open)** | Hở = dùng J-Link OB (J14); Đóng = giữ S124 ở reset để dùng JTAG ngoài (J10) |
| **J15 (`TZ`)** | Nối `P201/MD` của RA6M5 vào `P100` của S124 | **Hở trước** (đóng nếu lỗi kết nối) | UM v1 mâu thuẫn (Table 2 ghi Open, Table 4/6 ghi Closed) |
| **J22 (`FUNC/HOST`)** | Chọn nguồn `USBFS_VBUS` cho J13 | **Đóng 2–3 (`FUNC`)** | 2–3 = USB Device mode; 1–2 = USB Host mode |
| **J21** | Nối `USBFS_VBUS` vào `+5V_USBFS` | **Đóng (Closed)** | Đóng = cấp nguồn từ J13 (bus-powered); Hở = self-powered |
| **J17 (`EXT BATT`)** | Nguồn ngoài +5 V (pin 2 = +5 V, pin 1 = GND) | **Hở (Open)** | Cấp nguồn ngoài / 3 pin AA |
| **J1 / J7** | Đo dòng PMOD1 / PMOD2 (đã nối tắt sẵn bằng R1/R21 0 Ω) | **Hở (Open)** | Header đo dòng mở rộng |

## LED và nút

| Chức năng | Chân | Mức tích cực | Trang | Đã xác nhận |
| --- | --- | --- | --- | --- |
| LED1 đỏ | P610 | Active high | 5 | FSP, sch, UM Table 13 |
| LED3 xanh lá | P609 | Active high | 5 | FSP, sch, UM Table 13 |
| LED4 xanh dương | P601 | Active high | 5 | FSP, sch, UM Table 13 |
| LED2 RGB, kênh R | P602 | Active low (anode chung lên 3.3 V) | 5 | FSP, sch |
| LED2 RGB, kênh G | P603 | Active low | 5 | FSP, sch |
| LED2 RGB, kênh B | P605 | Active low | 5 | FSP, sch |
| Nút user S2 | P804 → `port_irq1` (khớp với `r7fa6m5xh.dtsi`) | Active low, pull-up ngoài R24 10K | 5 | sch |

Mapping LED lấy theo FSP `ra/board/ra6m5_ck/board_leds.c` (repo `renesas/fsp`). Bản text của schematic trang 5 đã ghép nhầm LED1/3/4 với LED2. Mức tích cực lấy từ bản vẽ PDF trang 5. Alias: `led0` = LED1, `led1` = LED3, `led2` = LED4, `sw0` = S2.

Lưu ý: FSP có hai BSP riêng là `ra6m5_ck` (v1) và `ra6m5_ck_v2`. Nhìn silkscreen trên board để chắc mình đang có v1.

Cột "Đã xác nhận" có thêm giá trị `FSP`: đã đối chiếu với BSP chính thức của Renesas.

## I2C0 (bus cảm biến)

SCL0 = **P400**, SDA0 = **P401**. Pull-up ngoài 1.5 kΩ (R15/R16, trang 12).

| Thiết bị | Địa chỉ 7-bit | INT | Reset | Driver Zephyr | Trang | Đã xác nhận |
| --- | --- | --- | --- | --- | --- | --- |
| HS3001 (nhiệt độ/độ ẩm) | 0x44 | – | – | `hs300x` có sẵn | 12 | ? |
| **OB1203** (light/prox/PPG) | **0x53** | **P403 (IRQ14, khớp `port_irq14` trong dtsi)** | – | **chưa có → viết** | 12 | ? |
| ZMOD4410 (khí trong nhà) | 0x32 | P402 (IRQ4) | P307 | không (cần thư viện đóng) | 13 | ? |
| ZMOD4510 (khí ngoài trời) | 0x33 | P404 (IRQ15) | P306 | không (cần thư viện đóng) | 13 | ? |
| ICP-10101 (áp suất) | 0x63 | – | – | `icp101xx` có sẵn | 14 | ? |
| ICM-20948 (IMU 9 trục) | 0x68 | P008 (IRQ12, qua transistor TR1 đổi mức) | – | `icm20948` có sẵn | 14 | ? |

ICP-10101 và ICM-20948 chạy ở 1.8 V, nằm sau level shifter ISL33003 (U6). Nếu `i2c scan` không thấy 0x63/0x68 thì kiểm level shifter và nguồn 1.8 V trước.

## USB Full-Speed (J13)

| Chức năng | Chân | Trang | Đã xác nhận |
| --- | --- | --- | --- |
| USB_DM / USB_DP | chân chuyên dụng 46 / 47 | 3, 6 | ? |
| USBFS_VBUS | P407 | 6 | ? |
| VBUSEN (host mode) | P615 | 6 | ? |
| OVRCURA | PA08 | 6 | ? |

Jumper J22: 2-3 = device mode (mặc định), 1-2 = host mode.

## Ethernet (ICS1894, RMII)

PHY address `0101` = 5. REF_CLK lấy từ bộ dao động OSC2.

| Tín hiệu | Chân | Tín hiệu | Chân |
| --- | --- | --- | --- |
| REF_CLK | P701 | TXEN | P405 |
| TXD0 | P700 | TXD1 | P406 |
| RXD0 | P702 | RXD1 | P703 |
| CRS_DV | P705 | RX_ER | P704 |
| MDIO | P211 | MDC | P214 |
| ENET_RST# | P210 | ENET_INT | P803 (IRQ2) |
| LINK_STATUS | P208 | | |

## Microphone I2S (SSIE0, trang 11)

| Tín hiệu | Chân |
| --- | --- |
| SSIE0_SCK | P112 |
| SSIE0_WS | P113 |
| SSIE0_RXD | P114 |

Hai mic SPH0645 (U13, U14).

## Header mở rộng (dùng cho loopback test và thiết bị ngoài)

### PMOD1 (J4): SCI9 / SPI A
P205 SS/CTS9, P203 MOSI/TXD9, P202 MISO/RXD9, P204 SCK, P005 IRQ10, P311 RESET, P206, P207. I2C: P512 SCL1, P511 SDA1.

### PMOD2 (J5): SCI0 / SPI B
P413 SS/CTS0, P411 MOSI/TXD0, P410 MISO/RXD0, P412 SCK, P004 IRQ9, P409 RESET, P414, P708. I2C: P614 SCL7, P613 SDA7 (SCI7 ở chế độ simple I2C, không phải IIC).

### Arduino Uno (J3, J6, J8, J9)
- I2C: P512 SCL1, P511 SDA1 (IIC1, dùng chung với PMOD1).
- SPI: D13 SCK P504, D12 MISO P505, D11 MOSI P506, D10 SS P503.
- D9 P608, D8 P611, D1/TX P707 (TXD3), D0/RX P706 (RXD3).
- D2..D7, A0..A5: bản text bị vỡ, xem PDF trang 9.

Loopback GPIO cho `tests/drivers/gpio/gpio_basic_api`: **J5 chân 9 = P414** (GPIO/SSLB1, ngắt IRQ9) nối với **J5 chân 10 = P708** (GPIO/SSLB3). Đã xác nhận theo schematic trang 10 ("Pmod pin sequence"), chưa xác nhận trên board. P414 là đầu vào (`in-gpios`, `port_irq9`), P708 là đầu ra. Overlay: `tests/boards/ck_ra6m5/overlays/gpio_loopback.overlay`.

Lưu ý: P004 (J5 chân 7) cũng là IRQ9. Không dùng hai chân này cùng lúc.

## Không có trên v1

- Flash QSPI/OSPI ngoài: dùng code flash nội (`renesas,ra-flash-hp-controller`).
- CAN transceiver.
