import SwiftUI
import UIKit
import UserNotifications

struct ContentView: View {
    @ObservedObject var model: TimerModel

    @State private var notifyStatus = "读取中…"
    @State private var hasExtension = false

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {

                // 倒计时圆环
                ZStack {
                    Circle()
                        .stroke(Color.gray.opacity(0.22), lineWidth: 18)

                    Circle()
                        .trim(from: 0,
                              to: model.isRunning ? CGFloat(model.remaining / model.duration) : 1)
                        .stroke(
                            model.isRunning && model.remaining <= 5 ? Color.red : Color.cyan,
                            style: StrokeStyle(lineWidth: 18, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 0.05), value: model.remaining)

                    VStack(spacing: 4) {
                        Text(model.isRunning ? "\(Int(ceil(model.remaining)))" : "15")
                            .font(.system(size: 68, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text(model.isRunning ? "秒" : "待机")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 250, height: 250)
                .padding(.top, 8)

                Text("本局已触发 \(model.total) 次")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                // 启动录屏
                VStack(spacing: 8) {
                    BroadcastPicker()
                        .frame(width: 60, height: 60)
                        .background(Color(.secondarySystemBackground), in: Circle())
                    Text("点这个按钮 → 选 ChakraTimer → 开始录屏")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                Button {
                    model.fire()
                } label: {
                    Label("手动触发一次（测试倒计时）", systemImage: "timer")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                // 自检
                VStack(alignment: .leading, spacing: 10) {
                    Text("自检")
                        .font(.headline)
                    infoRow("通知权限", notifyStatus)
                    infoRow("录屏扩展", hasExtension ? "已打包 ✅" : "缺失 ❌")
                    Button {
                        testNotification()
                    } label: {
                        Label("发一条测试通知", systemImage: "bell.badge")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
                .task { refreshAuth() }

                // 当前配置展示
                VStack(alignment: .leading, spacing: 10) {
                    Text("当前检测参数")
                        .font(.headline)

                    let cfg = AppConfig.shared
                    infoRow("检测区域 x", String(format: "%.3f", cfg.roi.minX))
                    infoRow("检测区域 y", String(format: "%.3f", cfg.roi.minY))
                    infoRow("检测区域 w", String(format: "%.3f", cfg.roi.width))
                    infoRow("检测区域 h", String(format: "%.3f", cfg.roi.height))
                    infoRow("灵敏度阈值", String(format: "%.0f%%", cfg.changeThreshold * 100))
                    infoRow("冷却时间", "\(Int(cfg.cooldown)) 秒")
                    infoRow("App Group", cfg.appGroupID.isEmpty ? "未启用（免费签名模式）" : cfg.appGroupID)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 8) {
                    Text("使用步骤")
                        .font(.headline)
                    Text("1. 打开火影手游，进入对局\n2. 下滑控制中心，长按录屏圆点\n3. 列表里选中 ChakraTimer 的扩展，点开始\n4. 扣查克拉时自动判定，15 秒后收到通知")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))

                Text("参数在 Config.plist 里改，改完重新打包即可。")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .padding(.bottom, 24)
            }
            .padding(.horizontal, 20)
        }
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.subheadline.monospacedDigit()).foregroundStyle(.primary)
        }
    }

    private func refreshAuth() {
        hasExtension = FileManager.default.fileExists(
            atPath: Bundle.main.bundlePath + "/PlugIns/BroadcastExtension.appex")
        UNUserNotificationCenter.current().getNotificationSettings { st in
            var text: String
            switch st.authorizationStatus {
            case .authorized: text = "已授权"
            case .denied: text = "被拒绝"
            case .notDetermined: text = "未询问"
            case .provisional: text = "临时授权"
            case .ephemeral: text = "临时"
            @unknown default: text = "未知"
            }
            text += st.alertSetting == .enabled ? " · 横幅开" : " · 横幅关"
            text += st.soundSetting == .enabled ? " · 声音开" : " · 声音关"
            DispatchQueue.main.async { notifyStatus = text }
        }
    }

    private func testNotification() {
        let c = UNMutableNotificationContent()
        c.title = "测试通知"
        c.body = "看到这条 = 通知链路正常"
        c.sound = .default
        let req = UNNotificationRequest(identifier: "test-\(UUID().uuidString)",
                                        content: c,
                                        trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false))
        UNUserNotificationCenter.current().add(req) { err in
            DispatchQueue.main.async {
                if let e = err { notifyStatus = "发送失败：\(e.localizedDescription)" }
                else { notifyStatus = "已发送，等 1 秒" }
            }
        }
    }
}
