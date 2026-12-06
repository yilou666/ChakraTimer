import Foundation

/// 主 App 与扩展之间的桥梁。
/// - 有 App Group（付费开发者账号/企业签名）：走共享 UserDefaults，主 App 界面能联动倒计时。
/// - 没有 App Group（免费 Apple ID）：自动退化为各自独立的 UserDefaults，
///   扩展仍会发本地通知，功能照样可用，只是主 App 圆环不会自动跳动。
enum SharedStore {

    static var defaults: UserDefaults {
        let gid = AppConfig.shared.appGroupID
        if !gid.isEmpty, let s = UserDefaults(suiteName: gid) {
            return s
        }
        return .standard
    }

    private static let kTrigger = "lastTrigger"

    /// 最近一次"检测到扣查克拉"的时间戳
    static var lastTrigger: Date {
        get { defaults.object(forKey: kTrigger) as? Date ?? .distantPast }
        set { defaults.set(newValue, forKey: kTrigger) }
    }
}
