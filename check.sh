#!/bin/sh
# check.sh · IP-CN - 一行检测 Google / Meta 是否"送中"
#
# 用法:
#   curl -fsSL https://raw.githubusercontent.com/321CMO/ip-cn/main/check.sh | sh
#   curl -fsSL https://raw.githubusercontent.com/321CMO/ip-cn/main/check.sh | sh -s -- -6
#
# 特性: 仅依赖 POSIX sh + curl；不写任何文件、不留临时文件、不装包、不调第三方服务。
# 退出码: 0=全部正常  1=至少一项送中  2=有项目获取失败(且无送中)  64=参数错误  127=缺少 curl

set -u

UA_CHROME='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'
UA_IPHONE='Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1'

FAMILY='IPv4'
CURL_IP='-4'

usage() {
  cat <<'EOF'
用法: check.sh [-4|-6] [-h]

  -4   用 IPv4 检测（默认）
  -6   用 IPv6 检测
  -h   显示本帮助

一行运行:
  curl -fsSL https://raw.githubusercontent.com/321CMO/ip-cn/main/check.sh | sh
  curl -fsSL https://raw.githubusercontent.com/321CMO/ip-cn/main/check.sh | sh -s -- -6
EOF
}

while getopts '46h' opt; do
  case "$opt" in
    4) FAMILY='IPv4'; CURL_IP='-4' ;;
    6) FAMILY='IPv6'; CURL_IP='-6' ;;
    h) usage; exit 0 ;;
    *) usage >&2; exit 64 ;;
  esac
done
shift $((OPTIND - 1))

if ! command -v curl >/dev/null 2>&1; then
  echo "错误：未找到 curl，本脚本只依赖 curl。" >&2
  exit 127
fi

# 只在交互终端上色；重定向/管道时输出纯文本
if [ -t 1 ]; then
  TTY=1
  RED=$(printf '\033[31m')
  GRN=$(printf '\033[32m')
  YEL=$(printf '\033[33m')
  CYN=$(printf '\033[36m')
  DIM=$(printf '\033[2m')
  BLD=$(printf '\033[1m')
  RST=$(printf '\033[0m')
else
  TTY=0
  RED=''; GRN=''; YEL=''; CYN=''; DIM=''; BLD=''; RST=''
fi

curl_err_text() {
  case "$1" in
    5)  printf '代理错误' ;;
    6)  printf 'DNS 解析失败' ;;
    7)  printf '无法连接' ;;
    28) printf '连接超时' ;;
    35) printf 'TLS 握手失败' ;;
    52) printf '空响应' ;;
    56) printf '连接被重置' ;;
    60) printf '证书校验失败' ;;
    *)  printf 'curl 错误 %s' "$1" ;;
  esac
}

# 取页面里的判定字段；先测主页面，取不到自动换备用页
# 结果写入全局变量（避免子 shell 丢失失败原因）
GOOGLE_CODE=''; GOOGLE_REASON=''
fetch_google() {
  for url in \
    'https://www.youtube.com/premium' \
    'https://www.youtube.com/'; do
    resp=$(curl -s --compressed $CURL_IP --connect-timeout 6 -m 12 -A "$UA_CHROME" \
      -w '\n__HTTP__%{http_code}' "$url" 2>/dev/null)
    rc=$?
    if [ "$rc" != 0 ]; then
      GOOGLE_REASON=$(curl_err_text "$rc")
      continue
    fi
    http=${resp##*__HTTP__}
    GOOGLE_CODE=$(printf '%s' "$resp" | grep -oE '"GL":"[A-Z]{2}"' | head -n 1 | cut -d'"' -f4)
    if [ -n "$GOOGLE_CODE" ]; then
      GOOGLE_REASON=''
      return 0
    fi
    GOOGLE_REASON="页面无判定字段 (HTTP $http)"
  done
  GOOGLE_CODE=''
  return 1
}

META_CODE=''; META_REASON=''
fetch_meta() {
  for url in \
    'https://www.instagram.com/accounts/signup/phone/' \
    'https://www.instagram.com/'; do
    resp=$(curl -s --compressed $CURL_IP --connect-timeout 6 -m 12 -A "$UA_IPHONE" \
      -w '\n__HTTP__%{http_code}' "$url" 2>/dev/null)
    rc=$?
    if [ "$rc" != 0 ]; then
      META_REASON=$(curl_err_text "$rc")
      continue
    fi
    http=${resp##*__HTTP__}
    META_CODE=$(printf '%s' "$resp" | grep -oE '"country_code":"[A-Z]{2}"' | head -n 1 | cut -d'"' -f4)
    if [ -n "$META_CODE" ]; then
      META_REASON=''
      return 0
    fi
    META_REASON="页面无判定字段 (HTTP $http)"
  done
  META_CODE=''
  return 1
}

# 判定：CN=送中；其他两位国家码=正常；空=获取失败
judge() {
  if [ -z "$1" ]; then
    printf 'unknown'
  elif [ "$1" = 'CN' ]; then
    printf 'cn'
  else
    printf 'ok'
  fi
}

print_row_tty() {
  if [ -z "$2" ]; then
    if [ -n "$3" ]; then
      printf '   %s!%s  %-16s  %s获取失败%s %s· %s%s\n' "$YEL" "$RST" "$1" "$YEL" "$RST" "$DIM" "$3" "$RST"
    else
      printf '   %s!%s  %-16s  %s获取失败%s\n' "$YEL" "$RST" "$1" "$YEL" "$RST"
    fi
  elif [ "$2" = 'CN' ]; then
    printf '   %s✗%s  %-16s  %s送中 · CN%s\n' "$RED" "$RST" "$1" "$RED$BLD" "$RST"
  else
    printf '   %s✓%s  %-16s  %s正常 · %s%s\n' "$GRN" "$RST" "$1" "$GRN" "$2" "$RST"
  fi
}

print_row_plain() {
  if [ -z "$2" ]; then
    if [ -n "$3" ]; then
      printf '  %-16s 获取失败 (%s)\n' "$1" "$3"
    else
      printf '  %-16s 获取失败\n' "$1"
    fi
  elif [ "$2" = 'CN' ]; then
    printf '  %-16s 送中 (CN)\n' "$1"
  else
    printf '  %-16s 正常 (%s)\n' "$1" "$2"
  fi
}

fetch_google
fetch_meta

GOOGLE_STATE=$(judge "$GOOGLE_CODE")
META_STATE=$(judge "$META_CODE")

EXIT=0
if [ "$GOOGLE_STATE" = 'cn' ] || [ "$META_STATE" = 'cn' ]; then
  EXIT=1
elif [ "$GOOGLE_STATE" = 'unknown' ] || [ "$META_STATE" = 'unknown' ]; then
  EXIT=2
fi

CONCL=''
if [ "$EXIT" = '1' ]; then
  [ "$GOOGLE_STATE" = 'cn' ] && CONCL='Google 送中'
  [ "$META_STATE" = 'cn' ] && { [ -n "$CONCL" ] && CONCL="$CONCL · "; CONCL="${CONCL}Meta 送中"; }
  if [ "$GOOGLE_STATE" = 'unknown' ] || [ "$META_STATE" = 'unknown' ]; then
    CONCL="$CONCL · 另一项获取失败"
  fi
elif [ "$EXIT" = '2' ]; then
  CONCL='部分检测失败（网络不通或页面结构变化），未能判定'
else
  CONCL='Google 与 Meta 均未送中'
fi

if [ "$TTY" = '1' ]; then
  NOW=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || true)
  HR='━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━'
  SUB='────────────────────────────────────────────────────'

  printf '\n  %s%s%s\n' "$CYN$DIM" "$HR" "$RST"
  printf '   %s%s%s\n' "$BLD" 'Google / Meta 送中检测' "$RST"
  if [ -n "$NOW" ]; then
    printf '   %s出口 %s · %s%s\n' "$DIM" "$FAMILY" "$NOW" "$RST"
  else
    printf '   %s出口 %s%s\n' "$DIM" "$FAMILY" "$RST"
  fi
  printf '  %s%s%s\n\n' "$DIM" "$SUB" "$RST"
  print_row_tty 'Google / YouTube' "$GOOGLE_CODE" "$GOOGLE_REASON"
  print_row_tty 'Meta / Instagram' "$META_CODE" "$META_REASON"
  printf '\n  %s%s%s\n' "$DIM" "$SUB" "$RST"
  if [ "$EXIT" = '1' ]; then
    printf '   %s✗%s  %s结论：%s%s\n' "$RED" "$RST" "$BLD" "$CONCL" "$RST"
  elif [ "$EXIT" = '2' ]; then
    printf '   %s!%s  %s结论：%s%s\n' "$YEL" "$RST" "$BLD" "$CONCL" "$RST"
  else
    printf '   %s✓%s  %s结论：%s%s\n' "$GRN" "$RST" "$BLD" "$CONCL" "$RST"
  fi
  HARM_G="$DIM"
  [ "$GOOGLE_STATE" = 'cn' ] && HARM_G="$YEL"
  HARM_M="$DIM"
  [ "$META_STATE" = 'cn' ] && HARM_M="$YEL"
  printf '   %sℹ%s  %sGoogle 送中：YouTube 没广告，但 Gemini、AI Studio 地区不支持，%s\n' "$HARM_G" "$RST" "$HARM_G" "$RST"
  printf '                   %sGoogle Voice、Play/Ads 容易风控%s\n' "$HARM_G" "$RST"
  printf '   %sℹ%s  %sMeta 送中：IG 很多音乐不播放，登录老弹验证码，广告账户审核变严、容易封%s\n' "$HARM_M" "$RST" "$HARM_M" "$RST"
  printf '  %s%s%s\n\n' "$CYN$DIM" "$HR" "$RST"
else
  printf '\n送中检测 (%s)\n\n' "$FAMILY"
  print_row_plain 'Google / YouTube' "$GOOGLE_CODE" "$GOOGLE_REASON"
  print_row_plain 'Meta / Instagram' "$META_CODE" "$META_REASON"
  printf '\n结论：%s\n' "$CONCL"
  printf '送中危害：\n'
  printf '  Google 送中：YouTube 没广告，但 Gemini、AI Studio 地区不支持，\n'
  printf '               Google Voice、Play/Ads 容易风控\n'
  printf '  Meta 送中：IG 很多音乐不播放，登录老弹验证码，广告账户审核变严、容易封\n\n'
fi

exit "$EXIT"
