import Foundation
import Observation
import UIKit

/// 番茄钟核心逻辑。
/// 计时基于「结束时间点」而非累加秒数，因此切到后台、锁屏甚至被系统杀掉后再打开，时间依然准确。
@Observable
final class PomodoroTimer {
    enum Status: String, Codable {
        case idle, running, paused
    }

    private(set) var mode: TimerMode = .focus
    private(set) var status: Status = .idle
    private(set) var remaining: TimeInterval
    /// 本轮已完成的专注数（达到设定值后进入长休息）
    private(set) var cycleCount: Int = 0

    var taskName: String = ""
    var settings: TimerSettings

    @ObservationIgnored private var endDate: Date?
    @ObservationIgnored private var sessionStart: Date?
    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private var didBootstrap = false

    private let store: SessionStore

    init(store: SessionStore) {
        self.store = store
        let loaded = TimerSettings.load()
        self.remaining = loaded.duration(for: .focus)
        self.settings = loaded
    }

    // MARK: - Derived values

    var totalDuration: TimeInterval { settings.duration(for: mode) }

    var progress: Double {
        let total = totalDuration
        guard total > 0 else { return 0 }
        return min(max(1 - remaining / total, 0), 1)
    }

    var isRunning: Bool { status == .running }

    var timeString: String {
        let secs = max(0, Int(remaining.rounded(.up)))
        return String(format: "%02d:%02d", secs / 60, secs % 60)
    }

    var filledCycleDots: Int {
        mode == .longBreak
            ? settings.sessionsBeforeLongBreak
            : min(cycleCount, settings.sessionsBeforeLongBreak)
    }

    // MARK: - Lifecycle

    /// 在界面出现时调用一次：恢复上次的计时状态
    func bootstrap() {
        guard !didBootstrap else { return }
        didBootstrap = true
        restore()
        updateIdleTimer()
    }

    /// App 回到前台时调用，立即刷新剩余时间（可能在后台已结束）
    func refresh() {
        tick()
    }

    /// 设置项变化后调用
    func applySettings() {
        settings.save()
        if status == .idle {
            remaining = totalDuration
        }
        updateIdleTimer()
    }

    // MARK: - Controls

    func start() {
        guard status != .running else { return }
        if remaining <= 0 { remaining = totalDuration }
        if status == .idle { sessionStart = Date() }

        endDate = Date().addingTimeInterval(remaining)
        status = .running
        startTicker()
        NotificationManager.shared.scheduleEnd(for: mode, after: remaining)
        impact(.medium)
        updateIdleTimer()
        persist()
    }

    func pause() {
        guard status == .running, let endDate else { return }
        remaining = max(0, endDate.timeIntervalSinceNow)
        self.endDate = nil
        status = .paused
        stopTicker()
        NotificationManager.shared.cancel()
        impact(.light)
        updateIdleTimer()
        persist()
    }

    func toggle() {
        isRunning ? pause() : start()
    }

    func reset() {
        stopTicker()
        NotificationManager.shared.cancel()
        endDate = nil
        sessionStart = nil
        status = .idle
        remaining = totalDuration
        updateIdleTimer()
        persist()
    }

    /// 跳过当前阶段（跳过的专注不计入统计）
    func skip() {
        stopTicker()
        NotificationManager.shared.cancel()
        impact(.light)
        advance(afterCompleting: false)
    }

    func switchMode(_ newMode: TimerMode) {
        guard newMode != mode || status != .idle else { return }
        mode = newMode
        reset()
    }

    // MARK: - Ticking

    private func startTicker() {
        stopTicker()
        let timer = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    private func stopTicker() {
        ticker?.invalidate()
        ticker = nil
    }

    private func tick() {
        guard status == .running, let endDate else { return }
        let left = endDate.timeIntervalSinceNow
        if left <= 0 {
            complete(at: endDate)
        } else {
            remaining = left
        }
    }

    private func complete(at date: Date) {
        stopTicker()
        if mode == .focus {
            let duration = totalDuration
            let start = sessionStart ?? date.addingTimeInterval(-duration)
            let task = taskName.trimmingCharacters(in: .whitespacesAndNewlines)
            store.add(FocusSession(
                startDate: start,
                endDate: date,
                duration: duration,
                task: task.isEmpty ? nil : task
            ))
        }
        if settings.hapticsEnabled {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        advance(afterCompleting: true)
    }

    private func advance(afterCompleting completed: Bool) {
        let next: TimerMode
        switch mode {
        case .focus:
            if completed { cycleCount += 1 }
            next = (completed && cycleCount >= settings.sessionsBeforeLongBreak) ? .longBreak : .shortBreak
        case .shortBreak:
            next = .focus
        case .longBreak:
            cycleCount = 0
            next = .focus
        }

        mode = next
        endDate = nil
        sessionStart = nil
        status = .idle
        remaining = totalDuration

        let autoStart = next == .focus ? settings.autoStartFocus : settings.autoStartBreaks
        if completed && autoStart {
            start()
        } else {
            updateIdleTimer()
            persist()
        }
    }

    // MARK: - Helpers

    private func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard settings.hapticsEnabled else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    private func updateIdleTimer() {
        UIApplication.shared.isIdleTimerDisabled = settings.keepScreenOn && status == .running
    }

    // MARK: - State persistence

    private struct Snapshot: Codable {
        var mode: TimerMode
        var status: Status
        var remaining: TimeInterval
        var endDate: Date?
        var sessionStart: Date?
        var cycleCount: Int
        var taskName: String
    }

    private static let snapshotKey = "timerSnapshot.v1"

    func persist() {
        let snapshot = Snapshot(
            mode: mode,
            status: status,
            remaining: remaining,
            endDate: endDate,
            sessionStart: sessionStart,
            cycleCount: cycleCount,
            taskName: taskName
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            UserDefaults.standard.set(data, forKey: Self.snapshotKey)
        }
    }

    private func restore() {
        guard
            let data = UserDefaults.standard.data(forKey: Self.snapshotKey),
            let snap = try? JSONDecoder().decode(Snapshot.self, from: data)
        else { return }

        mode = snap.mode
        cycleCount = snap.cycleCount
        taskName = snap.taskName
        sessionStart = snap.sessionStart

        switch snap.status {
        case .idle:
            status = .idle
            remaining = totalDuration
        case .paused:
            status = .paused
            remaining = min(snap.remaining, totalDuration)
        case .running:
            guard let end = snap.endDate else {
                status = .idle
                remaining = totalDuration
                return
            }
            status = .running
            endDate = end
            remaining = max(0, end.timeIntervalSinceNow)
            if remaining <= 0 {
                complete(at: end)
            } else {
                startTicker()
            }
        }
    }
}
