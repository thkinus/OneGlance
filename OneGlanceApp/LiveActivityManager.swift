import Foundation
import ActivityKit
import Combine

/// Coordinates starting, updating, auto-reviving, and ending the Dynamic Island Live Activity.
/// Note: iOS ActivityKit enforces an 8-hour maximum lifetime per Live Activity session.
/// This manager checks `.activityState == .active` and automatically starts a fresh session
/// whenever the previous one has expired/ended or has been running for over 3 hours.
@MainActor
final class LiveActivityManager: ObservableObject {
    static let shared = LiveActivityManager()

    @Published private(set) var isRunning: Bool = false
    @Published private(set) var lastErrorMessage: String?

    private var pulseTimer: Timer?
    private var pulsePhase: Bool = false

    private let lastStartKey = "oneglance_la_started_at_v1"
    /// Restarting an active session after 3 hours while the app is open resets Apple's 8-hour clock.
    private let refreshSessionInterval: TimeInterval = 3 * 3600

    private var activeActivities: [Activity<TodoActivityAttributes>] {
        Activity<TodoActivityAttributes>.activities.filter { $0.activityState == .active }
    }

    private init() {
        refreshRunningState()
    }

    func refreshRunningState() {
        isRunning = !activeActivities.isEmpty
    }

    func syncIfNeeded(store: TodoStore = .shared) {
        guard store.settings.liveActivityEnabled else {
            stopAll()
            return
        }

        let active = activeActivities
        let lastStarted = UserDefaults.standard.double(forKey: lastStartKey)
        let age = lastStarted > 0 ? Date().timeIntervalSince1970 - lastStarted : .infinity

        if active.isEmpty || age >= refreshSessionInterval {
            restartFresh(store: store)
        } else {
            update(store: store)
            configurePulseTimer(store: store)
        }
    }

    func start(store: TodoStore = .shared) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            lastErrorMessage = "iPhone 설정 > 한눈에 > 실시간 현황을 켜주세요."
            isRunning = false
            return
        }

        if !activeActivities.isEmpty {
            update(store: store)
            configurePulseTimer(store: store)
            return
        }

        requestNewActivity(store: store)
    }

    /// Cleanly ends any stale/ended/older activities and launches a fresh 8-hour Live Activity session.
    func restartFresh(store: TodoStore = .shared) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            lastErrorMessage = "iPhone 설정 > 한눈에 > 실시간 현황을 켜주세요."
            isRunning = false
            return
        }

        let existing = Activity<TodoActivityAttributes>.activities
        let finalState = store.makeContentState(pulsePhase: false)

        Task {
            for activity in existing {
                await activity.end(
                    ActivityContent(state: finalState, staleDate: nil),
                    dismissalPolicy: .immediate
                )
            }
            requestNewActivity(store: store)
        }
    }

    private func requestNewActivity(store: TodoStore) {
        let attributes = TodoActivityAttributes(appName: "한눈에")
        let state = store.makeContentState(pulsePhase: pulsePhase)

        do {
            _ = try Activity.request(
                attributes: attributes,
                content: ActivityContent(state: state, staleDate: nil),
                pushType: nil
            )
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: lastStartKey)
            lastErrorMessage = nil
            isRunning = true
            configurePulseTimer(store: store)
        } catch {
            lastErrorMessage = "다이나믹 아일랜드 시작 실패: \(error.localizedDescription)"
            isRunning = false
        }
    }

    func update(store: TodoStore = .shared) {
        let active = activeActivities
        guard !active.isEmpty else {
            if store.settings.liveActivityEnabled {
                requestNewActivity(store: store)
            } else {
                isRunning = false
            }
            return
        }

        let state = store.makeContentState(pulsePhase: pulsePhase)
        Task {
            for activity in active {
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
            UserDefaults.standard.removeObject(forKey: lastStartKey)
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
              !activeActivities.isEmpty else {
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
