import SwiftUI
import UIKit

@MainActor
final class TimerModel: ObservableObject {
    @Published var remaining: Double = 0
    @Published var isRunning = false
    @Published var total: Int = 0

    let duration: Double = 15

    private var pollTimer: Timer?
    private var uiTimer: Timer?
    private var lastSeen: Date = .distantPast
    private var start: Date?

    func startPolling() {
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.poll() }
        }
    }

    private func poll() {
        let stamp = SharedStore.lastTrigger
        guard stamp != .distantPast, stamp > lastSeen else { return }
        lastSeen = stamp
        fire()
    }

    func fire() {
        total += 1
        start = Date()
        isRunning = true
        remaining = duration

        uiTimer?.invalidate()
        uiTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    private func tick() {
        guard let s = start else { return }
        let left = duration - Date().timeIntervalSince(s)
        remaining = max(0, left)
        if left <= 0 {
            isRunning = false
            uiTimer?.invalidate()
            uiTimer = nil
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }
}
