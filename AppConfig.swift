import Foundation
import CoreGraphics

/// 从两个 target 各自 Bundle 内的 Config.plist 读取参数。
/// 支持多个 ROI：roi = 己方查克拉条，roi2 = 对方查克拉条（都可省略）。
struct AppConfig {
    let appGroupID: String      // 留空 = 不用 App Groups（免费签名也能跑）
    let rois: [CGRect]          // 归一化坐标，原点=左上角
    let changeThreshold: Double // 列剖面变化率阈值 0.05~0.30
    let cooldown: Double        // 触发冷却秒数
    let frameDivider: Int       // 每 N 帧分析一次

    var roi: CGRect { rois.first ?? CGRect(x: 0.08, y: 0.87, width: 0.84, height: 0.05) }

    static let shared: AppConfig = {
        let fallbackRect = CGRect(x: 0.08, y: 0.87, width: 0.84, height: 0.05)
        let fallback = AppConfig(
            appGroupID: "",
            rois: [fallbackRect],
            changeThreshold: 0.12,
            cooldown: 16,
            frameDivider: 4
        )
        guard let url = Bundle.main.url(forResource: "Config", withExtension: "plist"),
              let raw = NSDictionary(contentsOf: url) as? [String: Any] else {
            return fallback
        }

        var rects: [CGRect] = []
        for key in ["roi", "roi2", "roi3"] {
            if let a = raw[key] as? [Double], a.count == 4,
               a[2] > 0.001, a[3] > 0.001 {
                rects.append(CGRect(x: a[0], y: a[1], width: a[2], height: a[3]))
            }
        }
        if rects.isEmpty { rects = [fallbackRect] }

        return AppConfig(
            appGroupID: raw["appGroupID"] as? String ?? "",
            rois: rects,
            changeThreshold: raw["changeThreshold"] as? Double ?? 0.12,
            cooldown: raw["cooldown"] as? Double ?? 16,
            frameDivider: raw["frameDivider"] as? Int ?? 4
        )
    }()
}
