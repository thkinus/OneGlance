import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: TodoStore
    @EnvironmentObject private var liveActivity: LiveActivityManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                // MARK: - Soft Neutral Color Themes
                Section {
                    ForEach(AppTheme.allCases) { theme in
                        Button {
                            store.settings.theme = theme
                        } label: {
                            HStack(spacing: 12) {
                                // Left/Right column tone preview swatch
                                HStack(spacing: 0) {
                                    theme.todoColumnBackground
                                    theme.doneColumnBackground
                                }
                                .frame(width: 34, height: 24)
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .strokeBorder(Color.secondary.opacity(0.35), lineWidth: 0.8)
                                )

                                Text(theme.displayName)
                                    .foregroundStyle(.primary)

                                Spacer()

                                if store.settings.theme == theme {
                                    Image(systemName: "checkmark")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                }
                            }
                        }
                    }
                } header: {
                    Text("부드러운 무채색 테마")
                } footer: {
                    Text("왼쪽(할 일들)과 오른쪽(한 일들) 배경 톤을 은은하게 구분합니다.")
                }

                // MARK: - Typography (0 KB system fonts)
                Section {
                    Picker("폰트 스타일", selection: $store.settings.fontChoice) {
                        ForEach(FontChoice.allCases) { choice in
                            Text(choice.displayName)
                                .font(.system(.body, design: choice.swiftUIDesign))
                                .tag(choice)
                        }
                    }

                    Picker("글자 크기", selection: $store.settings.fontSize) {
                        ForEach(FontSizeScale.allCases) { size in
                            Text(size.displayName).tag(size)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("폰트 (iOS 기본 내장 · 용량 0 KB)")
                }

                // MARK: - Dynamic Island Controls
                Section {
                    Toggle("다이나믹 아일랜드 실시간 현황", isOn: $store.settings.liveActivityEnabled)
                        .onChange(of: store.settings.liveActivityEnabled) { _, enabled in
                            if enabled {
                                liveActivity.start(store: store)
                            } else {
                                liveActivity.stopAll()
                            }
                        }

                    Stepper(value: $store.settings.overdueDaysThreshold, in: 1...7) {
                        HStack {
                            Text("지연 경고 기준")
                            Spacer()
                            Text("\(store.settings.overdueDaysThreshold)일 이상")
                                .foregroundStyle(.secondary)
                        }
                    }

                    Toggle("지연 시 은은한 빨간 강조 효과", isOn: $store.settings.subtleOverduePulse)

                    if let errorMsg = liveActivity.lastErrorMessage {
                        Text(errorMsg)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                } header: {
                    Text("다이나믹 아일랜드")
                } footer: {
                    Text("• 모두 완료: 얇은 초록 테두리 / 미완료: 빨간 테두리 / 1일+ 지연: 빨간 강조\n• 음악 등 다른 앱 사용 시 옆에 작은 원형 점으로 표시됩니다.\n• iOS 정책상 1회 최대 8시간 유지되며, 앱을 열면 자동으로 새로 연장됩니다.")
                }

                // MARK: - Storage Optimization
                Section {
                    HStack {
                        Text("저장 데이터 크기")
                        Spacer()
                        Text(formattedBytes(store.storageBytes))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }

                    Button("어제 이전 완료 항목 정리") {
                        store.clearOldCompletedTasks()
                    }

                    Button("완료된 항목 모두 비우기", role: .destructive) {
                        store.clearAllCompletedTasks()
                    }
                    .disabled(store.doneItems.isEmpty)
                } header: {
                    Text("초경량 저장공간 최적화")
                } footer: {
                    Text("완료된 항목('한 일들')은 24시간이 지나면 자동으로 정리됩니다. 외부 라이브러리와 이미지 없이 초경량 JSON으로만 저장됩니다.")
                }
            }
            .navigationTitle("설정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func formattedBytes(_ bytes: Int) -> String {
        if bytes < 1024 {
            return "\(bytes) B"
        }
        return String(format: "%.1f KB", Double(bytes) / 1024.0)
    }
}
