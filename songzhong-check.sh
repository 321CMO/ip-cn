#!/bin/sh
# songzhong-check.sh - 一行检测 Google / Meta 是否"送中"
#
# 用法:
#   curl -fsSL https://raw.githubusercontent.com/321CMO/zhong-check/main/songzhong-check.sh | sh
#   curl -fsSL https://raw.githubusercontent.com/321CMO/zhong-check/main/songzhong-check.sh | sh -s -- -6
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
用法: songzhong-check.sh [-6] [-h]

  -4   用 IPv4 检测（默认）
  -6   用 IPv6 检测
  -h   显示本帮助

一行运行:
  curl -fsSL https://raw.githubusercontent.com/321CMO/zhong-check/main/songzhong-check.sh | sh
  curl -fsSL https://raw.githubusercontent.com/321CMO/zhong-check/main/songzhong-check.sh | sh -s -- -6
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

# 只在交互终端上色，重定向/管道时输出纯文本
if [ -t 1 ]; then
  RED=$(printf '\033[31m')
  GRN=$(printf '\033[32m')
  YEL=$(printf '\033[33m')
  DIM=$(printf '\033[2m')
  BLD=$(printf '\033[1m')
  RST=$(printf '\033[0m')
else
  RED=''; GRN=''; YEL=''; DIM=''; BLD=''; RST=''
fi

# Google: YouTube Premium 页面里 "GL":"XX" 即 Google 对当前出口 IP 的国家判定
get_google() {
  curl -s --compressed $CURL_IP --connect-timeout 6 -m 12 -A "$UA_CHROME" \
    'https://www.youtube.com/premium' 2>/dev/null |
    grep -oE '"GL":"[A-Z]{2}"' | head -n 1 | cut -d'"' -f4
}

# Meta: Instagram 注册页里 "country_code":"XX" 即 Meta 对当前出口 IP 的国家判定
# 主页面取不到时自动换备用页（Meta 个别边缘节点会抽风）
get_meta() {
  code=$(curl -s --compressed $CURL_IP --connect-timeout 6 -m 12 -A "$UA_IPHONE" \
    'https://www.instagram.com/accounts/signup/phone/' 2>/dev/null |
    grep -oE '"country_code":"[A-Z]{2}"' | head -n 1 | cut -d'"' -f4)
  if [ -z "$code" ]; then
    code=$(curl -s --compressed $CURL_IP --connect-timeout 6 -m 12 -A "$UA_IPHONE" \
      'https://www.instagram.com/' 2>/dev/null |
      grep -oE '"country_code":"[A-Z]{2}"' | head -n 1 | cut -d'"' -f4)
  fi
  printf '%s' "$code"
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

print_row() {
  if [ -z "$2" ]; then
    printf '  %-16s %s获取失败%s\n' "$1" "$YEL" "$RST"
  elif [ "$2" = 'CN' ]; then
    printf '  %-16s %s送中%s (%s)\n' "$1" "$RED" "$RST" "$2"
  else
    printf '  %-16s %s正常%s (%s)\n' "$1" "$GRN" "$RST" "$2"
  fi
}

GOOGLE_CODE=$(get_google)
META_CODE=$(get_meta)

GOOGLE_STATE=$(judge "$GOOGLE_CODE")
META_STATE=$(judge "$META_CODE")

printf '\n%s送中检测%s %s(%s)%s\n\n' "$BLD" "$RST" "$DIM" "$FAMILY" "$RST"
print_row 'Google/YouTube' "$GOOGLE_CODE"
print_row 'Meta/Instagram' "$META_CODE"
printf '\n'

EXIT=0
if [ "$GOOGLE_STATE" = 'cn' ] || [ "$META_STATE" = 'cn' ]; then
  EXIT=1
elif [ "$GOOGLE_STATE" = 'unknown' ] || [ "$META_STATE" = 'unknown' ]; then
  EXIT=2
fi

if [ "$EXIT" = '1' ]; then
  MSG=''
  [ "$GOOGLE_STATE" = 'cn' ] && MSG='Google 送中'
  [ "$META_STATE" = 'cn' ] && { [ -n "$MSG" ] && MSG="$MSG · "; MSG="${MSG}Meta 送中"; }
  printf '%s结论：%s%s\n' "$BLD" "$MSG" "$RST"
elif [ "$EXIT" = '2' ]; then
  printf '%s结论：%s部分检测失败（网络不通或页面结构变化），未能判定\n' "$BLD" "$RST"
else
  printf '%s结论：%sGoogle 与 Meta 均未送中\n' "$BLD" "$RST"
fi
printf '\n'

exit "$EXIT"
