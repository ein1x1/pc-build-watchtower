import Foundation

struct PricePoint: Codable {
    let date: String
    let value: Double
}

struct ComponentSnapshot: Codable {
    let name: String
    let price: Double
    let points: [PricePoint]
}

struct WidgetPayload: Codable {
    let syncedAt: String
    let quoteDate: String
    let dashboardPath: String
    let budget: Double
    let total: Double
    let delta: Double
    let status: String
    let fixed: Double
    let gpu: ComponentSnapshot
    let ram: ComponentSnapshot
    let ssd: ComponentSnapshot
    let note: String
}

enum WidgetDataStore {
    // App 与 Widget Extension 两个 target 必须同时勾选这个 App Group。
    // 若改成自己的 group id，同步脚本里的 GROUP_ID 也要一起改。
    static let suiteName = "group.com.workbuddy.pcbuild"
    static let fileName = "PCBuildWidgetData.json"

    static var fileURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: suiteName)?
            .appendingPathComponent(fileName)
    }

    static func load() -> WidgetPayload? {
        guard let url = fileURL,
              let data = try? Data(contentsOf: url),
              let payload = try? JSONDecoder().decode(WidgetPayload.self, from: data) else {
            return nil
        }
        return payload
    }
}
