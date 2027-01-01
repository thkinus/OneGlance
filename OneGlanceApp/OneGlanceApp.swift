import SwiftUI

@main
struct OneGlanceApp: App {
    @StateObject private var store = TodoStore.shared
    @StateObject private var liveActivity = LiveActivityManager.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(liveActivity)
                .preferredColorScheme(store.settings.theme.isDark ? .dark : .light)
                .onAppear {
                    store.reloadFromDisk()
                    liveActivity.syncIfNeeded(store: store)
                }
                .onChange(of: scenePhase) { _, newPhase in
                    switch newPhase {
                    case .active:
                        // Pick up any tasks checked off directly from the Dynamic Island.
                        store.reloadFromDisk()
                        liveActivity.syncIfNeeded(store: store)
                    case .background:
                        liveActivity.stopPulseTimer()
                        liveActivity.update(store: store)
                    default:
                        break
                    }
                }
        }
    }
}
