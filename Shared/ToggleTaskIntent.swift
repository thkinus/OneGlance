import Foundation
import AppIntents
import ActivityKit

/// Allows checking off a task directly from the expanded Dynamic Island
/// without even opening the app (iOS 17+).
struct ToggleTaskIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "할 일 완료 토글"
    static var description = IntentDescription("다이나믹 아일랜드에서 할 일을 바로 완료 처리합니다.")

    @Parameter(title: "Task ID")
    var taskID: String

    init() {
        self.taskID = ""
    }

    init(taskID: String) {
        self.taskID = taskID
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        guard let uuid = UUID(uuidString: taskID) else {
            return .result()
        }
        let store = TodoStore.shared
        store.reloadFromDisk()
        store.toggleTask(id: uuid)

        let updatedState = store.makeContentState()
        for activity in Activity<TodoActivityAttributes>.activities {
            await activity.update(ActivityContent(state: updatedState, staleDate: nil))
        }
        return .result()
    }
}
