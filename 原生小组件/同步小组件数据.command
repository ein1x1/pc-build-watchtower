#!/bin/zsh
set -e

SCRIPT="$(cd "$(dirname "$0")" && pwd)/同步小组件数据.py"
python3 "$SCRIPT"

osascript -e 'display notification "原生小组件数据已刷新" with title "装机行情"'
