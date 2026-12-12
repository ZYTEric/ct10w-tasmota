# CT10W 社区固件（Tasmota 简体中文 · 全红外协议）

[![CI](https://github.com/ZYTEric/ct10w-tasmota/actions/workflows/build.yml/badge.svg)](https://github.com/ZYTEric/ct10w-tasmota/actions/workflows/build.yml) ![license](https://img.shields.io/badge/license-GPL--3.0-blue.svg) ![tasmota](https://img.shields.io/badge/tasmota-v15.1.0-informational.svg) ![platform](https://img.shields.io/badge/platform-ESP8266-lightgrey.svg) ![ui](https://img.shields.io/badge/UI-%E7%AE%80%E4%BD%93%E4%B8%AD%E6%96%87-red.svg) ![build](https://img.shields.io/badge/build-unofficial-orange.svg)

给 **ORVIBO 欧瑞博「小方」CT10W 智能遥控器** 用的开源固件构建工程。

> **这不是官方固件。** 它与 ORVIBO、Tasmota 项目均无隶属关系，只是基于
> [Tasmota](https://github.com/arendst/Tasmota) `v15.1.0` 的一份**社区构建配置**。
> 刷机后 WebUI 底部会明确显示「CT10W 社区固件 · 非官方构建」，不会让人误以为是原厂或 Tasmota 官方版本。

---

## 它解决什么问题

CT10W 原厂固件锁定在厂商云（智家365，已停服），可玩性为零。而现成的官方 Tasmota 固件两头不讨好：

| 固件 | 中文 | 红外协议 |
| --- | --- | --- |
| `tasmota.bin`（官方标准版） | ❌ | 只有 NEC / RC5 / RC6 |
| `tasmota-CN.bin`（官方简中版） | ✅ | **仍只有 NEC / RC5 / RC6** |
| `tasmota-ir.bin`（官方全协议版） | ❌ 英文 | 全协议 |
| **本项目** | ✅ | ✅ 全协议 |

原因是官方简中版为了塞进 1 MB Flash 裁掉了 IR 协议表，而全协议版没编中文语言包。
本项目用 `env:tasmota-ir` + `-DMY_LANGUAGE=zh_CN` 自己编一份，两者兼得，
实测固件 684 KB，Flash 占用 66.5%，RAM 49%，1 MB 的模组装得下还有余量。

## 特性

- 简体中文 WebUI（完整语言包，非机翻）
- 全 IR 发送协议：`NEC` `Sony` `Samsung` `RC5` `RC6` `LG` `JVC` `Panasonic`
- 空调 `IRHVAC` 全厂商：`DAIKIN` `MITSUBISHI_AC` `GREE` `MIDEA` `HAIER_AC` `TOSHIBA_AC` `FUJITSU_AC` `HITACHI_AC` `SAMSUNG_AC` `LG` `COOLIX` `ARGO` `TROTEC` `WHIRLPOOL_AC` `ELECTRA_AC` `PANASONIC_AC` 等
- 红外接收（`IrReceived`），可读协议 / 位数 / 数据
- MQTT 完整接入（`cmnd` / `stat` / `tele` 三段式主题），可远程发码、收码
- 设备模板一行导入，GPIO 不用手点
- WebUI 页脚明确标注非官方构建 + 仓库地址

## 三分钟上手

```bash
git clone https://github.com/ZYTEric/ct10w-tasmota.git
cd ct10w-tasmota

# 固定版本的 PlatformIO（新版会编译失败，原因见下）
pip install "platformio==6.1.18" "scons==4.5.2"

./build.sh
# 产物：dist/ct10w-tasmota-ir-zh-v15.1.0.bin
```

`build.sh` 会自动下载 Tasmota `v15.1.0` 源码、打补丁、编译、算校验和。
也可以用 GitHub Actions 的构建产物（本仓库 push 后自动编译，见 Actions 页的 artifact）。

> **为什么锁定 PlatformIO 6.1.18？**
> PlatformIO 6.2 起会报 `No module named 'SCons.Tool.FortranCommon'`，Tasmota 老代码编不过。
> 可用组合只有 `platformio==6.1.18` + `scons==4.5.2`。这是踩过的坑，不是随便写的版本号。

## 刷机

串口刷写（1 MB Flash 装不下双镜像，**OTA 升级不可用**，必须插线）：

```bash
python -m esptool --port COM18 -b 460800 \
  --before no-reset --after no-reset \
  write-flash 0x0 ct10w-tasmota-ir-zh-v15.1.0.bin
```

进入下载模式：**GP0 接 GND → 上电 → 再连串口**。详细接线、针脚定义、常见故障见
[docs/FLASHING.md](docs/FLASHING.md) 与 [docs/HARDWARE.md](docs/HARDWARE.md)。

刷完第一件事：

```bash
curl "http://<设备IP>/cm?cmnd=SetOption128%201"
```

不开这一项，WebUI 子页面和 HTTP API 会全部返回 0 字节（Referer 防 CSRF 拦的）。

> 日志时间不对？Tasmota 默认不是东八区，而且 `Timezone CST-8` 这种写法解析有坑，见 [docs/TIMEZONE.md](docs/TIMEZONE.md)。


## 设备模板

WebUI → 配置 → 配置模板，粘贴：

```json
{"NAME":"Orvibo CT10W","GPIO":[0,0,0,0,32,1088,0,0,288,0,1056,289,0,0],"FLAG":0,"BASE":18}
```

| 功能 | GPIO |
| --- | --- |
| 按键 | GPIO4 |
| 红外接收 | GPIO5 |
| 红外发射 | GPIO14 |
| 蓝色 LED | GPIO12 |
| 红色 LED | GPIO15 |

## 仓库结构

```
├── build.sh                       # 构建脚本（拉源码 → 打补丁 → 编译）
├── platformio_override.ini        # 唯一的环境定义：env:tasmota-ir-zh
├── patches/                       # 相对 Tasmota v15.1.0 的全部改动
│   └── 0001-webui-footer-branding.patch
├── template/ct10w-template.json   # 设备模板
├── docs/                          # 硬件 / 刷机 / 红外 / MQTT / 时区 说明
└── .github/workflows/build.yml    # CI：push 即编译，产出 artifact
```

**为什么不是完整 fork？** 本项目的实质改动只有一个文件（WebUI 页脚）加一份构建配置，
把 167 MB 的 Tasmota 源码整包搬进仓库既臃肿又难跟上游。所以这里用
「补丁 + 构建脚本」的方式：源码永远来自上游的固定 tag，改动一目了然，升级只需改 `TASMOTA_TAG`。
需要改固件行为时，在 `.work/` 里改代码 → `git diff` 出补丁 → 放进 `patches/`。

## 已知限制

- 原始波形（RAW）发不了：本版本 `IRSEND {"Protocol":"RAW","Data":"..."}` 返回 `No Bits or Data`，`IRSendRAW` 命令不存在。要发未知协议的裸脉冲，得改固件自己加。欢迎 PR。
- 1 MB Flash 无 OTA：双镜像空间不够，只能串口刷。
- 空调状态回读不可靠：Tasmota 的 IRHVAC 是单向发射，设备不知道自己发出去了什么（这是红外本身的限制，不是 bug）。

## 许可与致谢

- 本仓库的补丁与文档：GPL-3.0（与上游保持一致，见 [LICENSE](LICENSE)）
- 固件本体：衍生自 [Tasmota](https://github.com/arendst/Tasmota)，作者 Theo Arends 及贡献者，GPL-3.0
- 设备模板与硬件资料来自对 ORVIBO CT10W 的实测

**免责**：刷机有风险，变砖需自救（备份原厂固件并保留串口接线）。本项目不对任何设备损坏负责。
原厂固件属 ORVIBO 财产，本仓库不包含、也不再分发。

---

## English

Open-source firmware build for the **ORVIBO CT10W** IR blaster, based on Tasmota `v15.1.0`.
Adds a full Simplified-Chinese WebUI on top of the all-protocol IR build (`env:tasmota-ir`),
which the official `tasmota-CN.bin` lacks (it only ships NEC/RC5/RC6).

```bash
pip install "platformio==6.1.18" "scons==4.5.2"
./build.sh          # -> dist/ct10w-tasmota-ir-zh-v15.1.0.bin
```

Flash over serial (no OTA on 1 MB flash): `esptool ... write-flash 0x0 <bin>` with GPIO0 tied to GND at boot.
After first boot run `SetOption128 1`, otherwise the web UI subpages return empty responses.

**Not affiliated with ORVIBO or the Tasmota project.** The WebUI footer states it is an unofficial
community build. Licensed GPL-3.0, same as upstream Tasmota.
