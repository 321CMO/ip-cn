# zhong-check · 一行检测 Google / Meta 是否送中

```sh
curl -fsSL https://raw.githubusercontent.com/321CMO/zhong-check/main/songzhong-check.sh | sh
```

IPv6 检测：

```sh
curl -fsSL https://raw.githubusercontent.com/321CMO/zhong-check/main/songzhong-check.sh | sh -s -- -6
```

## 输出示例

```
送中检测 (IPv4)

  Google/YouTube   正常 (US)
  Meta/Instagram   正常 (US)

结论：Google 与 Meta 均未送中
```

送中时显示 `送中 (CN)`，取不到结果时显示 `获取失败`。

## 判定原理

| 项目 | 请求地址 | 判定字段 |
|---|---|---|
| Google | `https://www.youtube.com/premium` | `"GL":"XX"` |
| Meta | `https://www.instagram.com/accounts/signup/phone/` | `"country_code":"XX"` |

- `XX = CN` → 送中；其他两位国家码 → 正常。
- 结果来自 Google / Meta **自己**对当前出口 IP 的判定，不用第三方 GeoIP（第三方库与两家的实际判定经常不一致）。
- Meta 主页面取不到时自动换 `https://www.instagram.com/` 重试一次。

## 无残留

- 纯 `curl | grep | head | cut` 管道，**不写任何文件、不建临时文件、不装包、不写日志、不存 Cookie**。
- 不依赖任何第三方 API / 外部服务，只访问 Google 与 Meta 自身页面。
- 脚本本身一行命令拉取即用，跑完即走。

## 参数与退出码

| 参数 | 说明 |
|---|---|
| `-4` | 用 IPv4 检测（默认） |
| `-6` | 用 IPv6 检测 |
| `-h` | 显示帮助 |

| 退出码 | 含义 |
|---|---|
| `0` | 全部正常 |
| `1` | 至少一项送中 |
| `2` | 有项目获取失败（且无送中） |
| `64` | 参数错误 |
| `127` | 缺少 curl |

## 注意

- 检测的是**运行环境当前出口 IP**。本机开着 TUN / 代理时，测到的是代理出口，不是本机直连。
- Meta 有部分边缘节点会偶发打不开，脚本已带备用页；若仍失败可多跑一次。
- 兼容 POSIX sh（dash / ash / busybox / bash / zsh），唯一依赖是带 `--compressed` 的 `curl`。
- 可替换 `raw.githubusercontent.com` 为任意 GitHub 镜像域名，脚本内容无需改动。
