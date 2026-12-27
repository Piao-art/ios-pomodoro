import Foundation

/// 用户可配置的计时参数，以 JSON 形式保存在 UserDefaults 中
struct TimerSettings: Codable, Equatable {
    var focusMinutes: Int = 25
    var shortBreakMinutes: Int = 5
    var longBreakMinutes: Int = 15
    var sessionsBeforeLongBreak: Int = 4
    var autoStartBreaks: Bool = false
    var autoStartFocus: Bool = false
    var hapticsEnabled: Bool = true
    var keepScreenOn: Bool = false
    var dailyGoal: Int = 8

    func minutes(for mode: TimerMode) -> Int {
        switch mode {
        case .focus: focusMinutes
        case .shortBreak: shortBreakMinutes
        case .longBreak: longBreakMinutes
        }
    }

    func duration(for mode: TimerMode) -> TimeInterval {
        TimeInterval(minutes(for: mode) * 60)
    }

    // MARK: - Persistence

    private static let storageKey = "timerSettings.v1"

    static func load() -> TimerSettings {
        guard
            let data = UserDefaults.standard.data(forKey: storageKey),
            let settings = try? JSONDecoder().decode(TimerSettings.self, from: data)
        else { return TimerSettings() }
        return settings
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }
}
