#!/usr/bin/env python3
# 把 价格序列.json 的已查证快照转换成 WidgetKit 可读取的紧凑载荷。
# 原生小组件运行在沙盒里，不能直接读 Downloads；必须写到 App Group 共享容器。
# 缺失价格一律不按 0 元处理：宁可不更新，也不让旧快照被误判为达标。

import json
from datetime import datetime
from pathlib import Path

GROUP_ID = "group.com.workbuddy.pcbuild"
BASE = Path(__file__).resolve().parent.parent
SOURCE = BASE / "价格序列.json"
GROUP_DIR = Path.home() / "Library" / "Group Containers" / GROUP_ID
GROUP_FILE = GROUP_DIR / "PCBuildWidgetData.json"
LOCAL_COPY = BASE / "原生小组件" / "PCBuildWidgetData.json"


def number(value):
    try:
        result = float(value)
    except (TypeError, ValueError):
        return None
    return result if result > 0 else None


def points(rows):
    result = []
    for row in rows or []:
        value = number(row.get("value"))
        if not row.get("date") or value is None:
            continue
        result.append({"date": str(row["date"]), "value": value})
    return result


def main():
    if not SOURCE.exists():
        raise SystemExit("找不到价格序列：%s" % SOURCE)

    data = json.loads(SOURCE.read_text(encoding="utf-8"))
    snapshot = data.get("当前快照", {})
    target = data.get("目标配置测算", {})
    series = data.get("series", {})

    budget = number(target.get("预算"))
    total = number(target.get("整机估算"))
    prices = {
        "显卡": number(snapshot.get("gpu", {}).get("价格")),
        "内存": number(snapshot.get("dram32", {}).get("价格")),
        "固态": number(snapshot.get("nand2tb", {}).get("价格")),
    }
    fixed = number(snapshot.get("固定项合计"))
    if fixed is None:
        parts = [number(snapshot.get(k, {}).get("价格"))
                 for k in ("cpu", "主板", "散热器", "机箱", "电源")]
        fixed = sum(parts) if all(p is not None for p in parts) else None
    prices["固定项"] = fixed

    missing = [name for name, value in
               [("预算", budget), ("整机估算", total)] + list(prices.items())
               if value is None]
    if missing:
        raise SystemExit("快照缺少有效价格：%s；保留上次小组件数据，不按 0 元计算" % "、".join(missing))

    delta = total - budget
    if delta <= 0:
        status = "达标"
    elif delta <= 1000:
        status = "临界"
    else:
        status = "未达成"

    payload = {
        "syncedAt": datetime.now().strftime("%Y-%m-%d %H:%M"),
        "quoteDate": snapshot.get("日期") or "行情日期未标注",
        "dashboardPath": str(BASE / "周报看板.html"),
        "budget": budget,
        "total": total,
        "delta": delta,
        "status": status,
        "fixed": fixed,
        "gpu": {
            "name": snapshot.get("gpu", {}).get("型号", "未标注型号"),
            "price": prices["显卡"],
            "points": points(series.get("gpu5060ti")),
        },
        "ram": {
            "name": snapshot.get("dram32", {}).get("型号", "DDR5 32GB（16GB×2）"),
            "price": prices["内存"],
            "points": points(series.get("dram32")),
        },
        "ssd": {
            "name": snapshot.get("nand2tb", {}).get("型号", "2TB TLC PCIe 4.0"),
            "price": prices["固态"],
            "points": points(series.get("nand2tb")),
        },
        "note": target.get("出手提示", "预算锁定，不因行情传闻上调；达标不等于必须出手。"),
    }

    text = json.dumps(payload, ensure_ascii=False, indent=2)

    group_status = "未写入"
    try:
        GROUP_DIR.mkdir(parents=True, exist_ok=True)
        GROUP_FILE.write_text(text, encoding="utf-8")
        group_status = str(GROUP_FILE)
    except OSError as exc:
        group_status = "写入失败（%s）；请双击 .command 在Finder中授权后重试" % exc

    LOCAL_COPY.parent.mkdir(parents=True, exist_ok=True)
    LOCAL_COPY.write_text(text, encoding="utf-8")

    print("已生成原生小组件数据")
    print("行情日期：%s / 同步时间：%s" % (payload["quoteDate"], payload["syncedAt"]))
    print("共享容器：%s" % group_status)
    print("本机副本：%s" % LOCAL_COPY)
    print("整机：¥%d / 预算：¥%d / 差额：¥%d / 状态：%s"
          % (total, budget, delta, status))


if __name__ == "__main__":
    main()
