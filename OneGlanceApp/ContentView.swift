import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: TodoStore
    @EnvironmentObject private var liveActivity: LiveActivityManager

    @Namespace private var cardNamespace
    @State private var showingAddSheet = false
    @State private var editingItem: TodoItem?
    @State private var showingSettings = false

    private var theme: AppTheme { store.settings.theme }
    private var fontChoice: FontChoice { store.settings.fontChoice }
    private var fontSize: FontSizeScale { store.settings.fontSize }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            theme.canvasBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topSummaryHeader
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 12)

                Rectangle()
                    .fill(theme.dividerColor)
                    .frame(height: 1)

                // Two-column split layout matching user's sketch:
                // Left: 할 일들 | Right: 한 일들
                HStack(spacing: 0) {
                    columnView(
                        title: "할 일들",
                        items: store.pendingItems,
                        isDoneColumn: false,
                        columnBackground: theme.todoColumnBackground,
                        emptyHint: "모든 할 일을\n끝냈어요!"
                    )

                    Rectangle()
                        .fill(theme.dividerColor)
                        .frame(width: 1)

                    columnView(
                        title: "한 일들",
                        items: store.doneItems,
                        isDoneColumn: true,
                        columnBackground: theme.doneColumnBackground,
                        emptyHint: "완료한 일을\n오른쪽으로 밀어보세요"
                    )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            // Corner '+' button for adding tasks via typing
            Button {
                showingAddSheet = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(theme.accentButtonForeground)
                    .frame(width: 54, height: 54)
                    .background(
                        Circle()
                            .fill(theme.accentButtonBackground)
                            .shadow(color: Color.black.opacity(theme.isDark ? 0.45 : 0.16), radius: 10, y: 4)
                    )
            }
            .accessibilityLabel("할 일 추가")
            .padding(.trailing, 20)
            .padding(.bottom, 22)
        }
        .sheet(isPresented: $showingAddSheet) {
            TaskEditorSheet(mode: .add, onSave: { title, dueDate, isPinned in
                withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                    store.addTask(title: title, dueDate: dueDate, isPinned: isPinned)
                }
                liveActivity.configurePulseTimer(store: store)
            })
            .presentationDetents([.height(315)])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $editingItem) { item in
            TaskEditorSheet(
                mode: .edit(item),
                onSave: { title, dueDate, isPinned in
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        store.updateTask(id: item.id, title: title, dueDate: dueDate, isPinned: isPinned)
                    }
                    liveActivity.configurePulseTimer(store: store)
                },
                onDelete: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        store.deleteTask(id: item.id)
                    }
                    liveActivity.configurePulseTimer(store: store)
                }
            )
            .presentationDetents([.height(360)])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
                .environmentObject(store)
                .environmentObject(liveActivity)
        }
    }

    // MARK: - Top Progress & Status Header

    private var topSummaryHeader: some View {
        VStack(spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Self.dateFormatter.string(from: Date()))
                        .font(.system(size: 12, weight: .medium, design: fontChoice.swiftUIDesign))
                        .foregroundStyle(theme.secondaryText)

                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("오늘의 진행률")
                            .font(.system(size: 18, weight: .bold, design: fontChoice.swiftUIDesign))
                            .foregroundStyle(theme.primaryText)

                        Text("\(store.completionPercent)%")
                            .font(.system(size: 20, weight: .bold, design: fontChoice.swiftUIDesign))
                            .monospacedDigit()
                            .foregroundStyle(statusAccentColor)
                            .contentTransition(.numericText())
                    }
                }

                Spacer()

                // Quick Dynamic Island indicator / toggle button
                Button {
                    if liveActivity.isRunning {
                        liveActivity.update(store: store)
                    } else {
                        store.settings.liveActivityEnabled = true
                        liveActivity.start(store: store)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(statusAccentColor)
                            .frame(width: 7, height: 7)
                        Text(islandBadgeLabel)
                            .font(.system(size: 11, weight: .semibold, design: fontChoice.swiftUIDesign))
                            .foregroundStyle(theme.primaryText)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(theme.todoCardBackground)
                            .overlay(
                                Capsule()
                                    .strokeBorder(statusAccentColor.opacity(0.65), lineWidth: 1)
                            )
                    )
                }
                .accessibilityLabel("다이나믹 아일랜드 상태")

                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(theme.primaryText)
                        .frame(width: 34, height: 34)
                        .background(
                            Circle()
                                .fill(theme.todoCardBackground)
                                .overlay(
                                    Circle().strokeBorder(theme.dividerColor, lineWidth: 0.8)
                                )
                        )
                }
                .accessibilityLabel("설정")
            }

            // Minimal progress bar
            VStack(spacing: 4) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(theme.dividerColor.opacity(0.55))
                            .frame(height: 6)

                        Capsule()
                            .fill(statusAccentColor)
                            .frame(width: max(6, geo.size.width * store.progressFraction), height: 6)
                            .animation(.spring(response: 0.38, dampingFraction: 0.85), value: store.progressFraction)
                    }
                }
                .frame(height: 6)

                HStack {
                    Text("완료 \(store.doneItems.count) / 전체 \(store.items.count)")
                        .font(.system(size: 11.5, weight: .medium, design: fontChoice.swiftUIDesign))
                        .foregroundStyle(theme.secondaryText)

                    Spacer()

                    if store.overdueCount > 0 {
                        Text("1일+ 지연 \(store.overdueCount)건")
                            .font(.system(size: 11.5, weight: .semibold, design: fontChoice.swiftUIDesign))
                            .foregroundStyle(Color.statusRed)
                    } else if store.pendingItems.isEmpty && !store.items.isEmpty {
                        Text("오늘 할 일 모두 완료")
                            .font(.system(size: 11.5, weight: .semibold, design: fontChoice.swiftUIDesign))
                            .foregroundStyle(Color.statusGreen)
                    } else {
                        Text("남은 일 \(store.pendingItems.count)건")
                            .font(.system(size: 11.5, weight: .medium, design: fontChoice.swiftUIDesign))
                            .foregroundStyle(theme.secondaryText)
                    }
                }
            }
        }
    }

    // MARK: - Split Column Builder

    private func columnView(
        title: String,
        items: [TodoItem],
        isDoneColumn: Bool,
        columnBackground: Color,
        emptyHint: String
    ) -> some View {
        VStack(spacing: 0) {
            // Boxed header inspired by user's hand-drawn sketch
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: fontSize.headerSize, weight: .bold, design: fontChoice.swiftUIDesign))
                    .foregroundStyle(isDoneColumn ? theme.secondaryText : theme.primaryText)

                Spacer()

                Text("\(items.count)")
                    .font(.system(size: 12, weight: .semibold, design: fontChoice.swiftUIDesign))
                    .monospacedDigit()
                    .foregroundStyle(isDoneColumn ? theme.secondaryText : theme.primaryText)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(isDoneColumn ? theme.doneCardBackground : theme.todoCardBackground)
                    )
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isDoneColumn ? theme.doneCardBackground.opacity(0.65) : theme.todoCardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(theme.dividerColor, lineWidth: 1)
                    )
            )
            .padding(.horizontal, 10)
            .padding(.top, 12)
            .padding(.bottom, 8)

            // Scrollable cards
            ScrollView(.vertical, showsIndicators: false) {
                if items.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: isDoneColumn ? "arrow.right.to.line" : "checkmark.seal")
                            .font(.system(size: 20, weight: .light))
                            .foregroundStyle(theme.secondaryText.opacity(0.5))
                        Text(emptyHint)
                            .font(.system(size: 12.5, weight: .regular, design: fontChoice.swiftUIDesign))
                            .foregroundStyle(theme.secondaryText.opacity(0.75))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 56)
                    .padding(.horizontal, 12)
                } else {
                    LazyVStack(spacing: 9) {
                        ForEach(items) { item in
                            TaskCardView(
                                item: item,
                                theme: theme,
                                fontChoice: fontChoice,
                                fontSize: fontSize,
                                overdueThreshold: store.settings.overdueDaysThreshold,
                                subtlePulse: store.settings.subtleOverduePulse,
                                onMoveAcross: {
                                    store.setDone(!item.isDone, for: item.id)
                                    liveActivity.configurePulseTimer(store: store)
                                },
                                onTogglePin: {
                                    withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                                        store.togglePin(id: item.id)
                                    }
                                },
                                onEdit: {
                                    editingItem = item
                                },
                                onDelete: {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                        store.deleteTask(id: item.id)
                                    }
                                    liveActivity.configurePulseTimer(store: store)
                                }
                            )
                            .matchedGeometryEffect(id: item.id, in: cardNamespace)
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .scale(scale: 0.96)),
                                removal: .opacity
                            ))
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 4)
                    .padding(.bottom, 96)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(columnBackground)
    }

    private var statusAccentColor: Color {
        switch store.islandStatus {
        case .allDone: return .statusGreen
        case .pending, .overdue: return .statusRed
        }
    }

    private var islandBadgeLabel: String {
        if !liveActivity.isRunning {
            return "상단바 켜기"
        }
        switch store.islandStatus {
        case .allDone: return "완료"
        case .pending: return "진행중"
        case .overdue: return "지연됨"
        }
    }

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "ko_KR")
        df.dateFormat = "M월 d일 EEEE"
        return df
    }()
}
