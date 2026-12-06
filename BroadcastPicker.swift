import SwiftUI
import ReplayKit

/// 启动系统录屏的控件。iOS 只允许用这个系统控件拉起广播扩展，不能自绘按钮。
struct BroadcastPicker: UIViewRepresentable {

    static var extensionID: String {
        (Bundle.main.bundleIdentifier ?? "com.yourname.chakratimer") + ".broadcast"
    }

    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let view = RPSystemBroadcastPickerView(
            frame: CGRect(x: 0, y: 0, width: 60, height: 60),
            preferredExtension: Self.extensionID
        )
        view.showsMicrophoneButton = false
        return view
    }

    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {}
}
