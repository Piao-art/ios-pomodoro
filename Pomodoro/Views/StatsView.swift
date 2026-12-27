import SwiftUI
import Charts

struct StatsView: View {
    @Environment(SessionStore.self) private var store
    @Environment(PomodoroTimer.self) private var timer

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        StatCard(title: "今日番茄", value: "\(store.todaySessions.count)", unit: "个",
                                 icon: "flame.fill", color: TimerMode.focus.color)
                        StatCard(title: "今日专注", value: "\(store.todayFocusMinutes)", unit: "分钟",
                                 icon: "clock.fill", color: .orange)
                        StatCard(title: "连续天数", value: "\(store.streak)", unit: "天",
                                 icon: "calendar", color: TimerMode.shortBreak.color)
                        StatCard(title: "累计专注", value: String(format: "%.1f", Double(store.totalFocusMinutes) / 60), unit: "小时",
                                 icon: "hourglass", color: TimerMode.longBreak.color)
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                Section("今日目标") {
                    let done = store.todaySessions.count
                    let goal = max(timer.settings.dailyGoal, 1)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(done >= goal ? "目标达成 🎉" : "还差 \(goal - done) 个番茄")
                            Spacer()
                            Text("\(done) / \(goal)")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        ProgressView(value: min(Double(done) / Double(goal), 1))
                            .tint(TimerMode.focus.color)
                    }
                    .padding(.vertical, 4)
                }

                Section("最近 7 天") {
                    Chart {
                        ForEach(store.lastDays(7)) { stat in
                            BarMark(
                                x: .value("日期", stat.date, unit: .day),
                                y: .value("番茄", stat.count)
                            )
                            .foregroundStyle(TimerMode.focus.color.gradient)
                            .cornerRadius(6)
                        }
                        RuleMark(y: .value("目标", timer.settings.dailyGoal))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            .foregroundStyle(Color.secondary)
                    }
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .day)) { _ in
                            AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                        }
                    }
                    .frame(height: 200)
                    .padding(.vertical, 8)
                }

                Section("专注记录") {
                    if store.sessions.isEmpty {
                        ContentUnavailableView(
                            "还没有记录",
                            systemImage: "tray",
                            description: Text("完成一个番茄后会显示在这里")
                        )
                    } else {
                        let recent = store.recentSessions
                        ForEach(recent) { session in
                            SessionRow(session: session)
                        }
                        .onDelete { offsets in
                            store.delete(ids: Set(offsets.map { recent[$0].id }))
                        }
                    }
                }
            }
            .navigationTitle("统计")
        }
    }
}

private struct StatCard: View {
    let title: String
    let value: String
    let unit: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon)
                .font(.subheadline)
                .foregroundStyle(color)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .monospacedDigit()
                Text(unit)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct SessionRow: View {
    let session: FocusSession

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(TimerMode.focus.color)
            VStack(alignment: .leading, spacing: 2) {
                Text(session.task ?? "专注")
                    .lineLimit(1)
                Text(session.endDate, format: .dateTime.month().day().hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(Int(session.duration / 60)) 分钟")
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    let store = SessionStore()
    return StatsView()
        .environment(store)
        .environment(PomodoroTimer(store: store))
}
