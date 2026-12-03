import Foundation

struct Flashcard: Identifiable {
    let id = UUID()
    let question: String
    let answer: String
}

struct QuizQuestion: Identifiable {
    let id = UUID()
    let question: String
    let options: [String]
    let correctIndex: Int
}

enum StudyMode: String, Identifiable {
    case flashcards, quiz, summary
    var id: String { rawValue }
}

enum StudyError: LocalizedError {
    case textTooShort
    case nothingGenerated

    var errorDescription: String? {
        switch self {
        case .textTooShort:
            return "El texto es demasiado corto. Pega unos apuntes más largos."
        case .nothingGenerated:
            return "No se pudo generar contenido con estos apuntes. Prueba con otro texto."
        }
    }
}

protocol StudyGenerator {
    func flashcards(from text: String) async throws -> [Flashcard]
    func quiz(from text: String) async throws -> [QuizQuestion]
    func summary(from text: String) async throws -> String
}

enum TextChunker {
    /// Divide el texto en trozos pequeños (el modelo del iPhone tiene poco contexto).
    static func chunks(_ text: String, maxLength: Int = 1800, maxChunks: Int = 4) -> [String] {
        let paragraphs = text
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        var result: [String] = []
        var current = ""
        for p in paragraphs {
            if current.count + p.count + 1 > maxLength && !current.isEmpty {
                result.append(current)
                current = ""
            }
            if p.count > maxLength {
                var start = p.startIndex
                while start < p.endIndex {
                    let end = p.index(start, offsetBy: maxLength, limitedBy: p.endIndex) ?? p.endIndex
                    result.append(String(p[start..<end]))
                    start = end
                }
            } else {
                current += (current.isEmpty ? "" : "\n") + p
            }
        }
        if !current.isEmpty { result.append(current) }
        return Array(result.prefix(maxChunks))
    }
}
