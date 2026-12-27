import SwiftUI

struct ContentView: View {
    @Environment(PomodoroTimer.self) private var timer
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            TimerView()
                .tabItem { Label("计时", systemImage: "timer") }

            StatsView()
                .tabItem { Label("统计", systemImage: "chart.bar.fill") }

            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }
        }
        .tint(timer.mode.color)
        .task {
            timer.bootstrap()
            await NotificationManager.shared.requestAuthorization()
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: timer.refresh()
            case .background: timer.persist()
            default: break
            }
        }
        .onChange(of: timer.settings) { _, _ in
            timer.applySettings()
        }
    }
}

#Preview {
    let store = SessionStore()
    return ContentView()
        .environment(store)
        .environment(PomodoroTimer(store: store))
}
