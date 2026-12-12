# MQTT 接入

## 主题结构

Tasmota 用 `FullTopic` 拼主题，**必须包含 `%prefix%` 和 `%topic%`**：

```
orvibo/%prefix%/%topic%/
```

写成 `orvibo/%topic%/` 会怎样：`cmnd`、`stat`、`tele` 全挤在同一层，
你订阅指令时会连遥测一起收进来，日志里分不清谁是谁。这是踩过的坑。

设好之后：

| 用途 | 主题示例 |
| --- | --- |
| 下发指令 | `orvibo/cmnd/ct10w/IRSEND` |
| 命令回执 | `orvibo/stat/ct10w/RESULT` |
| 状态/信息 | `orvibo/stat/ct10w/STATUS1` … `STATUS11` |
| 周期遥测 | `orvibo/tele/ct10w/STATE` |
| 在线状态 | `orvibo/tele/ct10w/LWT`（`Online` / `Offline`） |

## 设备侧配置

WebUI 控制台执行（把占位符换成自己的）：

```
Backlog MqttHost <broker>; MqttPort 1883; MqttUser <user>; MqttPassword <pass>;
        Topic ct10w; FullTopic orvibo/%prefix%/%topic%/; SetOption3 1; MqttRetry 30
```

`SetOption3 1` 打开 MQTT 使能，`MqttRetry 30` 断线 30 秒重连。

## 常用指令

```bash
# 查状态
mosquitto_pub -h <broker> -u <user> -P <pass> -t 'orvibo/cmnd/ct10w/Status' -m 0

# 发一个 NEC 码
mosquitto_pub -h <broker> -u <user> -P <pass> \
  -t 'orvibo/cmnd/ct10w/IRSEND' -m '{"Protocol":"NEC","Bits":32,"Data":"0x12EE807F"}'

# 空调
mosquitto_pub -h <broker> -u <user> -P <pass> \
  -t 'orvibo/cmnd/ct10w/IRHVAC' -m '{"Vendor":"GREE","Power":"On","Mode":"Cool","Temp":26}'

# 重启
mosquitto_pub -h <broker> -u <user> -P <pass> -t 'orvibo/cmnd/ct10w/Restart' -m 1

# 全量监听（调试用）
mosquitto_sub -h <broker> -u <user> -P <pass> -t 'orvibo/#' -v
```

## 自建 Broker 的注意事项

如果 broker 部署在公网：

1. **别开匿名**：`allow_anonymous false` + `password_file`，口令用随机的长串
2. **限速**：`ufw limit 1883/tcp`（同一 IP 30 秒内最多 6 个新连接），比 `allow` 更抗爆破
3. **两道防火墙都要放**：主机 ufw + 云厂商安全组，少一个都不通
4. 1883 是明文，口令在公网上裸奔；要彻底解决得上 8883 + TLS，但 ESP8266 只剩约 20 KB 堆，握手容易不稳，需实测
5. 别开 `allow_zero_length_clientid false`，否则命令行工具不带 `-i` 会被拒（`identifier rejected`），安全收益却几乎为零
