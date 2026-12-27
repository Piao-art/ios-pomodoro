import Foundation
import UserNotifications

/// 本地通知：App 在后台或锁屏时，计时结束也能收到提醒
final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()

    private let center = UNUserNotificationCenter.current()
    private let identifier = "pomodoro.timer.end"

    func configure() {
        center.delegate = self
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    /// 在 `interval` 秒后提醒当前模式结束
    func scheduleEnd(for mode: TimerMode, after interval: TimeInterval) {
        cancel()
        guard interval >= 1 else { return }

        let content = UNMutableNotificationContent()
        switch mode {
        case .focus:
            content.title = "专注完成 🍅"
            content.body = "干得漂亮！起来活动一下，休息片刻吧。"
        case .shortBreak:
            content.title = "休息结束"
            content.body = "精力恢复了吗？开始下一个番茄吧。"
        case .longBreak:
            content.title = "长休息结束"
            content.body = "新一轮专注即将开始，加油！"
        }
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        center.add(request)
    }

    func cancel() {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
    }

    // 前台时也展示横幅并播放声音
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .list])
    }
}
