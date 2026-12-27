import SwiftUI

struct TimerView: View {
    @Environment(PomodoroTimer.self) private var timer
    @Environment(SessionStore.self) private var store

    @State private var pendingMode: TimerMode?
    @FocusState private var taskFieldFocused: Bool

    var body: some View {
        @Bindable var timer = timer

        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [timer.mode.color.opacity(0.28), Color(.systemBackground)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.5), value: timer.mode)

                VStack(spacing: 24) {
                    modePicker

                    ZStack {
                        ProgressRing(progress: timer.progress, color: timer.mode.color)

                        VStack(spacing: 8) {
                            Image(systemName: timer.mode.icon)
                                .font(.title2)
                                .foregroundStyle(timer.mode.color)
                            Text(timer.timeString)
                                .font(.system(size: 64, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .minimumScaleFactor(0.5)
                                .lineLimit(1)
                            Text(statusText)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(36)
                    }
                    .frame(maxWidth: 300, maxHeight: 300)
                    .aspectRatio(1, contentMode: .fit)

                    cycleIndicator

                    TextField("这一轮要专注做什么？", text: $timer.taskName)
                        .focused($taskFieldFocused)
                        .submitLabel(.done)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                        .background(.thinMaterial, in: Capsule())
                        .padding(.horizontal, 24)
                        .onChange(of: timer.taskName) { _, _ in timer.persist() }

                    controls

                    Spacer(minLength: 0)
                }
                .padding()
            }
            .navigationTitle("番茄钟")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完成") { taskFieldFocused = false }
                }
            }
            .alert("切换模式？", isPresented: pendingModeBinding) {
                Button("切换", role: .destructive) {
                    if let mode = pendingMode { timer.switchMode(mode) }
                    pendingMode = nil
                }
                Button("取消", role: .cancel) { pendingMode = nil }
            } message: {
                Text("当前计时将被重置。")
            }
        }
    }

    // MARK: - Subviews

    private var modePicker: some View {
        Picker("模式", selection: Binding(
            get: { timer.mode },
            set: { newMode in
                if timer.status == .idle {
                    timer.switchMode(newMode)
                } else if newMode != timer.mode {
                    pendingMode = newMode
                }
            }
        )) {
            ForEach(TimerMode.allCases) { mode in
                Text(mode.title).tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
    }

    private var cycleIndicator: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                ForEach(0..<timer.settings.sessionsBeforeLongBreak, id: \.self) { index in
                    Circle()
                        .fill(index < timer.filledCycleDots ? timer.mode.color : Color.secondary.opacity(0.25))
                        .frame(width: 10, height: 10)
                }
            }
            Text("今日已完成 \(store.todaySessions.count) / \(timer.settings.dailyGoal) 个番茄")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var controls: some View {
        HStack(spacing: 36) {
            SecondaryCircleButton(systemName: "arrow.counterclockwise", label: "重置") {
                timer.reset()
            }
            .disabled(timer.status == .idle)
            .opacity(timer.status == .idle ? 0.4 : 1)

            Button {
                timer.toggle()
            } label: {
                Image(systemName: timer.isRunning ? "pause.fill" : "play.fill")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 88, height: 88)
                    .background(Circle().fill(timer.mode.color))
                    .shadow(color: timer.mode.color.opacity(0.4), radius: 12, y: 6)
                    .contentTransition(.symbolEffect(.replace))
            }
            .accessibilityLabel(timer.isRunning ? "暂停" : "开始")

            SecondaryCircleButton(systemName: "forward.end.fill", label: "跳过") {
                timer.skip()
            }
        }
    }

    // MARK: - Helpers

    private var statusText: String {
        switch timer.status {
        case .idle: "准备开始"
        case .paused: "已暂停"
        case .running: timer.mode == .focus ? "保持专注" : "放松一下"
        }
    }

    private var pendingModeBinding: Binding<Bool> {
        Binding(
            get: { pendingMode != nil },
            set: { if !$0 { pendingMode = nil } }
        )
    }
}

private struct SecondaryCircleButton: View {
    let systemName: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 56, height: 56)
                .background(.thinMaterial, in: Circle())
        }
        .accessibilityLabel(label)
    }
}

#Preview {
    let store = SessionStore()
    return TimerView()
        .environment(store)
        .environment(PomodoroTimer(store: store))
}
