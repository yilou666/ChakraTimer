import ReplayKit
import CoreMedia
import CoreVideo
import UserNotifications
import Foundation

/// 录屏扩展主类。
/// 职责：拿到游戏画面帧 → 交给检测器 → 判定被扣 → 写时间戳 + 发本地通知。
class SampleHandler: RPBroadcastSampleHandler {

    private let detector = ChakraDetector()

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        detector.reset()
        detector.onTrigger = { [weak self] in
            self?.handleTriggered()
        }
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
    }

    // MARK: - 触发处理
    private func handleTriggered() {
        SharedStore.lastTrigger = Date()   // 有 App Group 时主 App 会读到并联动圆环

        // 兜底提醒：扩展里不能出声/震动，只能走本地通知（声音由系统播放）
        scheduleNotification(title: "查克拉被扣",
                             body: "15 秒倒计时开始",
                             after: 0.2,
                             sound: .default)
        scheduleNotification(title: "15 秒到",
                             body: "注意对手下一波节奏",
                             after: 15,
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
