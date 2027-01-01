import SwiftUI
import WidgetKit
import ActivityKit
import AppIntents

struct OneGlanceLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TodoActivityAttributes.self) { context in
            // MARK: - Lock Screen & Notification Banner View
            lockScreenView(state: context.state)
                .activityBackgroundTint(Color(hex: 0x161719))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let state = context.state
            let tint = keylineColor(for: state)

            return DynamicIsland {
                // MARK: - Expanded View (Long-Press Dynamic Island)
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        statusIndicatorDot(state: state, size: 9)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("오늘의 할 일")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                            Text(expandedSubtitle(for: state))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(state.status == .overdue ? Color.statusRed : Color.white.opacity(0.65))
                        }
                    }
                    .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    HStack(spacing: 6) {
                        Text("\(state.completionPercent)%")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(state.status == .allDone ? Color.statusGreen : .white)

                        miniProgressRing(fraction: state.progressFraction, color: primaryStatusColor(for: state))
                            .frame(width: 22, height: 22)
                    }
                    .padding(.trailing, 4)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        // Subtle progress bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.white.opacity(0.15))
                                    .frame(height: 4)
                                Capsule()
                                    .fill(primaryStatusColor(for: state))
                                    .frame(width: max(4, geo.size.width * state.progressFraction), height: 4)
                            }
                        }
                        .frame(height: 4)
                        .padding(.bottom, 2)

                        if state.previewTasks.isEmpty {
                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color.statusGreen)
                                Text("오늘 할 일을 모두 끝냈어요!")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.92))
                                Spacer()
                            }
                            .padding(.vertical, 6)
                        } else {
                            ForEach(state.previewTasks.prefix(3)) { task in
                                Button(intent: ToggleTaskIntent(taskID: task.id)) {
                                    HStack(spacing: 8) {
                                        Image(systemName: task.isPinned ? "pin.fill" : "circle")
                                            .font(.system(size: task.isPinned ? 11.5 : 13, weight: .medium))
                                            .foregroundStyle(task.isOverdue ? Color.statusRed : (task.isPinned ? Color.white : Color.white.opacity(0.55)))

                                        Text(task.title)
                                            .font(.system(size: 13, weight: task.isPinned ? .bold : .medium))
                                            .foregroundStyle(.white)
                                            .lineLimit(1)

                                        Spacer(minLength: 4)

                                        if task.isOverdue {
                                            Text("+\(task.overdueDays)일")
                                                .font(.system(size: 10.5, weight: .bold))
                                                .foregroundStyle(Color.statusRed)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(
                                                    Capsule().fill(Color.statusRed.opacity(0.18))
                                                )
                                        }
                                    }
                                    .padding(.vertical, 3)
                                }
                                .buttonStyle(.plain)
                            }

                            if state.pendingCount > 3 {
                                Text("외 \(state.pendingCount - 3)개 더 남음 · 탭해서 열기")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.white.opacity(0.55))
                                    .padding(.top, 1)
                            }
                        }
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
                }
            } compactLeading: {
                // MARK: - Compact Leading (Left side of pill)
                HStack(spacing: 4) {
                    statusIndicatorDot(state: state, size: 7)
                    if state.status == .allDone {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color.statusGreen)
                    } else {
                        Text("\(state.pendingCount)")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                }
                .padding(.leading, 3)
            } compactTrailing: {
                // MARK: - Compact Trailing (Right side of pill)
                HStack(spacing: 4) {
                    Text("\(state.completionPercent)%")
                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(state.status == .allDone ? Color.statusGreen : .white.opacity(0.92))
                }
                .padding(.trailing, 3)
            } minimal: {
                // MARK: - Minimal View (Small detached dot/pill beside Music or other apps!)
                ZStack {
                    if state.status == .allDone {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color.statusGreen)
                    } else if state.status == .overdue {
                        ZStack {
                            Circle()
                                .fill(Color.statusRed.opacity(state.pulseEnabled && state.pulsePhase ? 0.35 : 0.92))
                                .frame(width: 9, height: 9)
                            Circle()
                                .strokeBorder(Color.statusRed, lineWidth: 1.2)
                                .frame(width: 15, height: 15)
                                .opacity(state.pulseEnabled && state.pulsePhase ? 0.85 : 0.35)
                        }
                    } else {
                        Text("\(state.pendingCount)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Color.statusRed)
                    }
                }
            }
            .keylineTint(tint)
        }
    }

    // MARK: - Lock Screen Card

    @ViewBuilder
    private func lockScreenView(state: TodoActivityAttributes.ContentState) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    statusIndicatorDot(state: state, size: 8)
                    Text("한눈에")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                    Text(expandedSubtitle(for: state))
                        .font(.system(size: 12))
                        .foregroundStyle(state.status == .overdue ? Color.statusRed : .white.opacity(0.68))
                }
                Spacer()
                Text("\(state.completionPercent)%")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(primaryStatusColor(for: state))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.14))
                        .frame(height: 5)
                    Capsule()
                        .fill(primaryStatusColor(for: state))
                        .frame(width: max(5, geo.size.width * state.progressFraction), height: 5)
                }
            }
            .frame(height: 5)

            if state.previewTasks.isEmpty {
                Text("오늘 해야 할 일을 모두 완료했어요")
                    .font(.system(size: 12.5))
                    .foregroundStyle(.white.opacity(0.85))
            } else {
                ForEach(state.previewTasks.prefix(2)) { task in
                    Button(intent: ToggleTaskIntent(taskID: task.id)) {
                        HStack(spacing: 6) {
                            Image(systemName: "circle")
                                .font(.system(size: 12))
                                .foregroundStyle(task.isOverdue ? Color.statusRed : .white.opacity(0.5))
                            Text(task.title)
                                .font(.system(size: 12.5))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Spacer()
                            if task.isOverdue {
                                Text("+\(task.overdueDays)일")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Color.statusRed)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(keylineColor(for: state).opacity(0.75), lineWidth: 1.2)
        )
    }

    // MARK: - Visual Helpers

    @ViewBuilder
    private func statusIndicatorDot(state: TodoActivityAttributes.ContentState, size: CGFloat) -> some View {
        let color = primaryStatusColor(for: state)
        ZStack {
            if state.status == .overdue && state.pulseEnabled {
                Circle()
                    .fill(color.opacity(state.pulsePhase ? 0.55 : 0.18))
                    .frame(width: size + 5, height: size + 5)
            }
            Circle()
                .fill(color.opacity(state.status == .overdue && state.pulseEnabled && state.pulsePhase ? 0.55 : 1.0))
                .frame(width: size, height: size)
        }
    }

    private func miniProgressRing(fraction: Double, color: Color) -> some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.18), lineWidth: 2.5)
            Circle()
                .trim(from: 0, to: max(0.03, fraction))
                .stroke(color, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }

    private func primaryStatusColor(for state: TodoActivityAttributes.ContentState) -> Color {
        switch state.status {
        case .allDone: return .statusGreen
        case .pending, .overdue: return .statusRed
        }
    }

    private func keylineColor(for state: TodoActivityAttributes.ContentState) -> Color {
        switch state.status {
        case .allDone:
            return .statusGreen
        case .pending:
            return .statusRed
        case .overdue:
            if state.pulseEnabled && state.pulsePhase {
                return Color.statusRed.opacity(0.42)
            }
            return .statusRed
        }
    }

    private func expandedSubtitle(for state: TodoActivityAttributes.ContentState) -> String {
        switch state.status {
        case .allDone:
            return "모두 완료 (\(state.doneCount)/\(state.totalCount))"
        case .pending:
            return "남은 일 \(state.pendingCount)건"
        case .overdue:
            return "1일+ 지연 \(state.overdueCount)건 · 남은 일 \(state.pendingCount)건"
        }
    }
}
