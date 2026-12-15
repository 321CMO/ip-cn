# IP-CN · 一行检测 Google / Meta 是否送中

> IP-CN：你的出口 IP，有没有被 Google / Meta 判成 CN？
>
> **送中是啥**：IP 在海外，Google 或 Meta 却把你判成中国大陆（CN）。
>
> 中招后两家的麻烦不一样：
>
> - **Google 送中**：YouTube 会变成没广告（少有的好处），但 Gemini、AI Studio 地区不支持；Google Voice 注册选号过不了；Play 开发者、Ads 广告账户容易因为 IP 和地区对不上被风控。
> - **Meta 送中**：IG 很多音乐不播放，WhatsApp、IG 注册登录老弹验证码，风控比正常地区严；投 Facebook/Instagram 广告的账户容易被拉去审核，严重的直接封号。
> - 两家各判各的，可能只中一家。平时用用也就是多点几次验证码；做账号、注册、投广告的，撞上封号就难受了。

```sh
curl -fsSL https://raw.githubusercontent.com/321CMO/ip-cn/main/check.sh | sh
```

IPv6 检测：

```sh
curl -fsSL https://raw.githubusercontent.com/321CMO/ip-cn/main/check.sh | sh -s -- -6
```

## 输出示例（交互终端带配色；管道/重定向自动切纯文本）

```
  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
   Google / Meta 送中检测
   出口 IPv4 · 2026-12-15 12:47:38
  ────────────────────────────────────────────────────

   ✓  Google / YouTube   正常 · US
   ✓  Meta / Instagram   正常 · US

  ────────────────────────────────────────────────────
   ✓  结论：Google 与 Meta 均未送中
   ℹ  Google 送中：YouTube 没广告，但 Gemini、AI Studio 地区不支持，
                   Google Voice、Play/Ads 容易风控
   ℹ  Meta 送中：IG 很多音乐不播放，登录老弹验证码，广告账户审核变严、容易封
  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

- `✓ 正常 · US`：绿色
- `✗ 送中 · CN`：红色加粗
- `! 获取失败 · 连接超时`：黄色，并在后面附上失败原因
- `ℹ 送中后果`：平时灰色；哪家中招，哪家那行变黄

## 为什么会「获取失败」？

脚本只做一件事：访问 Google / Meta 的公开页面，读它们对当前出口 IP 的判定字段。显示获取失败只有两类原因：

1. **当前出口到目标页面不通**（最常见）
   - 若 Meta 已显示 `送中 · CN`，说明出口大概率在中国大陆，此时 `youtube.com` 本身被阻断，Google 必然取不到 → **这是网络本身的结果，不是脚本坏了**。
   - 常见失败原因会直接显示：`DNS 解析失败` / `无法连接` / `连接超时` / `TLS 握手失败` / `连接被重置` / `代理错误`。
2. **页面结构变了**：`页面无判定字段 (HTTP 200)`。

自查命令：

```sh
curl -v -m 10 -o /dev/null https://www.youtube.com/ 2>&1 | tail -5
```

- 要测 Google 的判定，请在**能访问 Google 的出口**上跑（本机开代理测到的是代理出口，或其海外节点）。
- 脚本已内置备用页：Google 依次试 `youtube.com/premium` → `youtube.com`；Meta 依次试 `instagram.com/accounts/signup/phone/` → `instagram.com`。

## 判定原理

| 项目 | 请求地址 | 判定字段 |
|---|---|---|
| Google | `https://www.youtube.com/premium`、`https://www.youtube.com/` | `"GL":"XX"` |
| Meta | `https://www.instagram.com/accounts/signup/phone/`、`https://www.instagram.com/` | `"country_code":"XX"` |

- `XX = CN` → 送中；其他两位国家码 → 正常。
- 结果来自 Google / Meta **自己**对当前出口 IP 的判定，不用第三方 GeoIP（第三方库与两家的实际判定经常不一致）。

## 无残留

- 数据只在 shell 变量与管道里处理，**不写任何文件、不建临时文件、不装包、不写日志、不存 Cookie**。
- 不依赖任何第三方 API / 外部服务，只访问 Google 与 Meta 自身页面。
- 一行命令拉取即用，跑完即走。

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
- 兼容 POSIX sh（dash / ash / busybox / bash / zsh），唯一依赖是带 `--compressed` 的 `curl`（macOS 自带、Linux 主流版本均支持）。
- 可替换 `raw.githubusercontent.com` 为任意 GitHub 镜像域名，脚本内容无需改动。
