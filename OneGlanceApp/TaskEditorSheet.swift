import SwiftUI

struct TaskEditorSheet: View {
    enum Mode {
        case add
        case edit(TodoItem)

        var titleText: String {
            switch self {
            case .add: return "할 일 추가"
            case .edit: return "할 일 수정"
            }
        }

        var confirmText: String {
            switch self {
            case .add: return "추가"
            case .edit: return "저장"
            }
        }
    }

    let mode: Mode
    let onSave: (String, Date, Bool) -> Void
    var onDelete: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var text: String
    @State private var dueDate: Date
    @State private var isPinned: Bool
    @FocusState private var isFocused: Bool

    init(
        mode: Mode,
        onSave: @escaping (String, Date, Bool) -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.mode = mode
        self.onSave = onSave
        self.onDelete = onDelete

        switch mode {
        case .add:
            _text = State(initialValue: "")
            _dueDate = State(initialValue: Date())
            _isPinned = State(initialValue: false)
        case .edit(let item):
            _text = State(initialValue: item.title)
            _dueDate = State(initialValue: item.dueDate)
            _isPinned = State(initialValue: item.isPinned)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                TextField("무엇을 해야 하나요?", text: $text, axis: .vertical)
                    .lineLimit(1...3)
                    .textFieldStyle(.plain)
                    .font(.system(size: 16, weight: .medium))
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.secondary.opacity(0.1))
                    )
                    .focused($isFocused)
                    .submitLabel(.done)
                    .onSubmit {
                        commitIfValid()
                    }

                // Quick date selector + calendar date picker
                HStack(spacing: 6) {
                    Text("목표일")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    quickDateChip(label: "어제", offsetDays: -1)
                    quickDateChip(label: "오늘", offsetDays: 0)
                    quickDateChip(label: "내일", offsetDays: 1)

                    Spacer()

                    DatePicker("", selection: $dueDate, displayedComponents: .date)
                        .labelsHidden()
                        .datePickerStyle(.compact)
                }

                // Pin-to-top emphasis toggle
                Button {
                    isPinned.toggle()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: isPinned ? "pin.fill" : "pin")
                            .font(.subheadline)
                        Text(isPinned ? "맨 위에 고정됨 (오늘 꼭 하기)" : "맨 위에 고정 (강조)")
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Image(systemName: isPinned ? "checkmark.circle.fill" : "circle")
                            .font(.subheadline)
                    }
                    .foregroundStyle(isPinned ? Color(uiColor: .systemBackground) : Color.primary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(isPinned ? Color.primary : Color.secondary.opacity(0.1))
                    )
                }
                .buttonStyle(.plain)

                if case .edit = mode, let onDelete {
                    Button(role: .destructive) {
                        onDelete()
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "trash")
                            Text("이 할 일 삭제")
                        }
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.red.opacity(0.1))
                        )
                    }
                    .padding(.top, 2)
                }

                Spacer()
            }
            .padding(20)
            .navigationTitle(mode.titleText)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(mode.confirmText) {
                        commitIfValid()
                    }
                    .fontWeight(.semibold)
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    isFocused = true
                }
            }
        }
    }

    private func quickDateChip(label: String, offsetDays: Int) -> some View {
        let target = Calendar.current.date(byAdding: .day, value: offsetDays, to: Date()) ?? Date()
        let isSelected = Calendar.current.isDate(dueDate, inSameDayAs: target)

        return Button {
            dueDate = target
        } label: {
            Text(label)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.primary : Color.secondary.opacity(0.12))
                )
                .foregroundStyle(isSelected ? Color(uiColor: .systemBackground) : Color.primary)
        }
    }

    private func commitIfValid() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        onSave(trimmed, dueDate, isPinned)
        dismiss()
    }
}
