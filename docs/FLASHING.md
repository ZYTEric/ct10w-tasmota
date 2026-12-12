# 刷机

## 0. 先备份原厂固件

动手之前，把整片 1 MB 读出来存好。这是唯一的后悔药。

```bash
python -m esptool --port COM18 -b 460800 read-flash 0x0 0x100000 stock-1M.bin
```

读两次、比对哈希，一致再往下走。

## 1. 进下载模式

按 [HARDWARE.md](HARDWARE.md) 接好线，然后：

1. 断电（拔 Micro-USB）
2. **GP0 短接 GND** 并保持
3. 上电（插 Micro-USB）
4. 松开 GP0，此时芯片停在 bootloader
5. 再执行 esptool 命令

## 2. 刷写

```bash
python -m esptool --port COM18 -b 460800 \
  --before no-reset --after no-reset \
  write-flash 0x0 ct10w-tasmota-ir-zh-v15.1.0.bin
```

- esptool 5.x 的参数是**连字符**：`write-flash`，不是 `write_flash`
- `--before no-reset --after no-reset`：不复位，避免刷完立即跳去运行、导致下一次连不上
- 从 `0x0` 整片写，**但不要擦设置区**：Tasmota 把 WiFi、模板、配置存在 Flash 尾部，刷固件不碰它，升级后配置还在
- 刷完拔掉 USB，GP0 不要短接，重新上电

## 3. 首次启动

设备会开一个 `tasmota-XXXXXX-XXXX` 的 AP，连上去配 WiFi。配好后记下 IP。

### 立刻执行这一条

```bash
curl "http://<设备IP>/cm?cmnd=SetOption128%201"
```

不开的话，WebUI 首页能开，但 `/cm`、`/cn`、`/in`、`/cs` 全部返回 **0 字节**，HTTP API 也全哑。
真实原因是 `SetOption128` 的 Referer 防 CSRF 在拦截，串口日志会写：

```
HTP: Referer '' denied. Use 'SO128 1' for HTTP API commands.
```

### 导入模板

WebUI → 配置 → 配置模板，粘贴 [template/ct10w-template.json](../template/ct10w-template.json) 后保存并重启。

## 4. 为什么不能 OTA

1 MB Flash 放不下「旧固件 + 新固件」两个镜像（本固件已占 684 KB）。
Tasmota 会报空间不足并反复重试，可能导致 Web 和串口都堵死，只能断电 + 串口救。
所以本项目**只支持串口刷写**，也别在 WebUI 里点升级。

如果误把 `OtaUrl` 指向了一个坏地址，同样会出现反复重试，处理办法是断电重启后立即通过串口发 `OtaUrl 0`。

## 常见故障

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| `No serial data received` | 没进下载模式 / 板子已在运行 | 断电，GP0 接 GND，重新上电 |
| 全是乱码 | 波特率不对 | bootloader 是 74880，刷写用 115200/460800 |
| 网页子页面 0 字节 | 少了 `SetOption128 1` | 串口或 API 补一条 |
| 刷完起不来，红灯常亮 | 固件不匹配（比如刷了 4 MB 版本） | 重刷本项目 1 MB 固件 |
