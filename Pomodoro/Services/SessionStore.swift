import Foundation
import Observation

/// 负责专注记录的存储（Documents/sessions.json）与统计查询
@Observable
final class SessionStore {
    private(set) var sessions: [FocusSession] = []

    private let fileURL: URL

    init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = dir.appendingPathComponent("sessions.json")
        load()
    }

    // MARK: - Mutations

    func add(_ session: FocusSession) {
        sessions.append(session)
        save()
    }

    func delete(ids: Set<UUID>) {
        sessions.removeAll { ids.contains($0.id) }
        save()
    }

    func removeAll() {
        sessions.removeAll()
        save()
    }

    // MARK: - Queries

    private var calendar: Calendar { Calendar.current }

    func sessions(on day: Date) -> [FocusSession] {
        sessions.filter { calendar.isDate($0.endDate, inSameDayAs: day) }
    }

    var todaySessions: [FocusSession] { sessions(on: Date()) }

    var todayFocusMinutes: Int {
        Int(todaySessions.reduce(0) { $0 + $1.duration } / 60)
    }

    var totalFocusMinutes: Int {
        Int(sessions.reduce(0) { $0 + $1.duration } / 60)
    }

    /// 最近的记录（按时间倒序）
    var recentSessions: [FocusSession] {
        Array(sessions.sorted { $0.endDate > $1.endDate }.prefix(100))
    }

    /// 连续专注天数（今天还没完成也不会中断连续记录）
    var streak: Int {
        let days = Set(sessions.map { calendar.startOfDay(for: $0.endDate) })
        var day = calendar.startOfDay(for: Date())
        if !days.contains(day), let yesterday = calendar.date(byAdding: .day, value: -1, to: day) {
            day = yesterday
        }
        var count = 0
        while days.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    struct DailyStat: Identifiable {
        let date: Date
        let count: Int
        let minutes: Int
        var id: Date { date }
    }

    func lastDays(_ n: Int) -> [DailyStat] {
        let today = calendar.startOfDay(for: Date())
        return (0..<n).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let list = sessions(on: day)
            return DailyStat(
                date: day,
                count: list.count,
                minutes: Int(list.reduce(0) { $0 + $1.duration } / 60)
            )
        }
    }

    // MARK: - Persistence

    private func load() {
        guard
            let data = try? Data(contentsOf: fileURL),
            let decoded = try? JSONDecoder().decode([FocusSession].self, from: data)
        else { return }
        sessions = decoded
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(sessions)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("保存专注记录失败: \(error)")
        }
    }
}
