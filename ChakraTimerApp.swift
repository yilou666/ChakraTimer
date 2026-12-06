import SwiftUI
import UserNotifications

@main
struct ChakraTimerApp: App {
    @StateObject private var model = TimerModel()

    init() {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
                .onAppear { model.startPolling() }
        }
    }
}
