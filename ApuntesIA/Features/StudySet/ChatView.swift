import SwiftUI

// MARK: - Modelo de mensaje

struct ChatMessage: Identifiable, Equatable {
    enum Role { case user, assistant }

    let id = UUID()
    let role: Role
    let text: String
}

// MARK: - ViewModel

@Observable
final class ChatViewModel {
    var messages: [ChatMessage] = []
    var input = ""
    private(set) var isThinking = false

    @MainActor
    func send(_ text: String? = nil, context: String) async {
        let question = (text ?? input).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isThinking else { return }

        messages.append(ChatMessage(role: .user, text: question))
        input = ""
        isThinking = true

        do {
            let service = AIServiceFactory.make()
            let answer = try await service.answer(question: question, context: context)
            messages.append(ChatMessage(role: .assistant, text: answer))
        } catch {
            messages.append(ChatMessage(role: .assistant, text: "⚠️ \(error.localizedDescription)"))
        }
        isThinking = false
    }
}

// MARK: - Vista

/// Chat con tus apuntes: preguntas concretas sobre el documento.
struct ChatView: View {
    let studySet: StudySet

    @State private var chat = ChatViewModel()
    @FocusState private var inputFocused: Bool

    private var tint: Color {
        studySet.notebook?.color.color ?? Theme.Palette.pink
    }

    private var context: String {
        if !studySet.sourceText.isEmpty { return studySet.sourceText }
        return studySet.sortedSections
            .map { "\($0.heading)\n\($0.body)\n\($0.keyPoints.joined(separator: "\n"))" }
            .joined(separator: "\n\n")
    }

    private let suggestions = [
        "Explícame lo más importante",
        "¿Qué me pueden preguntar en el examen?",
        "Resúmelo en 3 frases",
        "Explícamelo como si tuviera 12 años"
    ]

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        welcome

                        ForEach(chat.messages) { message in
                            MessageBubble(message: message, tint: tint)
                                .id(message.id)
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }

                        if chat.isThinking {
                            TypingBubble()
                                .id("typing")
                                .transition(.opacity)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .animation(.spring(response: 0.4, dampingFraction: 0.85), value: chat.messages)
                    .animation(.easeInOut(duration: 0.2), value: chat.isThinking)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: chat.messages.count) { _, _ in
                    scrollToBottom(proxy)
                }
                .onChange(of: chat.isThinking) { _, _ in
                    scrollToBottom(proxy)
                }
            }

            inputBar
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.25)) {
            if chat.isThinking {
                proxy.scrollTo("typing", anchor: .bottom)
            } else if let last = chat.messages.last {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(Theme.brandGradient, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pregunta a tus apuntes")
                        .font(Theme.Fonts.headline)
                        .foregroundStyle(Theme.Palette.textPrimary)
                    Text(AIServiceFactory.activeEngineName)
                        .font(.caption)
                        .foregroundStyle(Theme.Palette.textSecondary)
                }
            }

            if chat.messages.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(suggestions, id: \.self) { suggestion in
                        Button {
                            Haptics.selection()
                            Task { await chat.send(suggestion, context: context) }
                        } label: {
                            HStack {
                                Text(suggestion)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(Theme.Palette.textPrimary)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                                Image(systemName: "arrow.up.right")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(tint)
                            }
                            .padding(12)
                            .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous))
                        }
                        .buttonStyle(.bouncy)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .studyCard()
    }

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField("Escribe tu pregunta…", text: $chat.input, axis: .vertical)
                .lineLimit(1...4)
                .focused($inputFocused)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(Theme.Palette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(inputFocused ? tint : Theme.Palette.stroke, lineWidth: 1)
                )

            Button {
                Haptics.impact(.light)
                Task { await chat.send(context: context) }
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(tint.gradient, in: Circle())
            }
            .buttonStyle(.bouncy)
            .disabled(chat.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || chat.isThinking)
            .opacity(chat.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Burbujas

struct MessageBubble: View {
    let message: ChatMessage
    let tint: Color

    var body: some View {
        HStack {
            if message.role == .user { Spacer(minLength: 50) }

            Text(AttributedString.markdown(message.text))
                .font(.body)
                .foregroundStyle(message.role == .user ? Color.white : Theme.Palette.textPrimary)
                .textSelection(.enabled)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background {
                    if message.role == .user {
                        UnevenRoundedRectangle(
                            topLeadingRadius: 20, bottomLeadingRadius: 20,
                            bottomTrailingRadius: 6, topTrailingRadius: 20,
                            style: .continuous
                        )
                        .fill(tint.gradient)
                    } else {
                        UnevenRoundedRectangle(
                            topLeadingRadius: 20, bottomLeadingRadius: 6,
                            bottomTrailingRadius: 20, topTrailingRadius: 20,
                            style: .continuous
                        )
                        .fill(Theme.Palette.surface)
                    }
                }

            if message.role == .assistant { Spacer(minLength: 50) }
        }
    }
}

struct TypingBubble: View {
    var body: some View {
        HStack {
            Image(systemName: "ellipsis")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Theme.Palette.textSecondary)
                .symbolEffect(.variableColor.iterative, options: .repeating)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Theme.Palette.surface, in: Capsule())
            Spacer()
        }
        .accessibilityLabel("La IA está escribiendo")
    }
}
