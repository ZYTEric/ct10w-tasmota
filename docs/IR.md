# 红外收发

## 收码

按一下遥控器，主控台或 MQTT `tele/<topic>/RESULT` 会输出：

```json
{"IrReceived":{"Protocol":"NEC","Bits":32,"Data":"0x12EE807F","DataLSB":"0x487701FE","Repeat":0}}
```

| 字段 | 含义 |
| --- | --- |
| `Protocol` | 识别到的协议；识别不出为 `UNKNOWN` |
| `Bits` | 位数 |
| `Data` | MSB 优先的数据 |
| `DataLSB` | LSB 优先的同一份数据（不同码库习惯不同，两个都给省事） |
| `Repeat` | `0` 首帧，`>0` 为长按重复帧 |

## 发码

```bash
# HTTP
curl "http://<设备IP>/cm?cmnd=IRSEND%20{\"Protocol\":\"NEC\",\"Bits\":32,\"Data\":\"0x12EE807F\"}"

# MQTT
mosquitto_pub -h <broker> -u <user> -P <pass> \
  -t 'ir/cmnd/<topic>/IRSEND' \
  -m '{"Protocol":"NEC","Bits":32,"Data":"0x12EE807F"}'
```

成功返回 `{"IRSend":"Done"}`。

支持的协议：`NEC` `Sony` `Samsung` `RC5` `RC6` `LG` `JVC` `Panasonic`。

## 空调

```bash
mosquitto_pub -h <broker> -u <user> -P <pass> \
  -t 'ir/cmnd/<topic>/IRHVAC' \
  -m '{"Vendor":"DAIKIN","Power":"On","Mode":"Cool","Temp":26,"FanSpeed":"Auto"}'
```

回执会把整个状态对象回显（Vendor / Mode / Power / Temp / FanSpeed / SwingV / SwingH / Quiet / Turbo / Econo / Light / Filter / Clean / Beep / Sleep / iFeel），
回显说明参数被正确解析，**不代表空调真的收到了**——红外是单向的。

厂商列表：`DAIKIN` `MITSUBISHI_AC` `GREE` `MIDEA` `HAIER_AC` `TOSHIBA_AC` `FUJITSU_AC`
`HITACHI_AC` `SAMSUNG_AC` `LG` `COOLIX` `ARGO` `TROTEC` `WHIRLPOOL_AC` `ELECTRA_AC` `PANASONIC_AC` 等。

## 已知限制：RAW 发不了

```
IRSEND {"Protocol":"RAW","Data":"9000,4500,560,560,..."}   → {"IRSend":"No Bits or Data"}
IRSendRAW                                                    → {"Command":"Unknown"}
```

要发未知协议的裸脉冲（比如某些风扇、投影仪），需要在固件里自己实现。欢迎 PR。

## 抓码思路

1. 用本设备当接收器，`mosquitto_sub -t 'ir/tele/<topic>/RESULT' -v` 常开
2. 另一个遥控器对着它按
3. 记录 `Protocol` / `Bits` / `Data`，直接转成上文的 `IRSEND` 语句就能复现

`UNKNOWN` 的码拿到的是一串原始脉冲，需要自己做协议分析——这也是练习红外解码最好的素材。
