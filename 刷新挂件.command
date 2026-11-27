#!/bin/bash
# 桌面挂件刷新脚本：把最新的 桌面小组件.html 同步进 app 包并重启挂件
# 用法：双击本文件即可；每周周报生成新 HTML 后运行一次

DIR="$(cd "$(dirname "$0")" && pwd)"
APP="$DIR/装机行情挂件.app"
SRC="$DIR/桌面小组件.html"
DST="$APP/Contents/Resources/桌面小组件.html"

echo "正在刷新装机行情挂件..."

if [ ! -f "$SRC" ]; then
  echo "错误：找不到 $SRC"; exit 1
fi
if [ ! -d "$APP" ]; then
  echo "错误：找不到 $APP"; exit 1
fi

cp "$SRC" "$DST"
# 同步价格数据文件，并把 JSON 内嵌进 bundle HTML。
# 原因：WKWebView 加载 file:// 页面时，fetch 同目录文件会被安全策略拦截（HTTP 0），
# 所以「获取最新价格」按钮改为读取内嵌数据；同时保留 JSON 文件供看板/自动化使用。
if [ -f "$DIR/价格序列.json" ]; then
  cp "$DIR/价格序列.json" "$APP/Contents/Resources/价格序列.json"
  python3 - "$DST" "$DIR/价格序列.json" <<'PY'
import sys, json, re
dst, jsp = sys.argv[1], sys.argv[2]
try:
    obj = json.load(open(jsp, encoding='utf-8'))
    payload = json.dumps(obj, ensure_ascii=False, separators=(',', ':')).replace('<', '\\u003c').replace('>', '\\u003e').replace('&', '\\u0026')
    s = open(dst, encoding='utf-8').read()
    s2, n = re.subn(r'(<script id="bundlePriceData" type="application/json">).*?(</script>)',
                    lambda m: m.group(1) + payload + m.group(2), s, count=1, flags=re.S)
    if n == 1:
        open(dst, 'w', encoding='utf-8').write(s2)
        print('价格数据已内嵌进挂件 HTML')
    else:
        print('警告：未找到 bundlePriceData 数据槽，按钮可能读不到数据')
except Exception as e:
    print('警告：内嵌价格数据失败：', e)
PY
fi
# 清掉隔离属性，避免 Gatekeeper 拦截
xattr -dr com.apple.quarantine "$APP" 2>/dev/null

# 重启挂件
killall "装机行情挂件" 2>/dev/null
sleep 0.5
open "$APP"
sleep 1

if pgrep -f "装机行情挂件.app/Contents/MacOS" > /dev/null; then
  echo "完成：挂件已刷新并显示在桌面右侧。"
else
  echo "警告：挂件进程未启动，请手动双击 $APP"
fi
