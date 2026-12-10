# Universal DeskBox 现有模块接线图

> 依据当前实际固件配置，不是早期照片：
> - `sdkconfig`：`CONFIG_BOARD_TYPE_BREAD_COMPACT_WIFI_LCD=y`、`CONFIG_LCD_ST7789_240X280=y`
> - 板级配置：`xiaozhi-esp32-music-wechat/main/boards/bread-compact-wifi-lcd/config.h`
> - 板级实现：`xiaozhi-esp32-music-wechat/main/boards/bread-compact-wifi-lcd/compact_wifi_board_lcd.cc`
> - 老照片仅作参考：`docs/v0/wiring.jpg`、`docs/v1/wiring2.jpg`

## 总览

```
                       3.3V / GND 公共轨
                              |
     +------------------------+------------------------+
     |                        |                        |
 ESP32-S3 DevKitC-1      INMP441 麦克风          ST7789 240x280 LCD
 N16R8 (USB 供电)        16 kHz I2S 输入          SPI + 背光

     |  I2S OUT                    |  GPIO17 / 48
     v                             v
 MAX98357A I2S 功放            WS2812 RGB 灯
     |                             |
     v                        5V / GND 单独供电
   喇叭 PH2.0

 GPIO38 / GPIO39 / GPIO0  ->  按键 -> GND
 GPIO18                  ->  可选灯控 / 继电器模块
```

## 1. ESP32-S3 主控

| 项目 | 说明 |
|---|---|
| 板型 | ESP32-S3-DevKitC-1/N16R8 |
| 板型配置 | `BREAD_COMPACT_WIFI_LCD` |
| 供电 | USB 5V；板载 3.3V 给低功耗模块 |
| 采样率 | 麦克风 16000 Hz，扬声器 24000 Hz |
| I2S 模式 | `AUDIO_I2S_METHOD_SIMPLEX`（麦克风与功放分开引脚） |

## 2. ST7789 240×280 LCD（1.83 寸）

| LCD 引脚 | ESP32 GPIO | 备注 |
|---|---|---|
| VCC | 3.3V | 不要接 5V |
| GND | GND | 与全板共地 |
| SCL / CLK | GPIO21 | SPI 时钟 |
| SDA / MOSI | GPIO47 | SPI 数据 |
| RES / RST | GPIO45 | 复位 |
| DC | GPIO40 | 命令/数据 |
| CS | GPIO41 | 片选 |
| BLK / LED | GPIO42 | 背光 |

屏幕参数来自 `CONFIG_LCD_ST7789_240X280`：宽 240、高 280、Y 偏移 20、RGB、SPI Mode 0。  
NVS 里 `wifi.screen_preset` 可覆盖显示预设，当前默认写回 `240x280`。

## 3. INMP441 麦克风

| INMP441 引脚 | ESP32 GPIO | 备注 |
|---|---|---|
| VDD | 3.3V | |
| GND | GND | |
| SCK | GPIO5 | I2S 位时钟 |
| WS | GPIO4 | I2S 字选择 |
| SD / DIN | GPIO6 | 麦克风数据输出 |
| L/R | GND（建议） | 固定左声道；当前固件只取一路单声道 |

对应宏：`AUDIO_I2S_MIC_GPIO_SCK=5`、`WS=4`、`DIN=6`。

## 4. MAX98357A 功放 + 喇叭

| MAX98357A 引脚 | ESP32 GPIO | 备注 |
|---|---|---|
| VIN / VCC | 5V | 按模块规格，通常 3–5V；建议 5V |
| GND | GND | 与 ESP32 共地 |
| BCLK | GPIO15 | I2S 位时钟 |
| LRC / LRCK / WS | GPIO16 | I2S 字选择 |
| DIN | GPIO7 | I2S 数据 |
| 喇叭输出 | PH2.0 端子 | 接 4Ω 喇叭，注意 +/- |
| GAIN / SD | 按模块板载默认 | 当前固件未控制 |

对应宏：`AUDIO_I2S_SPK_GPIO_BCLK=15`、`LRCK=16`、`DOUT=7`。

## 5. RGB 灯

### 板载 WS2812

| 引脚 | ESP32 GPIO | 备注 |
|---|---|---|
| DIN | GPIO48 | DevKitC-1 板载 1 颗 |
| VCC | 5V | |
| GND | GND | |

### 外接 WS2812 灯带

| 引脚 | ESP32 GPIO | 备注 |
|---|---|---|
| DIN | GPIO17 | 默认 8 颗，可由 NVS 改 |
| VCC | 5V | 大电流不要从 ESP32 取电 |
| GND | GND | 必须与 ESP32 共地 |

NVS 可配置：`wifi.status_led_gpio`（默认 17）、`wifi.led_count`（默认 8）、`wifi.led_bright`（默认 100）。

## 6. 按键

| 按键 | ESP32 GPIO | 功能 |
|---|---|---|
| BOOT | GPIO0 | 长按 1.5s 唤醒/确认；下载时也用 |
| SW1 / VOL- | GPIO39 | 短按音量-；音乐页作选择键 |
| SW2 / VOL+ | GPIO38 | 音量+；音乐页作选择键 |

接法：按键一端接 GPIO，另一端接 GND，固件内部上拉。

## 7. LAMP / 继电器（可选）

| 模块引脚 | ESP32 GPIO | 备注 |
|---|---|---|
| IN | GPIO18 | `LAMP_GPIO` |
| VCC / GND | 按模块规格 | 继电器/灯控要独立供电，线圈加续流二极管 |

## 8. 电源汇总

| 电压 | 模块 |
|---|---|
| 3.3V | ESP32 本体逻辑、ST7789 LCD、INMP441 |
| 5V | WS2812 灯带、MAX98357A/喇叭（建议）、外部继电器 |
| GND | 所有模块必须共地 |

注意：
- LCD 和 INMP441 不要接 5V。
- WS2812 和功放电流较大，5V 不要从 ESP32 的 3.3V 脚取。
- 如果外接电源，必须和 ESP32 共地。

## 9. 当前固件未接入的模块

以下模块在新版 68×34mm 整机板 BOM 里提到过，但当前 `bread-compact-wifi-lcd` 固件没有对应引脚定义和驱动，不能按本表接线：

- DRV8833 电机驱动
- TOF050C 测距
- OLED（当前显示是 ST7789 LCD，不是 OLED）
- 充放电模块 U1 / 电池 PH2.0

如果要整理那块新 PCB 的接线图，需要先定每个模块的 GPIO 分配。
