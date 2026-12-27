import SwiftUI
import UIKit
import UserNotifications

struct SettingsView: View {
    @Environment(PomodoroTimer.self) private var timer
    @Environment(SessionStore.self) private var store
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    @State private var showClearConfirm = false
    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined

    var body: some View {
        @Bindable var timer = timer

        NavigationStack {
            Form {
                Section {
                    Stepper(value: $timer.settings.focusMinutes, in: 1...90) {
                        LabeledContent("专注时长", value: "\(timer.settings.focusMinutes) 分钟")
                    }
                    Stepper(value: $timer.settings.shortBreakMinutes, in: 1...30) {
                        LabeledContent("短休息", value: "\(timer.settings.shortBreakMinutes) 分钟")
                    }
                    Stepper(value: $timer.settings.longBreakMinutes, in: 5...60, step: 5) {
                        LabeledContent("长休息", value: "\(timer.settings.longBreakMinutes) 分钟")
                    }
                    Stepper(value: $timer.settings.sessionsBeforeLongBreak, in: 2...8) {
                        LabeledContent("长休息间隔", value: "每 \(timer.settings.sessionsBeforeLongBreak) 个番茄")
                    }
                } header: {
                    Text("时长")
                } footer: {
                    Text("修改时长会在下一次计时（或重置后）生效。")
                }

                Section("每日目标") {
                    Stepper(value: $timer.settings.dailyGoal, in: 1...20) {
                        LabeledContent("目标番茄数", value: "\(timer.settings.dailyGoal) 个")
                    }
                }

                Section("自动化") {
                    Toggle("自动开始休息", isOn: $timer.settings.autoStartBreaks)
                    Toggle("自动开始下一个专注", isOn: $timer.settings.autoStartFocus)
                }

                Section("体验") {
                    Toggle("触感反馈", isOn: $timer.settings.hapticsEnabled)
                    Toggle("计时时保持屏幕常亮", isOn: $timer.settings.keepScreenOn)
                }

                Section {
                    LabeledContent("通知权限", value: notificationStatusText)
                    switch notificationStatus {
                    case .notDetermined:
                        Button("开启通知") {
                            Task {
                                await NotificationManager.shared.requestAuthorization()
                                await refreshNotificationStatus()
                            }
                        }
                    case .denied:
                        Button("前往系统设置开启") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                openURL(url)
                            }
                        }
                    default:
                        EmptyView()
                    }
                } header: {
                    Text("通知")
                } footer: {
                    Text("开启通知后，即使 App 在后台或锁屏，计时结束时也会提醒你。")
                }

                Section {
                    Button("恢复默认设置") {
                        timer.settings = TimerSettings()
                    }
                    Button("清空所有专注记录", role: .destructive) {
                        showClearConfirm = true
                    }
                }

                Section {
                    LabeledContent("版本", value: appVersion)
                }
            }
            .navigationTitle("设置")
            .confirmationDialog("确定清空所有专注记录吗？", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("清空", role: .destructive) { store.removeAll() }
            } message: {
                Text("此操作无法撤销。")
            }
            .task { await refreshNotificationStatus() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    Task { await refreshNotificationStatus() }
                }
            }
        }
    }

    private var notificationStatusText: String {
        switch notificationStatus {
        case .authorized, .provisional, .ephemeral: "已开启"
        case .denied: "已关闭"
        case .notDetermined: "未设置"
        @unknown default: "未知"
        }
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    private func refreshNotificationStatus() async {
        notificationStatus = await NotificationManager.shared.authorizationStatus()
    }
}

#Preview {
    let store = SessionStore()
    return SettingsView()
        .environment(store)
        .environment(PomodoroTimer(store: store))
}
