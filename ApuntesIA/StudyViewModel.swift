import SwiftUI

@MainActor
final class StudyViewModel: ObservableObject {
    @Published var cards: [Flashcard] = []
    @Published var questions: [QuizQuestion] = []
    @Published var summary = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    let usesAI: Bool
    private let generator: StudyGenerator

    init() {
        let engine = Engine.current()
        generator = engine.generator
        usesAI = engine.usesAI
    }

    /// Genera el contenido. Si la IA falla, usa el modo básico.
    func generate(_ mode: StudyMode, text: String) async -> Bool {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count >= 40 else {
            errorMessage = StudyError.textTooShort.localizedDescription
            return false
        }
        isLoading = true
        defer { isLoading = false }

        do {
            try await run(mode, text: clean, with: generator)
            return true
        } catch {
            if usesAI {
                do {
                    try await run(mode, text: clean, with: LocalGenerator())
                    return true
                } catch {
                    errorMessage = error.localizedDescription
                    return false
                }
            }
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func run(_ mode: StudyMode, text: String, with g: StudyGenerator) async throws {
        switch mode {
        case .flashcards: cards = try await g.flashcards(from: text)
        case .quiz: questions = try await g.quiz(from: text)
        case .summary: summary = try await g.summary(from: text)
        }
    }
}
