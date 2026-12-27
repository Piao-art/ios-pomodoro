import SwiftUI

/// 番茄钟的三种计时模式
enum TimerMode: String, Codable, CaseIterable, Identifiable {
    case focus
    case shortBreak
    case longBreak

    var id: String { rawValue }

    var title: String {
        switch self {
        case .focus: "专注"
        case .shortBreak: "短休息"
        case .longBreak: "长休息"
        }
    }

    var icon: String {
        switch self {
        case .focus: "brain.head.profile"
        case .shortBreak: "cup.and.saucer.fill"
        case .longBreak: "figure.walk"
        }
    }

    var color: Color {
        switch self {
        case .focus: Color(red: 0.93, green: 0.33, blue: 0.29)      // 番茄红
        case .shortBreak: Color(red: 0.20, green: 0.68, blue: 0.55) // 薄荷绿
        case .longBreak: Color(red: 0.27, green: 0.52, blue: 0.90)  // 天空蓝
        }
    }
}
