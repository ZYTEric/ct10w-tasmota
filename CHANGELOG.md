# Changelog

本仓库只记录 CT10W 相关的改动；Tasmota 上游的变更请看
[tasmota/CHANGELOG.md](https://github.com/arendst/Tasmota/blob/development/CHANGELOG.md)。

## [15.1.0-ct10w.1] - 2026-12-12

首个公开构建。

- 基线：Tasmota `v15.1.0`，构建环境 `env:tasmota-ir-zh`（= `env:tasmota-ir` + `-DMY_LANGUAGE=zh_CN`）
- 保留全 IR 协议（NEC/Sony/Samsung/RC5/RC6/LG/JVC/Panasonic + IRHVAC 全厂商）
- WebUI 页脚改为明确标注「CT10W 社区固件 · 非官方构建」，并给出本仓库与上游链接
- 固件体积 684,768 字节，Flash 占用 66.5%，RAM 49.0%
