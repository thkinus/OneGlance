import Foundation
import ActivityKit

/// Lightweight payload pushed to Dynamic Island & Lock Screen Live Activities.
/// Kept intentionally minimal (well under ActivityKit's 4 KB state limit).
struct TodoActivityAttributes: ActivityAttributes {
    public struct TaskPreview: Codable, Hashable, Identifiable {
        public var id: String
        public var title: String
        public var isPinned: Bool
        public var isOverdue: Bool
        public var overdueDays: Int

        public init(id: String, title: String, isPinned: Bool = false, isOverdue: Bool, overdueDays: Int) {
            self.id = id
            self.title = title
            self.isPinned = isPinned
            self.isOverdue = isOverdue
            self.overdueDays = overdueDays
        }
    }

    public struct ContentState: Codable, Hashable {
        public var totalCount: Int
        public var doneCount: Int
        public var pendingCount: Int
        public var overdueCount: Int
        public var status: IslandStatus
        public var pulseEnabled: Bool
        /// Toggled during gentle refresh ticks for subtle overdue emphasis.
        public var pulsePhase: Bool
        /// Up to 4 remaining tasks displayed when the user long-presses Dynamic Island.
        public var previewTasks: [TaskPreview]
        public var updatedAt: Date

        public var completionPercent: Int {
            guard totalCount > 0 else { return 100 }
            return Int((Double(doneCount) / Double(totalCount) * 100.0).rounded())
        }

        public var progressFraction: Double {
            guard totalCount > 0 else { return 1.0 }
            return Double(doneCount) / Double(totalCount)
        }
    }

    /// Static attribute identifying the Live Activity session.
    public var appName: String
}
