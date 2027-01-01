import Foundation
import ActivityKit
import Combine

/// Coordinates starting, updating, and ending the Dynamic Island Live Activity.
@MainActor
final class LiveActivityManager: ObservableObject {
    static let shared = LiveActivityManager()

    @Published private(set) var isRunning: Bool = false
    @Published private(set) var lastErrorMessage: String?

    private var pulseTimer: Timer?
    private var pulsePhase: Bool = false

    private init() {
        refreshRunningState()
    }

    func refreshRunningState() {
        isRunning = !Activity<TodoActivityAttributes>.activities.isEmpty
    }

    func syncIfNeeded(store: TodoStore = .shared) {
        if store.settings.liveActivityEnabled {
            if Activity<TodoActivityAttributes>.activities.isEmpty {
                start(store: store)
            } else {
                update(store: store)
            }
            configurePulseTimer(store: store)
        } else {
            stopAll()
        }
    }

    func start(store: TodoStore = .shared) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            lastErrorMessage = "iPhone 설정 > 한눈에 > 실시간 현황을 켜주세요."
            isRunning = false
            return
        }

        // Prevent duplicate Live Activities in Dynamic Island.
        if !Activity<TodoActivityAttributes>.activities.isEmpty {
            update(store: store)
            return
        }

        let attributes = TodoActivityAttributes(appName: "한눈에")
        let state = store.makeContentState(pulsePhase: pulsePhase)

        do {
            _ = try Activity.request(
                attributes: attributes,
                content: ActivityContent(state: state, staleDate: nil),
                pushType: nil
            )
            lastErrorMessage = nil
            isRunning = true
            configurePulseTimer(store: store)
        } catch {
            lastErrorMessage = "다이나믹 아일랜드 시작 실패: \(error.localizedDescription)"
            isRunning = false
        }
    }

    func update(store: TodoStore = .shared) {
        let state = store.makeContentState(pulsePhase: pulsePhase)
        Task {
            for activity in Activity<TodoActivityAttributes>.activities {
                await activity.update(ActivityContent(state: state, staleDate: nil))
            }
            refreshRunningState()
        }
    }

    func stopAll() {
        stopPulseTimer()
        let finalState = TodoStore.shared.makeContentState(pulsePhase: false)
        Task {
            for activity in Activity<TodoActivityAttributes>.activities {
                await activity.end(
                    ActivityContent(state: finalState, staleDate: nil),
                    dismissalPolicy: .immediate
                )
            }
            isRunning = false
        }
    }

    /// Subtle overdue blink/pulse refresh while the app is active (lightweight 2.5s cadence).
    /// iOS throttles background Live Activity updates to preserve battery, so we keep this gentle.
    func configurePulseTimer(store: TodoStore = .shared) {
        stopPulseTimer()
        guard store.settings.liveActivityEnabled,
              store.settings.subtleOverduePulse,
              store.islandStatus == .overdue,
              !Activity<TodoActivityAttributes>.activities.isEmpty else {
            return
        }

        pulseTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                guard store.islandStatus == .overdue && store.settings.subtleOverduePulse else {
                    self.stopPulseTimer()
                    return
                }
                self.pulsePhase.toggle()
                self.update(store: store)
            }
        }
    }

    func stopPulseTimer() {
        pulseTimer?.invalidate()
        pulseTimer = nil
    }
}
