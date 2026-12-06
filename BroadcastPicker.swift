import SwiftUI
import ReplayKit
import UIKit

/// 启动系统录屏的控件。iOS 只允许用这个系统控件拉起广播扩展，不能自绘按钮。
struct BroadcastPicker: UIViewRepresentable {

    static var extensionID: String {
        (Bundle.main.bundleIdentifier ?? "com.yourname.chakratimer") + ".broadcast"
    }

    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        // 新版 SDK（Xcode 27+）已移除 init(frame:preferredExtension:)，
        // 改用 init(frame:) + KVC 设置，兼容新旧 SDK。
        let view = RPSystemBroadcastPickerView(
            frame: CGRect(x: 0, y: 0, width: 60, height: 60)
        )
        view.showsMicrophoneButton = false

        let selector = Selector(("setPreferredExtension:"))
        if view.responds(to: selector) {
            view.setValue(Self.extensionID, forKey: "preferredExtension")
        }
        return view
    }

    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {}
}
