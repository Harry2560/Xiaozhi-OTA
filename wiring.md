# Universal DeskBox 现有模块接线图（按固件引脚核对版）

板型：`BREAD_COMPACT_WIFI_LCD`；屏幕：`ST7789 240×280`。  
以下 GPIO 全部来自当前实际固件，不是照片猜测。图片仅作外形参考。

## 一、一页速查

| 模块 | 接到 ESP32-S3 的引脚 | 说明 |
|---|---|---|
| INMP441 麦克风 | WS=**GPIO4**，SCK=**GPIO5**，SD/DIN=**GPIO6** | I2S 输入；L/R 选择脚固件未控制 |
| MAX98357A 功放 | BCLK=**GPIO15**，LRCK/WS=**GPIO16**，DIN=**GPIO7** | I2S 输出；GAIN/SD 固件未控制 |
| 红外学习/发射模块 | UART2：TX=**GPIO11**，RX=**GPIO12**，115200 | 交叉接：ESP32 TX→模块 RXD，ESP32 RX←模块 TXD |
| DHT11 温湿度 | DATA=**GPIO8**（默认，NVS 可改） | 单总线；DATA 需 4.7kΩ 上拉到 3.3V |
| ST7789 屏幕 | CLK=**GPIO21**，MOSI=**GPIO47**，DC=**GPIO40**，RST=**GPIO45**，CS=**GPIO41**，BL=**GPIO42** | SPI3，40MHz，Mode 0 |
| 按键 | BOOT=**GPIO0**，SW1/VOL-=**GPIO39**，SW2/VOL+=**GPIO38** | 一端接 GPIO，一端接 GND，内部上拉 |
| 喇叭 | 不直接接 ESP32；接 MAX98357A 输出端子 | 功放由 GPIO15/16/7 驱动 |
| 充放电模块 | **当前固件未定义任何 GPIO** | 只能供电，不能读充电状态/电量 |
| 板载 WS2812 | **GPIO48** | 1 颗 |
| 外接 WS2812 灯带 | **GPIO17**（默认，NVS 可改），8 颗 | 状态灯 |
| LAMP 输出 | **GPIO18** | 普通 GPIO 输出，不是继电器驱动专用脚 |

---

## 二、逐模块接线

### 1. INMP441 麦克风 → ESP32-S3

| INMP441 引脚 | ESP32-S3 GPIO | 备注 |
|---|---|---|
| VDD | 3.3V | 不要接 5V |
| GND | GND | 共地 |
| SCK | GPIO5 | I2S 位时钟 |
| WS | GPIO4 | I2S 字选择 |
| SD / DIN | GPIO6 | 麦克风数据 |
| L/R | 未由固件控制 | 固件只读左时隙；板上固定接法即可 |

当前固件：`AUDIO_I2S_MIC_GPIO_WS=4`、`SCK=5`、`DIN=6`。  
采样率 16000 Hz。

### 2. MAX98357A 功放 → ESP32-S3 → 喇叭

| MAX98357A 引脚 | ESP32-S3 GPIO | 备注 |
|---|---|---|
| VIN / VCC | 5V（按模块规格，通常 3–5V） | 电流较大，建议独立 5V |
| GND | GND | 必须与 ESP32 共地 |
| BCLK | GPIO15 | I2S 位时钟 |
| LRC / LRCK / WS | GPIO16 | I2S 字选择 |
| DIN | GPIO7 | I2S 数据 |
| 喇叭输出 | 接 PH2.0 喇叭 | 4Ω 喇叭，注意 +/- |
| GAIN / SD | 固件未控制 | 硬件上固定电平，不要接固件 GPIO |

当前固件：`AUDIO_I2S_SPK_GPIO_BCLK=15`、`LRCK=16`、`DOUT=7`。  
采样率 24000 Hz，单声道左时隙输出。

### 3. 红外模块 → ESP32-S3

当前固件支持的不是裸 VS1838/TSOP 接收头，而是**外接 UART 红外学习/发射模块**。

| 红外模块引脚 | ESP32-S3 GPIO | 备注 |
|---|---|---|
| VCC | 按模块规格 | 串口电平必须为 3.3V；否则加电平转换 |
| GND | GND | 共地 |
| RXD | GPIO11（ESP32 TX） | **交叉接** |
| TXD | GPIO12（ESP32 RX） | **交叉接** |

UART2，波特率 115200。  
固件命令：`STUDY`、`STUDY=xxx`、`TRANSMIT=xxx`、`BAUDRATE=`、`INTERVAL=`。  
所以：**不要把红外接收头输出脚直接接到某个 GPIO**；当前代码没有这种配置。

### 4. DHT11 温湿度模块 → ESP32-S3

| DHT11 引脚 | ESP32-S3 GPIO | 备注 |
|---|---|---|
| VDD | 3.3V | |
| GND | GND | |
| DATA | GPIO8（默认） | 单总线双向 |
| DATA 上拉 | 4.7kΩ 到 3.3V | 必须，否则读数不稳 |

DATA 脚可通过网页/NVS 修改：`dht.gpio`，对应网页字段 `dht_gpio`。  
可选脚排除了 GPIO0、GPIO2、GPIO15。  
温度/湿度补偿：`dht.toff`、`dht.hoff`，网页字段 `dht_temp_offset`、`dht_humidity_offset`。  
当前固件**只支持 DHT11**，没有 DHT22 / AHT10 / AHT20 / SHT30 / DS18B20 驱动。

### 5. ST7789 240×280 屏幕 → ESP32-S3

| 屏幕引脚 | ESP32-S3 GPIO | 备注 |
|---|---|---|
| VCC | 3.3V | 不要接 5V |
| GND | GND | |
| SCL / CLK | GPIO21 | SPI 时钟 |
| SDA / MOSI | GPIO47 | SPI 数据 |
| RES / RST | GPIO45 | 复位 |
| DC | GPIO40 | 命令/数据 |
| CS | GPIO41 | 片选 |
| LED / BLK | GPIO42 | 背光，PWM |
| MISO | 不接 | 当前 SPI 只读/写屏，不用 MISO |

SPI3_HOST，40MHz，Mode 0。  
NVS `wifi.screen_preset` 默认写回 `240x280`；`ui.screen_rot` 控制旋转。  
网页“高级自定义引脚”里显示的 display_* 是只读展示，运行时不能改。

### 6. 按键 → ESP32-S3

| 按键 | ESP32-S3 GPIO | 功能 |
|---|---|---|
| BOOT | GPIO0 | 长按 1.5s 生效；下载模式也用它 |
| SW1 / VOL- | GPIO39 | 音量-/选择键 |
| SW2 / VOL+ | GPIO38 | 音量+/选择键 |
| 触摸键 | 未接 | `GPIO_NUM_NC` |

接法：按键一端接对应 GPIO，另一端接 GND；固件内部上拉。

### 7. 喇叭

喇叭**不直接接 ESP32**。链路是：

```
ESP32 GPIO7  ──DIN──>  MAX98357A  ──>  喇叭
ESP32 GPIO15 ──BCLK─>
ESP32 GPIO16 ──LRCK─>
```

没有 PWM 直驱喇叭/蜂鸣器的代码。

### 8. 充放电模块 / 电池

当前 `BREAD_COMPACT_WIFI_LCD` 固件中**没有任何充放电相关 GPIO 定义**：

- 没有 VBAT 电池 ADC 脚
- 没有 CHG / STDBY 充电状态检测脚
- 没有电池存在检测脚
- 语言资源里的“正在充电 / 电量不足”只是字符串，不代表本板接了硬件检测

所以现在这版只能按模块规格接电源：

| 充放电模块引脚 | 接法 |
|---|---|
| IN / TYPE-C 5V | 外部 5V 输入 |
| B+ / B- | 电池 |
| OUT / 5V | 给 ESP32 与外设供电 |
| GND | 全板共地 |

如果要让固件显示真实电量/充电状态，需要先确定：
1. 充放电模块有没有送出的 CHG/STDBY 信号脚；
2. 用哪个 ESP32 ADC 脚读电池电压（分压后接入）；
3. 然后在 `config.h` + 网页配置里新增对应引脚。

### 9. RGB / LED / LAMP（补充）

| 模块 | ESP32-S3 GPIO | 备注 |
|---|---|---|
| 板载 WS2812 | GPIO48 | 1 颗 |
| 外接 WS2812 灯带 | GPIO17 | 默认 8 颗，NVS 可改 |
| LAMP | GPIO18 | 简单 GPIO 输出，非继电器专用脚 |

NVS：`wifi.status_led_gpio`、`wifi.led_count`、`wifi.led_bright`。

---

## 三、供电汇总

| 电压 | 模块 |
|---|---|
| 3.3V | ESP32 逻辑、ST7789 屏幕、INMP441、DHT11 |
| 5V | WS2812 灯带、MAX98357A/喇叭（建议）、红外模块（若模块要求 5V）、充放电模块输入 |
| GND | 所有模块必须共地 |

注意：
- 屏幕和 INMP441 不要接 5V。
- 灯带/功放电流大，不要从 ESP32 3.3V 脚取电。
- 红外模块若是 5V UART，TX/RX 必须电平转换到 3.3V。

---

## 四、证据位置

| 内容 | 文件 / 行 |
|---|---|
| 板型 | `sdkconfig:568` |
| LCD 型号 | `sdkconfig:642` |
| Simplex I2S 宏 | `main/boards/bread-compact-wifi-lcd/config.h:13,15-23` |
| 麦克风引脚 | `config.h:17-19` |
| 功放引脚 | `config.h:20-22` |
| BOOT / 音量键 | `config.h:37-40` |
| 屏幕引脚 | `config.h:43-48` |
| LAMP | `config.h:295` |
| codec 实例化 | `compact_wifi_board_lcd.cc:429-430` |
| 灯带 NVS | `compact_wifi_board_lcd.cc:91-98,418-425` |
| 红外 UART2 | `main/ir_module.cc:46-49,59` |
| 红外命令 | `main/ir_module.cc:158,201,242` |
| DHT11 默认 GPIO8 | `main/dht11.h:37` |
| DHT11 NVS | `main/dht11.cc:15,40,43-44` |
| DHT11 网页字段 | `main/boards/common/wifi_board.cc:2231,2238,2245` |
| display_* 只读 | `main/boards/common/wifi_board.cc:2009-2020` |

未找到定义：INMP441 L/R、MAX98357A GAIN/SD、裸 IR 接收头 GPIO、DHT22/AHT/SHT、充放电/VBAT/CHG、PWM 直驱喇叭、硬件继电器。
