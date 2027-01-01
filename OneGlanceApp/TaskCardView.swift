import SwiftUI
import UIKit

/// Individual task card supporting:
/// - Swipe RIGHT (on Left column "할 일들") to complete and move to Right column
/// - Swipe LEFT (on Right column "한 일들") to undo and move back to Left column
/// - Long-press context menu to Edit or Delete
struct TaskCardView: View {
    let item: TodoItem
    let theme: AppTheme
    let fontChoice: FontChoice
    let fontSize: FontSizeScale
    let overdueThreshold: Int
    let subtlePulse: Bool
    let onMoveAcross: () -> Void
    let onTogglePin: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    @State private var dragOffset: CGFloat = 0
    @State private var isDraggingHorizontally: Bool = false
    @State private var pulseOpacity: Double = 1.0

    private let triggerThreshold: CGFloat = 52

    private var overdueDays: Int {
        item.overdueDays()
    }

    private var isOverdue: Bool {
        !item.isDone && overdueDays >= overdueThreshold
    }

    private var isHighlightedPin: Bool {
        !item.isDone && item.isPinned
    }

    var body: some View {
        ZStack {
            // Subtle directional slide cue behind the card
            swipeHintBackdrop

            // Card foreground
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top, spacing: 6) {
                    if item.isDone {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.statusGreen.opacity(0.85))
                            .frame(width: 15, height: 15)
                            .padding(.top, 2)
                    } else if isOverdue {
                        Image(systemName: "circle.inset.filled")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.statusRed)
                            .opacity(subtlePulse ? pulseOpacity : 1.0)
                            .frame(width: 15, height: 15)
                            .padding(.top, 2)
                    } else if isHighlightedPin {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 12.5))
                            .foregroundStyle(theme.primaryText)
                            .frame(width: 15, height: 15)
                            .padding(.top, 2)
                    } else {
                        Image(systemName: "circle")
                            .font(.system(size: 14))
                            .foregroundStyle(theme.dividerColor)
                            .frame(width: 15, height: 15)
                            .padding(.top, 2)
                    }

                    Text(item.title)
                        .font(.system(size: fontSize.bodySize, weight: isHighlightedPin ? .semibold : .medium, design: fontChoice.swiftUIDesign))
                        .foregroundStyle(item.isDone ? theme.secondaryText : theme.primaryText)
                        .strikethrough(item.isDone, color: theme.secondaryText.opacity(0.75))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                // Metadata strip (show only overdue badge on unfinished overdue items)
                if isOverdue {
                    Text("\(overdueDays)일 지연됨")
                        .font(.system(size: 11, weight: .semibold, design: fontChoice.swiftUIDesign))
                        .foregroundStyle(Color.statusRed.opacity(0.9))
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(item.isDone ? theme.doneCardBackground : theme.todoCardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        isOverdue
                            ? Color.statusRed.opacity(subtlePulse ? (0.28 + 0.35 * pulseOpacity) : 0.45)
                            : (isHighlightedPin ? theme.primaryText.opacity(0.55) : theme.dividerColor.opacity(item.isDone ? 0.5 : 0.8)),
                        lineWidth: (isOverdue || isHighlightedPin) ? 1.3 : 0.8
                    )
            )
            .offset(x: dragOffset)
            .scaleEffect(abs(dragOffset) > triggerThreshold ? 0.98 : 1.0)
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .gesture(swipeGesture)
            .contextMenu {
                if !item.isDone {
                    Button {
                        triggerHaptic(.light)
                        onTogglePin()
                    } label: {
                        Label(
                            item.isPinned ? "상단 고정 해제" : "맨 위에 고정 (강조)",
                            systemImage: item.isPinned ? "pin.slash" : "pin.fill"
                        )
                    }
                }

                Button {
                    onEdit()
                } label: {
                    Label("수정하기", systemImage: "pencil")
                }

                Button {
                    triggerHaptic(.light)
                    onMoveAcross()
                } label: {
                    Label(
                        item.isDone ? "할 일로 되돌리기" : "완료로 옮기기",
                        systemImage: item.isDone ? "arrow.uturn.left" : "checkmark"
                    )
                }

                Divider()

                Button(role: .destructive) {
                    triggerHaptic(.medium)
                    onDelete()
                } label: {
                    Label("삭제하기", systemImage: "trash")
                }
            }
            .onAppear {
                startPulseIfNeeded()
            }
            .onChange(of: isOverdue) { _, _ in
                startPulseIfNeeded()
            }
            .onChange(of: subtlePulse) { _, _ in
                startPulseIfNeeded()
            }
        }
    }

    @ViewBuilder
    private var swipeHintBackdrop: some View {
        let progress = min(1.0, abs(dragOffset) / triggerThreshold)
        if progress > 0.05 {
            HStack {
                if !item.isDone && dragOffset > 0 {
                    Label("완료", systemImage: "arrow.right.circle.fill")
                        .font(.system(size: 12, weight: .semibold, design: fontChoice.swiftUIDesign))
                        .foregroundStyle(Color.statusGreen)
                        .opacity(progress)
                        .padding(.leading, 8)
                    Spacer()
                } else if item.isDone && dragOffset < 0 {
                    Spacer()
                    Label("되돌리기", systemImage: "arrow.left.circle.fill")
                        .font(.system(size: 12, weight: .semibold, design: fontChoice.swiftUIDesign))
                        .foregroundStyle(theme.secondaryText)
                        .opacity(progress)
                        .padding(.trailing, 8)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        !item.isDone
                            ? Color.statusGreen.opacity(0.12 * progress)
                            : theme.dividerColor.opacity(0.28 * progress)
                    )
            )
        }
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 14, coordinateSpace: .local)
            .onChanged { value in
                let dx = value.translation.width
                let dy = value.translation.height

                // Only engage horizontal slide when user clearly drags horizontally
                // so vertical ScrollView scrolling stays unaffected.
                if !isDraggingHorizontally {
                    if abs(dx) > abs(dy) * 1.15 {
                        isDraggingHorizontally = true
                    } else {
                        return
                    }
                }

                if !item.isDone && dx > 0 {
                    // Pending -> drag right to complete
                    dragOffset = min(dx * 0.85, 92)
                } else if item.isDone && dx < 0 {
                    // Done -> drag left to undo
                    dragOffset = max(dx * 0.85, -92)
                } else {
                    // Subtle resistance in the opposite direction
                    dragOffset = dx * 0.12
                }
            }
            .onEnded { value in
                defer { isDraggingHorizontally = false }

                let shouldComplete = !item.isDone && (dragOffset >= triggerThreshold || value.predictedEndTranslation.width >= 90)
                let shouldUndo = item.isDone && (dragOffset <= -triggerThreshold || value.predictedEndTranslation.width <= -90)

                if shouldComplete || shouldUndo {
                    triggerHaptic(shouldComplete ? .medium : .light)
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                        dragOffset = 0
                        onMoveAcross()
                    }
                } else {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        dragOffset = 0
                    }
                }
            }
    }

    private func startPulseIfNeeded() {
        guard isOverdue && subtlePulse else {
            pulseOpacity = 1.0
            return
        }
        pulseOpacity = 1.0
        withAnimation(.easeInOut(duration: 1.35).repeatForever(autoreverses: true)) {
            pulseOpacity = 0.28
        }
    }

    private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
}
