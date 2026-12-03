import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

enum Engine {
    /// Devuelve la IA del iPhone si está disponible; si no, el modo básico.
    static func current() -> (generator: StudyGenerator, usesAI: Bool) {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability {
                return (AppleAIGenerator(), true)
            }
        }
        #endif
        return (LocalGenerator(), false)
    }
}

#if canImport(FoundationModels)

@available(iOS 26.0, *)
@Generable
struct GenFlashcard {
    @Guide(description: "Pregunta clara y concreta sobre un concepto de los apuntes")
    var question: String
    @Guide(description: "Respuesta breve y correcta a la pregunta")
    var answer: String
}

@available(iOS 26.0, *)
@Generable
struct GenFlashcards {
    @Guide(description: "Lista de flashcards de estudio")
    var cards: [GenFlashcard]
}

@available(iOS 26.0, *)
@Generable
struct GenQuestion {
    @Guide(description: "Pregunta de test sobre los apuntes")
    var question: String
    @Guide(description: "Exactamente cuatro opciones de respuesta, solo una correcta")
    var options: [String]
    @Guide(description: "Posición de la opción correcta, de 0 a 3")
    var correctIndex: Int
}

@available(iOS 26.0, *)
@Generable
struct GenQuiz {
    @Guide(description: "Lista de preguntas de test")
    var questions: [GenQuestion]
}

@available(iOS 26.0, *)
struct AppleAIGenerator: StudyGenerator {

    private let instructions = """
    Eres un tutor que ayuda a estudiar. Usa solo la información de los apuntes que te den. \
    Escribe en el mismo idioma que los apuntes. Sé preciso y no inventes datos.
    """

    func flashcards(from text: String) async throws -> [Flashcard] {
        let chunks = TextChunker.chunks(text)
        guard !chunks.isEmpty else { throw StudyError.textTooShort }
        var result: [Flashcard] = []
        for chunk in chunks {
            let session = LanguageModelSession(instructions: instructions)
            let r = try await session.respond(
                to: "Crea 5 flashcards de estudio a partir de estos apuntes:\n\n\(chunk)",
                generating: GenFlashcards.self
            )
            result += r.content.cards.map { Flashcard(question: $0.question, answer: $0.answer) }
        }
        guard !result.isEmpty else { throw StudyError.nothingGenerated }
        return result
    }

    func quiz(from text: String) async throws -> [QuizQuestion] {
        let chunks = TextChunker.chunks(text)
        guard !chunks.isEmpty else { throw StudyError.textTooShort }
        var result: [QuizQuestion] = []
        for chunk in chunks {
            let session = LanguageModelSession(instructions: instructions)
            let r = try await session.respond(
                to: "Crea 4 preguntas de test con 4 opciones cada una a partir de estos apuntes:\n\n\(chunk)",
                generating: GenQuiz.self
            )
            for q in r.content.questions where q.options.count >= 2 {
                let idx = min(max(q.correctIndex, 0), q.options.count - 1)
                result.append(QuizQuestion(question: q.question, options: q.options, correctIndex: idx))
            }
        }
        guard !result.isEmpty else { throw StudyError.nothingGenerated }
        return result
    }

    func summary(from text: String) async throws -> String {
        let chunks = TextChunker.chunks(text)
        guard !chunks.isEmpty else { throw StudyError.textTooShort }
        var parts: [String] = []
        for chunk in chunks {
            let session = LanguageModelSession(instructions: instructions)
            let r = try await session.respond(
                to: "Resume estos apuntes en 3 o 4 viñetas cortas, empezando cada una por •:\n\n\(chunk)"
            )
            parts.append(r.content)
        }
        let joined = parts.joined(separator: "\n\n")
        guard !joined.isEmpty else { throw StudyError.nothingGenerated }
        return joined
    }
}

#endif
