import SwiftUI
import UIKit

struct ContentView: View {
    @ObservedObject var model: TimerModel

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
}
