import SwiftUI
import SwiftData

/// Los 4 modos del workspace de estudio.
enum StudyMode: String, CaseIterable, Identifiable {
    case summary, flashcards, quiz, chat

    var id: String { rawValue }

    var title: String {
        switch self {
        case .summary: return "Resumen"
        case .flashcards: return "Tarjetas"
        case .quiz: return "Test"
        case .chat: return "Chat"
        }
    }

    var icon: String {
        switch self {
        case .summary: return "doc.text.fill"
        case .flashcards: return "rectangle.on.rectangle.angled.fill"
        case .quiz: return "checklist"
        case .chat: return "bubble.left.and.text.bubble.right.fill"
        }
    }

    var tint: Color {
        switch self {
        case .summary: return Theme.Palette.violet
        case .flashcards: return Theme.Palette.sky
        case .quiz: return Theme.Palette.mint
        case .chat: return Theme.Palette.pink
        }
    }
}

/// Workspace de un tema: selector segmentado con Resumen, Tarjetas, Test y Chat.
struct StudySetView: View {
    let studySet: StudySet

    @State private var mode: StudyMode = .summary
    @Namespace private var pickerNamespace

    var body: some View {
        VStack(spacing: 0) {
            StudyModePicker(selection: $mode, namespace: pickerNamespace)
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 10)

            ZStack {
                switch mode {
                case .summary:
                    SummaryView(studySet: studySet)
                        .transition(.opacity)
                case .flashcards:
                    FlashcardsView(studySet: studySet)
                        .transition(.opacity)
                case .quiz:
                    QuizView(studySet: studySet)
                        .transition(.opacity)
                case .chat:
                    ChatView(studySet: studySet)
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeInOut(duration: 0.22), value: mode)
        }
        .background(Theme.Palette.background.ignoresSafeArea())
        .navigationTitle(studySet.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        .onAppear {
            studySet.lastStudiedAt = Date()
        }
    }
}

/// Control segmentado con la "píldora" que se desliza (matchedGeometryEffect).
struct StudyModePicker: View {
    @Binding var selection: StudyMode
    let namespace: Namespace.ID

    var body: some View {
        HStack(spacing: 4) {
            ForEach(StudyMode.allCases) { mode in
                let isSelected = mode == selection

                Button {
                    guard mode != selection else { return }
                    Haptics.selection()
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                        selection = mode
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: mode.icon)
                            .font(.system(size: 15, weight: .semibold))
                        Text(mode.title)
                            .font(.system(.caption, design: .rounded, weight: .bold))
                    }
                    .foregroundStyle(isSelected ? Color.white : Theme.Palette.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background {
                        if isSelected {
                            RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                                .fill(mode.tint.gradient)
                                .shadow(color: mode.tint.opacity(0.35), radius: 8, x: 0, y: 4)
                                .matchedGeometryEffect(id: "modePill", in: namespace)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(5)
        .background(
            Theme.Palette.surface,
            in: RoundedRectangle(cornerRadius: Theme.Radius.medium + 2, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.medium + 2, style: .continuous)
                .strokeBorder(Theme.Palette.stroke, lineWidth: 1)
        )
    }
}
