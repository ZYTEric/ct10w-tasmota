# 时区与 NTP

刷完固件第一次打开控制台，你会发现日志时间「不对」：

```text
15:50:41.509 WIF: 检查连接...
```

北京时间明明已经 22:50。这不是固件 bug，是 **Tasmota 默认时区不是东八区**，而且默认 NTP 源在国内经常连不上。
刷完固件建议把这两件事一起做掉，最小代价就四条命令。

## 一条命令式的修法

假设设备 IP 是 `192.168.50.50`，并且已经开过 `SetOption128 1`（否则 HTTP API 返回空）：

```text
http://192.168.50.50/cm?cmnd=Timezone%208
http://192.168.50.50/cm?cmnd=NtpServer1%20ntp.aliyun.com
http://192.168.50.50/cm?cmnd=NtpServer2%20cn.pool.ntp.org
http://192.168.50.50/cm?cmnd=NtpServer3%20time1.cloud.tencent.com
```

控制台（Console）里直接敲的话，去掉 URL 编码即可：

```text
Timezone 8
NtpServer1 ntp.aliyun.com
NtpServer2 cn.pool.ntp.org
NtpServer3 time1.cloud.tencent.com
```

设置会写入 Flash，重启后保持。

## 坑：不要用 `Timezone CST-8`

POSIX 风格的 `CST-8` 看起来最“正确”，但在当前 Tasmota 版本里**解析不对**。实测：

```text
> Timezone CST-8
{"Timezone":"+01:00"}
```

它把时区当成 `+01:00`，还顺手带上了欧洲夏令时规则：

```json
{"Timezone":"+01:00","StartDST":"2026-03-29T02:00:00","EndDST":"2026-10-25T03:00:00"}
```

也就是说你在东八区会看到比 UTC 多 1 小时、比本地少 7 小时的时间。

**用纯数字小时数 `Timezone 8`**，回显 `{"Timezone":"+08:00"}`，无 DST 干扰。这是实测可用的写法。

## 为什么换 NTP 源

Tasmota 出厂默认 `pool.ntp.org`，国内解析和连通性都不稳，表现就是设备一直停在开机时刻。
换成国内可用源：

| 序号 | 地址 |
| --- | --- |
| `NtpServer1` | `ntp.aliyun.com` |
| `NtpServer2` | `cn.pool.ntp.org` |
| `NtpServer3` | `time1.cloud.tencent.com` |

## 验证

```text
http://192.168.50.50/cm?cmnd=Status%207
```

期望：

```json
{"UTC":"2026-12-12T14:51:52","Local":"2026-12-12T22:51:52","Timezone":"+08:00"}
```

`Local` 应与手机/电脑时间一致（差几秒算正常）。

## 时区影响哪些东西

- 控制台与 WebUI 日志前缀的时间戳
- `tele/<topic>/STATE`、`tele/<topic>/SENSOR` 等报文里的 `Time` 字段
- 定时器（`Timer1` ~ `Timer16`）的触发时刻——**这个最关键**，时区错 7 小时，定时任务就全错位
- 日出日落相关功能（`Sunrise` / `Sunset`，需配合经纬度）

## 夏令时

中国大陆自 1991 年起不实行夏令时，用固定偏移 `+08:00` 即可，不需要任何 DST 配置。
看到 `StartDST` / `EndDST` 有值，说明时区没设对（或没被清掉），回去检查 `Timezone` 的取值。
