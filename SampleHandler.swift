import ReplayKit
import CoreMedia
import CoreVideo
import UserNotifications
import Foundation

/// 录屏扩展主类。
/// 职责：拿到游戏画面帧 → 交给检测器 → 判定被扣 → 写时间戳 + 发本地通知。
class SampleHandler: RPBroadcastSampleHandler {

    private let detector = ChakraDetector()

    private var lastBeat = Date.distantPast
    private var beatCount = 0

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        detector.reset()
        detector.onTrigger = { [weak self] in
            self?.handleTriggered()
        }
        lastBeat = Date()
        scheduleNotification(title: "✅ 已开始分析",
                             body: "正在读取画面，等你打一局",
                             after: 0.5,
                             sound: nil)
    }

    override func broadcastPaused() {}
    override func broadcastResumed() {}

    override func broadcastFinished() {
        detector.onTrigger = nil
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer,
                                      with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        detector.process(pixelBuffer)

        // 自检心跳：每 10 秒报一次"看到了什么"，最多 10 次
        if beatCount < 10, Date().timeIntervalSince(lastBeat) > 10 {
            beatCount += 1
            lastBeat = Date()
            scheduleNotification(
                title: "📊 自检",
                body: "帧 \(detector.lastFrameSize) · 最大变化率 \(String(format: "%.3f", detector.lastMaxRatio)) · 阈值 \(String(format: "%.2f", AppConfig.shared.changeThreshold))",
                after: 0.05,
                sound: nil)
        }
    }

    // MARK: - 触发处理（任一方查克拉变化都会走到这里）
    private func handleTriggered() {
        SharedStore.lastTrigger = Date()   // 有 App Group 时主 App 会读到并联动圆环

        let center = UNUserNotificationCenter.current()
        // 新一轮开始：清掉上一轮还没弹出的通知，保证"重新计时"
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()

        // 兜底提醒：扩展里不能出声/震动，只能走本地通知（声音由系统播放）
        scheduleNotification(title: "查克拉被扣",
                             body: "15 秒倒计时开始",
                             after: 0.1,
                             sound: .default)
        scheduleNotification(title: "⚠️ 只剩 1 秒",
                             body: "注意对手下一波节奏",
                             after: 14,
                             sound: .default)
    }

    private func scheduleNotification(title: String,
                                      body: String,
                                      after delay: TimeInterval,
                                      sound: UNNotificationSound?) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = sound
        content.interruptionLevel = .timeSensitive

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(0.1, delay),
                                                        repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString,
                                            content: content,
                                            trigger: trigger)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}
