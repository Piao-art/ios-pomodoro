import SwiftUI

@main
struct PomodoroApp: App {
    @State private var store: SessionStore
    @State private var timer: PomodoroTimer

    init() {
        NotificationManager.shared.configure()
        let store = SessionStore()
        _store = State(initialValue: store)
        _timer = State(initialValue: PomodoroTimer(store: store))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .environment(timer)
        }
    }
}
