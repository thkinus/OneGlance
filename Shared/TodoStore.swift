import Foundation
import Combine
import ActivityKit

/// Shared App Group identifier used by both the main app and the Dynamic Island Widget Extension.
/// When signing with a personal Apple ID in Xcode, update this identifier to match your team's App Group
/// (e.g. `group.<your-bundle-prefix>.oneglance`).
enum AppGroupConfig {
    static let suiteName = "group.com.oneglance.todo"
    static let itemsFileName = "tasks.json"
    static let settingsKey = "oneglance_settings_v1"
}

/// Ultra-lightweight persistence layer (~1-5 KB on disk) with zero external dependencies.
/// Uses a single compact JSON file inside the App Group container (falling back to Documents if
/// App Group is not yet provisioned during local simulator runs).
final class TodoStore: ObservableObject {
    static let shared = TodoStore()

    @Published private(set) var items: [TodoItem] = []
    @Published var settings: AppSettings = AppSettings() {
        didSet {
            saveSettings()
            syncLiveActivity()
        }
    }

    private let fileManager = FileManager.default
    private let encoder: JSONEncoder = {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .secondsSince1970
        return enc
    }()
    private let decoder: JSONDecoder = {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .secondsSince1970
        return dec
    }()

    private var defaults: UserDefaults {
        UserDefaults(suiteName: AppGroupConfig.suiteName) ?? .standard
    }

    private var storageURL: URL {
        if let groupURL = fileManager.containerURL(forSecurityApplicationGroupIdentifier: AppGroupConfig.suiteName) {
            return groupURL.appendingPathComponent(AppGroupConfig.itemsFileName)
        }
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent(AppGroupConfig.itemsFileName)
    }

    private init() {
        loadSettings()
        loadItems()
        pruneExpiredCompletedTasks(sync: false)
        if items.isEmpty && !defaults.bool(forKey: "oneglance_seeded_v1") {
            seedStarterTasks()
            defaults.set(true, forKey: "oneglance_seeded_v1")
        }
    }

    // MARK: - Computed Summaries

    var pendingItems: [TodoItem] {
        items
            .filter { !$0.isDone }
            .sorted { lhs, rhs in
                if lhs.isPinned != rhs.isPinned { return lhs.isPinned && !rhs.isPinned }
                let lhsOverdue = lhs.overdueDays()
                let rhsOverdue = rhs.overdueDays()
                if lhsOverdue != rhsOverdue { return lhsOverdue > rhsOverdue }
                return lhs.createdAt > rhs.createdAt
            }
    }

    var doneItems: [TodoItem] {
        items
            .filter { $0.isDone }
            .sorted { ($0.completedAt ?? $0.createdAt) > ($1.completedAt ?? $1.createdAt) }
    }

    var completionPercent: Int {
        guard !items.isEmpty else { return 100 }
        return Int((Double(doneItems.count) / Double(items.count) * 100.0).rounded())
    }

    var progressFraction: Double {
        guard !items.isEmpty else { return 1.0 }
        return Double(doneItems.count) / Double(items.count)
    }

    var overdueCount: Int {
        pendingItems.filter { $0.isOverdue(thresholdDays: settings.overdueDaysThreshold) }.count
    }

    var islandStatus: IslandStatus {
        if pendingItems.isEmpty {
            return .allDone
        }
        if overdueCount > 0 {
            return .overdue
        }
        return .pending
    }

    /// Exact storage footprint in bytes so the user can verify ultra-low space usage.
    var storageBytes: Int {
        (try? fileManager.attributesOfItem(atPath: storageURL.path)[.size] as? Int) ?? 0
    }

    // MARK: - Mutations

    func reloadFromDisk() {
        loadSettings()
        loadItems()
        pruneExpiredCompletedTasks(sync: false)
    }

    /// Automatically removes completed tasks once 24 hours have passed since completion.
    @discardableResult
    func pruneExpiredCompletedTasks(olderThanHours: Double = 24, sync: Bool = true) -> Int {
        let cutoff = Date().addingTimeInterval(-olderThanHours * 3600)
        let beforeCount = items.count
        items.removeAll { item in
            guard item.isDone else { return false }
            let doneTime = item.completedAt ?? item.createdAt
            return doneTime <= cutoff
        }
        let removed = beforeCount - items.count
        if removed > 0 {
            if sync {
                persistAndSync()
            } else {
                saveItems()
            }
        }
        return removed
    }

    func addTask(title: String, dueDate: Date = Date(), isPinned: Bool = false) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let newItem = TodoItem(
            title: trimmed,
            isDone: false,
            isPinned: isPinned,
            createdAt: Date(),
            completedAt: nil,
            dueDate: dueDate
        )
        items.insert(newItem, at: 0)
        persistAndSync()
    }

    func setDone(_ isDone: Bool, for id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        guard items[idx].isDone != isDone else { return }
        items[idx].isDone = isDone
        items[idx].completedAt = isDone ? Date() : nil
        persistAndSync()
    }

    func toggleTask(id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].isDone.toggle()
        items[idx].completedAt = items[idx].isDone ? Date() : nil
        persistAndSync()
    }

    func togglePin(id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].isPinned.toggle()
        persistAndSync()
    }

    func updateTask(id: UUID, title: String, dueDate: Date, isPinned: Bool) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].title = trimmed
        items[idx].dueDate = dueDate
        items[idx].isPinned = isPinned
        persistAndSync()
    }

    func deleteTask(id: UUID) {
        items.removeAll { $0.id == id }
        persistAndSync()
    }

    /// Removes completed tasks older than today to keep disk usage near zero.
    func clearOldCompletedTasks() {
        let todayStart = Calendar.current.startOfDay(for: Date())
        items.removeAll { item in
            guard item.isDone, let doneAt = item.completedAt else { return false }
            return doneAt < todayStart
        }
        persistAndSync()
    }

    /// Removes all completed tasks currently in the right column.
    func clearAllCompletedTasks() {
        items.removeAll { $0.isDone }
        persistAndSync()
    }

    // MARK: - Live Activity Content State

    func makeContentState(pulsePhase: Bool = false) -> TodoActivityAttributes.ContentState {
        let pending = pendingItems
        let previews = pending.prefix(4).map { item in
            let days = item.overdueDays()
            return TodoActivityAttributes.TaskPreview(
                id: item.id.uuidString,
                title: item.title,
                isPinned: item.isPinned,
                isOverdue: days >= settings.overdueDaysThreshold,
                overdueDays: days
            )
        }
        return TodoActivityAttributes.ContentState(
            totalCount: items.count,
            doneCount: doneItems.count,
            pendingCount: pending.count,
            overdueCount: overdueCount,
            status: islandStatus,
            pulseEnabled: settings.subtleOverduePulse,
            pulsePhase: pulsePhase,
            previewTasks: previews,
            updatedAt: Date()
        )
    }

    // MARK: - Persistence Helpers

    private func persistAndSync() {
        saveItems()
        syncLiveActivity()
    }

    private func loadItems() {
        guard let data = try? Data(contentsOf: storageURL),
              let decoded = try? decoder.decode([TodoItem].self, from: data) else {
            return
        }
        items = decoded
    }

    private func saveItems() {
        guard let data = try? encoder.encode(items) else { return }
        try? data.write(to: storageURL, options: [.atomic])
    }

    private func loadSettings() {
        guard let data = defaults.data(forKey: AppGroupConfig.settingsKey),
              let decoded = try? decoder.decode(AppSettings.self, from: data) else {
            return
        }
        settings = decoded
    }

    private func saveSettings() {
        guard let data = try? encoder.encode(settings) else { return }
        defaults.set(data, forKey: AppGroupConfig.settingsKey)
    }

    private func syncLiveActivity() {
        let state = makeContentState()
        Task {
            for activity in Activity<TodoActivityAttributes>.activities {
                await activity.update(ActivityContent(state: state, staleDate: nil))
            }
        }
    }

    private func seedStarterTasks() {
        let now = Date()
        items = [
            TodoItem(title: "오른쪽으로 밀어서 완료해보기", isDone: false, createdAt: now, dueDate: now),
            TodoItem(title: "꾹 눌러서 수정·삭제해보기", isDone: false, createdAt: now, dueDate: now),
            TodoItem(title: "완료된 일은 왼쪽으로 밀어 되돌리기", isDone: true, createdAt: now, completedAt: now, dueDate: now)
        ]
        saveItems()
    }
}
