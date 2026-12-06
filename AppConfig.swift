import Foundation
import CoreGraphics

/// 从两个 target 各自 Bundle 内的 Config.plist 读取参数。
/// 想改查克拉条位置/灵敏度，只改 Config.plist，不用改代码。
struct AppConfig {
    let appGroupID: String      // 留空 = 不用 App Groups（免费签名也能跑）
    let roi: CGRect             // 归一化坐标，原点=左上角
    let changeThreshold: Double // 列剖面变化率阈值 0.05~0.30
    let cooldown: Double        // 触发冷却秒数
    let frameDivider: Int       // 每 N 帧分析一次

    static let shared: AppConfig = {
        let fallback = AppConfig(
            appGroupID: "",
            roi: CGRect(x: 0.08, y: 0.87, width: 0.84, height: 0.05),
            changeThreshold: 0.12,
            cooldown: 16,
            frameDivider: 4
        )
        guard let url = Bundle.main.url(forResource: "Config", withExtension: "plist"),
              let raw = NSDictionary(contentsOf: url) as? [String: Any] else {
            return fallback
        }
        let roiArray = raw["roi"] as? [Double] ?? [0.08, 0.87, 0.84, 0.05]
        guard roiArray.count == 4 else { return fallback }
        return AppConfig(
            appGroupID: raw["appGroupID"] as? String ?? "",
            roi: CGRect(x: roiArray[0], y: roiArray[1],
                        width: roiArray[2], height: roiArray[3]),
            changeThreshold: raw["changeThreshold"] as? Double ?? 0.12,
            cooldown: raw["cooldown"] as? Double ?? 16,
            frameDivider: raw["frameDivider"] as? Int ?? 4
        )
    }()
}
