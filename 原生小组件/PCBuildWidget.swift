import WidgetKit
import SwiftUI
import Charts

private func dashboardURL(for payload: WidgetPayload) -> URL {
    URL(fileURLWithPath: payload.dashboardPath)
}

private func fallbackDashboardURL() -> URL {
    URL(fileURLWithPath: NSHomeDirectory() + "/Downloads/装机行情监测/周报看板.html")
}

private let widgetBG = Color(red: 0.055, green: 0.063, blue: 0.078)
private let widgetCard = Color.white.opacity(0.06)
private let widgetText = Color.white
private let widgetSub = Color.white.opacity(0.56)
private let priceUp = Color(red: 0.93, green: 0.31, blue: 0.33)
private let priceDown = Color(red: 0.25, green: 0.73, blue: 0.48)
private let priceWarn = Color(red: 0.96, green: 0.63, blue: 0.24)

private func money(_ value: Double) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    formatter.maximumFractionDigits = 0
    let body = formatter.string(from: NSNumber(value: value)) ?? String(Int(value))
    return "¥" + body
}

private func signedMoney(_ value: Double) -> String {
    if value > 0 { return "+" + money(value) }
    if value < 0 { return "-" + money(abs(value)) }
    return "±" + money(0)
}

private func priceChange(_ component: ComponentSnapshot) -> Double {
    guard component.points.count >= 2 else { return 0 }
    return component.points[component.points.count - 1].value
        - component.points[component.points.count - 2].value
}

private func changeColor(_ value: Double) -> Color {
    if value > 0 { return priceUp }
    if value < 0 { return priceDown }
    return widgetSub
}

private func statusColor(status: String, delta: Double) -> Color {
    if status.contains("临界") { return priceWarn }
    if delta > 0 { return priceUp }
    if delta < 0 { return priceDown }
    return priceWarn
}

extension WidgetPayload {
    static var preview: WidgetPayload {
        WidgetPayload(
            syncedAt: "2026-11-25 15:47",
            quoteDate: "2026-11-25",
            dashboardPath: NSHomeDirectory() + "/Downloads/装机行情监测/周报看板.html",
            budget: 15000,
            total: 16801,
            delta: 1801,
            status: "未达成",
            fixed: 3904,
            gpu: ComponentSnapshot(
                name: "技嘉 雪鹰 AERO OC 5060Ti 16G",
                price: 7399,
                points: [
                    PricePoint(date: "2025-04", value: 3599),
                    PricePoint(date: "2026-11", value: 3499)
                ]
            ),
            ram: ComponentSnapshot(
                name: "DDR5 32GB（16GB×2）",
                price: 3499,
                points: [
                    PricePoint(date: "2026-07", value: 2799),
                    PricePoint(date: "2026-11", value: 2899)
                ]
            ),
            ssd: ComponentSnapshot(
                name: "致态 TiPlus7100s 2TB",
                price: 1999,
                points: [
                    PricePoint(date: "2026-09", value: 1660),
                    PricePoint(date: "2026-11", value: 1999)
                ]
            ),
            note: "预算锁定 15000 不上调；达标不等于必须出手。"
        )
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let payload: WidgetPayload?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), payload: .preview)
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> Void) {
        completion(SimpleEntry(date: Date(), payload: WidgetDataStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> Void) {
        let entry = SimpleEntry(date: Date(), payload: WidgetDataStore.load())
        let next = Calendar.current.nextDate(
            after: Date(),
            matching: DateComponents(hour: 8, minute: 35),
            matchingPolicy: .nextTime
        ) ?? Date().addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct TrendChart: View {
    let points: [PricePoint]
    let color: Color

    var body: some View {
        Chart(points, id: \.date) { point in
            LineMark(
                x: .value("日期", point.date),
                y: .value("价格", point.value)
            )
            .lineStyle(StrokeStyle(lineWidth: 2))
            .foregroundStyle(color)

            PointMark(
                x: .value("日期", point.date),
                y: .value("价格", point.value)
            )
            .symbolSize(18)
            .foregroundStyle(color)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: .automatic(includesZero: false))
    }
}

struct BudgetBar: View {
    let ratio: CGFloat
    let color: Color

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.12))
                Capsule()
                    .fill(color)
                    .frame(width: min(geometry.size.width, geometry.size.width * ratio))
            }
        }
        .frame(height: 6)
    }
}

struct SmallWidgetView: View {
    let payload: WidgetPayload

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 5) {
                Image(systemName: "desktopcomputer")
                Text("装机行情")
                Spacer()
            }
            .font(.caption2)
            .foregroundStyle(widgetSub)

            Text(money(payload.total))
                .font(.system(size: 29, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(widgetText)

            Text(payload.status)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(statusColor(status: payload.status, delta: payload.delta))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(statusColor(status: payload.status, delta: payload.delta).opacity(0.16))
                .clipShape(Capsule())

            Spacer(minLength: 0)

            BudgetBar(
                ratio: CGFloat(min(payload.total / max(payload.budget, 1), 1.2)),
                color: statusColor(status: payload.status, delta: payload.delta)
            )

            HStack {
                Text("预算 \(money(payload.budget))")
                Spacer()
                Text(payload.delta >= 0 ? "超 \(money(payload.delta))" : "余 \(money(-payload.delta))")
                    .foregroundStyle(statusColor(status: payload.status, delta: payload.delta))
            }
            .font(.caption2)
            .foregroundStyle(widgetSub)

            Text("快照 \(payload.quoteDate)")
                .font(.system(size: 9))
                .foregroundStyle(widgetSub.opacity(0.75))
        }
        .padding(14)
    }
}

struct MediumWidgetView: View {
    let payload: WidgetPayload

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "desktopcomputer")
                    Text("装机行情 · 目标配置")
                    Spacer()
                }
                .font(.caption2)
                .foregroundStyle(widgetSub)

                Text(money(payload.total))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(widgetText)

                Text(payload.status)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(statusColor(status: payload.status, delta: payload.delta))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(statusColor(status: payload.status, delta: payload.delta).opacity(0.16))
                    .clipShape(Capsule())

                BudgetBar(
                    ratio: CGFloat(min(payload.total / max(payload.budget, 1), 1.2)),
                    color: statusColor(status: payload.status, delta: payload.delta)
                )

                HStack {
                    Text("预算 \(money(payload.budget))")
                    Spacer()
                    Text(payload.delta >= 0 ? "超 \(money(payload.delta))" : "余 \(money(-payload.delta))")
                }
                .font(.caption2)
                .foregroundStyle(widgetSub)

                Spacer(minLength: 0)

                VStack(alignment: .leading, spacing: 2) {
                    Text("固定项 \(money(payload.fixed))")
                    Text("快照 \(payload.quoteDate)")
                }
                .font(.system(size: 9))
                .foregroundStyle(widgetSub.opacity(0.75))
            }
            .frame(width: 170)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("显卡走势")
                        .font(.caption2.weight(.semibold))
                    Spacer()
                    Text(signedMoney(priceChange(payload.gpu)))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(changeColor(priceChange(payload.gpu)))
                }
                .foregroundStyle(widgetText)

                TrendChart(points: payload.gpu.points, color: priceUp)

                HStack {
                    Text(payload.gpu.points.first?.date ?? "")
                    Spacer()
                    Text(payload.gpu.points.last?.date ?? "")
                }
                .font(.system(size: 9))
                .foregroundStyle(widgetSub)

                Divider().background(Color.white.opacity(0.12))

                VStack(alignment: .leading, spacing: 3) {
                    Text(payload.gpu.name)
                        .font(.caption2.weight(.medium))
                        .lineLimit(2)
                        .foregroundStyle(widgetText)
                    Text("参考价 \(money(payload.gpu.price))")
                        .font(.system(size: 9))
                        .foregroundStyle(widgetSub)
                }

                Spacer(minLength: 0)

                Link("打开完整看板", destination: dashboardURL(for: payload))
                    .font(.system(size: 9))
                    .foregroundStyle(widgetSub)
            }
        }
        .padding(14)
    }
}

struct LargeWidgetView: View {
    let payload: WidgetPayload

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("装机行情 · 目标配置")
                        .font(.caption2)
                        .foregroundStyle(widgetSub)
                    Text(money(payload.total))
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(widgetText)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text(payload.status)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(statusColor(status: payload.status, delta: payload.delta))
                    Text(payload.delta >= 0 ? "超预算 \(money(payload.delta))" : "预算内余 \(money(-payload.delta))")
                        .font(.system(size: 9))
                        .foregroundStyle(widgetSub)
                }
            }

            BudgetBar(
                ratio: CGFloat(min(payload.total / max(payload.budget, 1), 1.2)),
                color: statusColor(status: payload.status, delta: payload.delta)
            )

            HStack {
                Text("预算 \(money(payload.budget))")
                Spacer()
                Text("固定项 \(money(payload.fixed))")
                Spacer()
                Text("行情 \(payload.quoteDate)")
                Spacer()
                Text("同步 \(payload.syncedAt)")
            }
            .font(.system(size: 9))
            .foregroundStyle(widgetSub)

            Divider().background(Color.white.opacity(0.12))

            LargeComponentRow(
                title: "显卡",
                component: payload.gpu,
                color: priceUp
            )
            LargeComponentRow(
                title: "内存",
                component: payload.ram,
                color: priceWarn
            )
            LargeComponentRow(
                title: "固态",
                component: payload.ssd,
                color: priceDown
            )

            Spacer(minLength: 0)

            HStack {
                Text(payload.note)
                    .font(.system(size: 8))
                    .foregroundStyle(widgetSub.opacity(0.7))
                    .lineLimit(2)
                Spacer()
                Link("完整看板", destination: dashboardURL(for: payload))
                    .font(.system(size: 9))
                    .foregroundStyle(widgetSub)
            }
        }
        .padding(14)
    }
}

struct LargeComponentRow: View {
    let title: String
    let component: ComponentSnapshot
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(widgetText)
                Text(component.name)
                    .font(.system(size: 9))
                    .foregroundStyle(widgetSub)
                    .lineLimit(1)
                Spacer()
                Text(money(component.price))
                    .font(.caption2.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(widgetText)
                Text(signedMoney(priceChange(component)))
                    .font(.system(size: 9))
                    .foregroundStyle(changeColor(priceChange(component)))
            }
            TrendChart(points: component.points, color: color)
                .frame(height: 34)
        }
    }
}

struct EmptyWidgetView: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.title2)
                .foregroundStyle(widgetSub)
            Text("尚未同步数据")
                .font(.caption.weight(.semibold))
                .foregroundStyle(widgetText)
            Text("运行同步小组件数据.command 后重新添加小组件")
                .font(.system(size: 9))
                .multilineTextAlignment(.center)
                .foregroundStyle(widgetSub)
        }
        .padding(12)
    }
}

struct PCBuildWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SimpleEntry

    var body: some View {
        Group {
            if let payload = entry.payload {
                switch family {
                case .systemSmall:
                    SmallWidgetView(payload: payload)
                case .systemMedium:
                    MediumWidgetView(payload: payload)
                default:
                    LargeWidgetView(payload: payload)
                }
            } else {
                EmptyWidgetView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(widgetBG)
        .widgetURL(entry.payload.map(dashboardURL(for:)) ?? fallbackDashboardURL())
    }
}

struct PCBuildWidget: Widget {
    let kind: String = "PCBuildWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            PCBuildWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("装机行情")
        .description("目标配置的预算、总价与三大件价格快照")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct PCBuildWidgetBundle: WidgetBundle {
    var body: some Widget {
        PCBuildWidget()
    }
}
