import Foundation

/// 一次已完成的专注记录
struct FocusSession: Codable, Identifiable, Hashable {
    var id = UUID()
    var startDate: Date
    var endDate: Date
    var duration: TimeInterval
    var task: String?
}
