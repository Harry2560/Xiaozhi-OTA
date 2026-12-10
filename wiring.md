# Universal DeskBox 现有模块接线图（EDA 板 + 固件核对版）

依据：当前嘉立创 EDA PCB（16 个元件 / 49 个网络 / 171 个焊盘）＋ `xiaozhi-esp32-music-wechat` 实际固件。  
板型：`BREAD_COMPACT_WIFI_LCD`；屏幕丝印：`1.8-inch 8-pin OLED`；固件当前预设：`ST7789 240×280`。  
下文所有“ESP32-S3 引脚位”指 ESP32-S3-DevKitC-1 排针上的网络；`H1/H2` 是内侧模块座，`H11/H22` 是外侧排针，**同网络并联**。

---

## 一、板位号速查

| EDA 位号 | 板上模块 | 网络 / 去向 |
|---|---|---|
| `U3` | INMP441 麦克风 | `GND / GPIO4 / GPIO5 / GPIO6 / 3V3 / GND` |
| `U2` | MAX98357A 功放 | `GPIO7 / GPIO15 / GPIO16 / SPEAKER+ / SPEAKER-`，电源 `3V3/GND` |
| `8P` | 1.8 寸 8 针 OLED / 屏幕座 | `GPIO42 / GPIO41 / GPIO40 / GPIO45 / GPIO47 / GPIO21 / 3V3 / GND` |
| `U35` | BOOT 按键 | `GPIO0 ↔ GND` |
| `U34` | RST / EN 按键 | `RST ↔ GND` |
| `U1` | 轻触按键（板丝印 `Volume +`） | `GPIO39 ↔ GND` |
| `U4` | 轻触按键（板丝印 `Volume -`） | `GPIO38 ↔ GND` |
| `U36` | 5V 充放电模块 | `B+ / B- / POW / GND`，无 ESP GPIO |
| `开关` | 自锁电源开关 | `POW → 5V_IN` |
| `4p` | 电源排针 | `5V_IN / 3V3`，另两脚空 |
| `+ SPK2 -` | 板载喇叭座 | `LABA+ / SPEAKER-` |
| `PJ-342` | 耳机插座 | `SPEAKER+ / SPEAKER- / LABA+ / YP2 / YP6` |
| `H1 / H11` | 左侧排针（内 / 外） | 22 脚，见附录 |
| `H2 / H22` | 右侧排针（内 / 外） | 22 脚，见附录 |

板上**没有**红外模块、DHT11 温湿度模块、RGB 灯带或 LAMP 驱动元件；这些只以 GPIO 网络形式引到排针。

---

## 二、一页速查：接到 ESP32-S3 的引脚位

| 模块 | 接到 ESP32-S3 的引脚位 | 板上依据 | 说明 |
|---|---|---|---|
| INMP441 麦克风 | WS=**GPIO4**，SCK=**GPIO5**，SD=**GPIO6** | `U3`  pad2/3/4 | I2S 输入；pad1=LR（板上接 GND 选左声道），pad5=3V3，pad6=GND |
| MAX98357A 功放 | DIN=**GPIO7**，BCLK=**GPIO15**，LRCK=**GPIO16** | `U2`  pad5/6/7 | 输出 `SPEAKER+/-` 去喇叭链路 |
| 1.8 寸 8P 屏幕 | SCL=**GPIO21**，SDA=**GPIO47**，RST=**GPIO45**，DC=**GPIO40**，CS=**GPIO41**，BLK=**GPIO42** | `8P`  pad6/5/4/3/2/1 | 丝印顺序从右往左读；**VCC/VDD 接 3.3V，不接 5V**；**GND 接全板地** |
| BOOT 按键 | **GPIO0** | `U35` | 一端 GPIO0，一端 GND |
| RST 按键 | **RST / EN** | `U34` | 一端 RST，一端 GND |
| 音量键 SW1 | **GPIO39** | `U1` | 板丝印 `Volume +`，固件为 `VOLUME_DOWN`（短按+ / 长按-） |
| 音量键 SW2 | **GPIO38** | `U4` | 板丝印 `Volume -`，固件为 `VOLUME_UP` |
| 红外学习/发射模块 | UART2：TX=**GPIO11**，RX=**GPIO12** | 仅 `H1/H11` 17/18 脚 | 板上无元件，需外接并交叉接 |
| DHT11 温湿度 | DATA=**GPIO8**（默认） | 仅 `H1/H11` 12 脚 | 板上无元件，DATA 需 4.7kΩ 上拉 |
| 喇叭 | 不接 ESP GPIO | `U2 → PJ-342 → SPK2` | 由 MAX98357A 驱动 |
| 充放电模块 | **无 GPIO** | `U36` | 只供电 / 充电，固件不读充电状态 |
| 板载 WS2812 | **GPIO48**（固件定义） | 仅 `H2/H22` 16 脚有网络 | EDA 板上无独立灯元件 |
| 外接 WS2812 灯带 | **GPIO17**（默认，NVS 可改） | 仅 `H1/H11` 10 脚 | 板上无元件 |
| LAMP 输出 | **GPIO18** | 仅 `H1/H11` 11 脚 | 板上无继电器/驱动元件 |

---

## 三、逐模块接线

### 1. INMP441 麦克风接 ESP32-S3 引脚位（EDA 位号 `U3`）

| U3 焊盘 | 网络 / 信号 | 接到 ESP32-S3 | 固件定义 |
|---|---|---|---|
| pad1 | GND / LR | GND | LR 接 GND = 左声道；板上固定接法 |
| pad2 | GPIO4 / WS | **GPIO4** | `AUDIO_I2S_MIC_GPIO_WS=4` |
| pad3 | GPIO5 / SCK | **GPIO5** | `AUDIO_I2S_MIC_GPIO_SCK=5` |
| pad4 | GPIO6 / SD | **GPIO6** | `AUDIO_I2S_MIC_GPIO_DIN=6` |
| pad5 | 3V3 / VDD | 3.3V | 不要接 5V |
| pad6 | GND | GND | 共地 |

I2S 输入，采样率 16000 Hz。**INMP441 的 1 脚是 LR，不是 GND；6 脚才是 GND。** 板上 pad1(LR) 接 GND，选择左声道，固件也只读左时隙，不通过 GPIO 控制 L/R。

### 2. MAX98357A 功放接 ESP32-S3 引脚位（EDA 位号 `U2`）

| U2 焊盘 | 网络 / 信号 | 接到 ESP32-S3 | 固件定义 |
|---|---|---|---|
| pad1 | 3V3 / Vin | 3.3V | 功放电源 |
| pad2 | GND | GND | 地 |
| pad3 | 3V3 / SD | 3.3V | SD 拉高，功放常开；固件未控制 |
| pad4 | GND / GAIN | GND | GAIN 接 GND，增益由硬件设定；固件未控制 |
| pad5 | GPIO7 / DIN | **GPIO7** | `AUDIO_I2S_SPK_GPIO_DOUT=7` |
| pad6 | GPIO15 / BCLK | **GPIO15** | `AUDIO_I2S_SPK_GPIO_BCLK=15` |
| pad7 | GPIO16 / LRC | **GPIO16** | `AUDIO_I2S_SPK_GPIO_LRCK=16` |
| pad8 | SPEAKER+ | 不接 ESP32 | 去耳机座 / 喇叭链路 |
| pad9 | SPEAKER- | 不接 ESP32 | 去喇叭座 |

I2S 输出，采样率 24000 Hz，单声道。板上 **3 脚 SD 接 3V3（常开）**、**4 脚 GAIN 接 GND**，两者都不占 ESP32 GPIO，不是“不接”。

### 3. 1.8 寸 8P 屏幕接 ESP32-S3 引脚位（EDA 位号 `8P`）

丝印文字是 `GND  VDD  SCL  SDA  RST  DC  CS  BLK`，但焊盘编号从相反方向数；按焊盘号如下：

| 8P 焊盘 | 丝印名 | 网络 | 接到 ESP32-S3 |
|---|---|---|---|
| pad1 | BLK | GPIO42 | **GPIO42**（背光） |
| pad2 | CS | GPIO41 | **GPIO41** |
| pad3 | DC | GPIO40 | **GPIO40** |
| pad4 | RST | GPIO45 | **GPIO45** |
| pad5 | SDA | GPIO47 | **GPIO47**（MOSI） |
| pad6 | SCL | GPIO21 | **GPIO21**（CLK） |
| pad7 | VDD | 3V3 | 3.3V |
| pad8 | GND | GND | GND |

**屏幕 VCC/VDD 接 3.3V（8P pad7 = 3V3），不要接 5V；GND 接全板地（8P pad8 = GND）。**

对应固件：`DISPLAY_CLK_PIN=21`、`MOSI=47`、`DC=40`、`RST=45`、`CS=41`、`BACKLIGHT=42`；SPI3，40MHz，Mode 0。当前预设 `240×280`（`config.h:116-125`，`OFFSET_Y=20`，`INVERT_COLOR=true`）。`MISO` 未使用。

### 4. 按键接 ESP32-S3 引脚位

4 脚轻触按键的 pad1/pad2 同网络，pad3/pad4 同为 GND。

| 位号 | 板丝印 | 网络 | ESP32-S3 引脚位 | 固件功能 |
|---|---|---|---|---|
| `U35` | BOOT | GPIO0 / GND | **GPIO0** | `BOOT_BUTTON_GPIO=0` |
| `U34` | RST | RST / GND | **RST / EN** | 复位键 |
| `U1` | Volume + | GPIO39 / GND | **GPIO39** | `VOLUME_DOWN_BUTTON_GPIO=39`，注释为“短按音量+、长按音量-” |
| `U4` | Volume - | GPIO38 / GND | **GPIO38** | `VOLUME_UP_BUTTON_GPIO=38` |

注意：板丝印 `Volume + / Volume -` 与固件的 `VOLUME_UP / VOLUME_DOWN` 宏名左右相反。实际行为以固件为准：`GPIO39` 短按 +、长按 -；`GPIO38` 为音量 +。

### 5. 喇叭链路

| 位置 | 焊盘 | 网络 | 去向 |
|---|---|---|---|
| `U2` 功放 | pad8 | SPEAKER+ | 去 `PJ-342` pad3 / pad4 |
| `U2` 功放 | pad9 | SPEAKER- | 去 `SPK2` pad2 与 `PJ-342` pad2 |
| `+ SPK2 -` 座 | pad1 | LABA+ | 板载喇叭正端（经耳机座触点） |
| `+ SPK2 -` 座 | pad2 | SPEAKER- | 板载喇叭负端 |
| `PJ-342` | pad3 / pad4 | SPEAKER+ | 功放正输出 |
| `PJ-342` | pad5 | LABA+ | 板载喇叭正端 |
| `PJ-342` | pad1 / pad6 | YP2 / YP6 | 耳机座检测/机械脚，未接其他网络 |

喇叭**不直接接 ESP32**；信号链是 `GPIO7/GPIO15/GPIO16 → U2(MAX98357A) → SPEAKER+/SPEAKER- → 耳机座/喇叭座`。

### 6. 充放电模块、电源开关与电源排针

| 位号 | 焊盘 | 网络 | 说明 |
|---|---|---|---|
| `U36`（5V充放电V1.1） | pad1 | 空 | 未接网络 |
| `U36` | pad2 | GND | 地 |
| `U36` | pad3 | B- | 电池负 |
| `U36` | pad4 | B+ | 电池正 |
| `U36` | pad5 | POW | 模块输出，去电源开关 |
| `U36` | pad6 | GND | 地 |
| `开关`（自锁） | pad3 | 5V_IN | 系统 5V 输入 |
| `开关` | pad2 | POW | 充放电模块输出 |
| `4p` | pad1 | 5V_IN | 5V 排针 |
| `4p` | pad2 | 3V3 | 3.3V 排针 |
| `4p` | pad3 / pad4 | 空 | 未接 |

充放电模块**没有接任何 ESP32 GPIO**。固件里也没有 VBAT ADC、CHG / STDBY 检测或电量计定义；当前只能供电，不能显示真实电量/充电状态。

### 7. 红外模块接 ESP32-S3 引脚位

板上没有红外元件，只有排针网络：

| 红外模块引脚 | 接到 ESP32-S3 | 板上位置 |
|---|---|---|
| VCC | 3.3V（或按模块要求） | `H1/H11` pad1 / pad2 |
| GND | GND | `H1/H11` pad22 |
| RXD | **GPIO11**（ESP32 TX） | `H1/H11` pad17 |
| TXD | **GPIO12**（ESP32 RX） | `H1/H11` pad18 |

UART2，115200；TX/RX 交叉接。固件支持的是 UART 红外学习/发射模块，不是裸 VS1838/TSOP 接收头。

### 8. DHT11 温湿度接 ESP32-S3 引脚位

板上没有 DHT11 元件，只有排针网络：

| DHT11 引脚 | 接到 ESP32-S3 | 板上位置 |
|---|---|---|
| VDD | 3.3V | `H1/H11` pad1 / pad2 |
| GND | GND | `H1/H11` pad22 |
| DATA | **GPIO8**（默认） | `H1/H11` pad12 |
| 上拉 | 4.7kΩ → 3.3V | 外接在 DATA 与 3V3 之间 |

DATA 可通过 NVS `dht.gpio` / 网页字段 `dht_gpio` 修改；当前固件只支持 DHT11，不支持 DHT22/AHT/SHT。

### 9. RGB / 灯带 / LAMP（仅固件定义）

| 功能 | ESP32-S3 引脚位 | 板上位置 | 说明 |
|---|---|---|---|
| 板载 WS2812 | **GPIO48** | `H2/H22` pad16 有网络，EDA 无独立灯元件 | `BUILTIN_LED_GPIO=48` |
| 外接 WS2812 灯带 | **GPIO17**（默认，NVS 可改） | `H1/H11` pad10 | 默认 8 颗 |
| LAMP 输出 | **GPIO18** | `H1/H11` pad11 | 普通 GPIO 输出，不是继电器专用脚 |

---

## 四、供电汇总

| 电压 / 网络 | 来源 | 负载 |
|---|---|---|
| `B+ / B-` | 3.7V 电池 | `U36` 充放电模块 |
| `POW` | `U36` 输出 | 自锁开关 pad2 |
| `5V_IN` | 开关 pad3 | ESP32 5V、`4p` pad1、功放/灯带等 5V 负载 |
| `3V3` | ESP32 板载稳压 / `4p` pad2 | 屏幕、INMP441、DHT11、红外模块逻辑 |
| `GND` | 全板共地 | 所有模块 |

注意：屏幕与 INMP441 用 3.3V；灯带/功放电流大，不要从 ESP32 3.3V 取电；红外模块若为 5V UART，TX/RX 必须转换到 3.3V。

---

## 五、附录：排针完整引脚位

`H1` 与 `H11` 完全相同；`H2` 与 `H22` 完全相同。焊盘号从板上方往下数。

| pad | 左排 H1 / H11 | 右排 H2 / H22 |
|---|---|---|
| 1 | 3V3 | GND |
| 2 | 3V3 | TX |
| 3 | RST | RX |
| 4 | GPIO4 | GPIO1 |
| 5 | GPIO5 | GPIO2 |
| 6 | GPIO6 | GPIO42 |
| 7 | GPIO7 | GPIO41 |
| 8 | GPIO15 | GPIO40 |
| 9 | GPIO16 | GPIO39 |
| 10 | GPIO17 | GPIO38 |
| 11 | GPIO18 | GPIO37 |
| 12 | GPIO8 | GPIO36 |
| 13 | GPIO3 | GPIO35 |
| 14 | GPIO46 | GPIO0 |
| 15 | GPIO9 | GPIO45 |
| 16 | GPIO10 | GPIO48 |
| 17 | GPIO11 | GPIO47 |
| 18 | GPIO12 | GPIO21 |
| 19 | GPIO13 | GPIO20 |
| 20 | GPIO14 | GPIO19 |
| 21 | 5V_IN | GND |
| 22 | GND | GND |

---

## 六、证据与差异清单

固件证据：

| 内容 | 文件 / 行 |
|---|---|
| I2S Simplex | `main/boards/bread-compact-wifi-lcd/config.h:13` |
| 麦克风 GPIO | `config.h:17-19` |
| 功放 GPIO | `config.h:20-22` |
| BOOT / 音量键 | `config.h:37-40` |
| 屏幕 GPIO | `config.h:43-48` |
| 240×280 预设 | `config.h:116-125` |
| LAMP | `config.h:295` |
| 灯带 NVS | `compact_wifi_board_lcd.cc:91-98,418-425` |
| 红外 UART2 | `main/ir_module.cc:46-49,59` |
| DHT11 默认 GPIO8 | `main/dht11.h:37` |
| DHT11 NVS | `main/dht11.cc:15,40,43-44` |
| DHT11 网页字段 | `main/boards/common/wifi_board.cc:2231,2238,2245` |

EDA 证据：当前 PCB `pcb_get_state` 显示 16 元件 / 49 网络 / 171 焊盘；`pcb_get_pads` 与 `getAllPinsByPrimitiveId` 给出上述焊盘号和网络；`pcb_get_silkscreens` 给出 `1.8-inch 8-pin OLED`、`GND VDD SCL SDA RST DC CS BLK`、`Volume + / Volume -`、`BOOT / RST`、`3.7v充放电口`、`自锁开关`、`- SPK +` 等标注。

已确认差异 / 未定义：

- `H1/H11`、`H2/H22` 是同网络重复排针，不是四组独立 GPIO。
- 屏幕丝印顺序与 `8P` 焊盘编号相反，接线按焊盘号表。
- 音量键丝印与固件 `VOLUME_UP/DOWN` 宏左右相反。
- 板上无红外、DHT11、RGB 灯带、LAMP 驱动元件，只有排针引出。
- 充放电模块无 ESP GPIO；固件无 VBAT / CHG / STDBY 定义。
- 未找到：INMP441 L/R、MAX98357A GAIN/SD、裸 IR 接收头 GPIO、DHT22/AHT/SHT、PWM 直驱喇叭、硬件继电器。
