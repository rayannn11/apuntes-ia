import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// MARK: - Troceado de texto (el modelo del iPhone tiene poco contexto)

enum TextChunker {
    static func chunks(_ text: String, maxLength: Int = 1800, maxChunks: Int = 4) -> [String] {
        let paragraphs = text
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        var result: [String] = []
        var current = ""
        for paragraph in paragraphs {
            if current.count + paragraph.count + 1 > maxLength && !current.isEmpty {
                result.append(current)
                current = ""
            }
            if paragraph.count > maxLength {
                var start = paragraph.startIndex
                while start < paragraph.endIndex {
                    let end = paragraph.index(start, offsetBy: maxLength, limitedBy: paragraph.endIndex) ?? paragraph.endIndex
                    result.append(String(paragraph[start..<end]))
                    start = end
                }
            } else {
                current += (current.isEmpty ? "" : "\n") + paragraph
            }
        }
        if !current.isEmpty { result.append(current) }
        return Array(result.prefix(maxChunks))
    }
}

// MARK: - Apple Intelligence (iOS 26+, gratis y sin conexión)

#if canImport(FoundationModels)

@available(iOS 26.0, *)
@Generable
struct GenSection {
    @Guide(description: "Título corto de la sección")
    var heading: String
    @Guide(description: "Párrafo claro que explica la idea, con los conceptos clave entre ** para negrita")
    var body: String
    @Guide(description: "De 2 a 3 puntos clave muy breves")
    var keyPoints: [String]
}

@available(iOS 26.0, *)
@Generable
struct GenCard {
    @Guide(description: "Pregunta concreta sobre un concepto de los apuntes")
    var front: String
    @Guide(description: "Respuesta breve y correcta")
    var back: String
}

@available(iOS 26.0, *)
@Generable
struct GenQuestion {
    @Guide(description: "Pregunta tipo examen")
    var prompt: String
    @Guide(description: "Exactamente cuatro opciones, solo una correcta")
    var options: [String]
    @Guide(description: "Posición de la opción correcta, de 0 a 3")
    var correctIndex: Int
    @Guide(description: "Una frase que explica por qué es la correcta")
    var explanation: String
}

@available(iOS 26.0, *)
@Generable
struct GenStudyChunk {
    @Guide(description: "Título corto del tema, máximo 6 palabras")
    var title: String
    @Guide(description: "Una o dos secciones de resumen")
    var sections: [GenSection]
    @Guide(description: "Cuatro flashcards")
    var cards: [GenCard]
    @Guide(description: "Tres preguntas de test")
    var questions: [GenQuestion]
}

@available(iOS 26.0, *)
struct AppleIntelligenceService: AIServiceProtocol {

    static var isAvailable: Bool {
        if case .available = SystemLanguageModel.default.availability {
            return true
        }
        return false
    }

    private let instructions = """
    Eres un tutor que crea material de estudio. Usa solo la información de los apuntes. \
    Escribe en el mismo idioma que los apuntes. Sé preciso y no inventes datos.
    """

    func generateStudyMaterial(from text: String) async throws -> GeneratedStudyMaterial {
        let chunks = TextChunker.chunks(text, maxLength: 1600, maxChunks: 4)
        guard !chunks.isEmpty else { throw AIServiceError.emptyResult }

        var title = ""
        var sections: [GeneratedStudyMaterial.Section] = []
        var cards: [GeneratedStudyMaterial.Card] = []
        var questions: [GeneratedStudyMaterial.Question] = []

        for chunk in chunks {
            let session = LanguageModelSession(instructions: instructions)
            let response = try await session.respond(
                to: "Crea material de estudio a partir de estos apuntes:\n\n\(chunk)",
                generating: GenStudyChunk.self
            )
            let content = response.content
            if title.isEmpty { title = content.title }
            sections += content.sections.map {
                GeneratedStudyMaterial.Section(heading: $0.heading, body: $0.body, keyPoints: $0.keyPoints)
            }
            cards += content.cards.map { GeneratedStudyMaterial.Card(front: $0.front, back: $0.back) }
            questions += content.questions.map {
                GeneratedStudyMaterial.Question(
                    prompt: $0.prompt,
                    options: $0.options,
                    correctIndex: $0.correctIndex,
                    explanation: $0.explanation
                )
            }
        }

        guard !cards.isEmpty || !sections.isEmpty else { throw AIServiceError.emptyResult }
        return GeneratedStudyMaterial(title: title, summary: sections, flashcards: cards, quiz: questions)
    }

    func answer(question: String, context: String) async throws -> String {
        let session = LanguageModelSession(instructions: StudyPrompt.chatSystem)
        let response = try await session.respond(
            to: "Apuntes:\n\(String(context.prefix(3000)))\n\nPregunta: \(question)"
        )
        return response.content
    }
}

#endif

// MARK: - Modo básico sin IA (funciona en cualquier iPhone, sin conexión)

struct LocalAIService: AIServiceProtocol {

    func generateStudyMaterial(from text: String) async throws -> GeneratedStudyMaterial {
        let list = sentences(text)
        guard !list.isEmpty else { throw AIServiceError.emptyResult }

        // Título: primera línea corta del texto
        let firstLine = text
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? "Nuevo tema"
        let title = String(firstLine.prefix(50))

        // Resumen: las frases más representativas, agrupadas
        let top = topSentences(list, in: text, count: min(9, max(3, list.count / 3)))
        var sections: [GeneratedStudyMaterial.Section] = []
        for (index, group) in stride(from: 0, to: top.count, by: 3).enumerated() {
            let slice = Array(top[group..<min(group + 3, top.count)])
            let keyPoints = slice.compactMap { keyword(in: $0) }.map { "**\($0.capitalized)**" }
            sections.append(.init(
                heading: index == 0 ? "Ideas principales" : "Más ideas clave (\(index + 1))",
                body: slice.map { highlight($0) }.joined(separator: " "),
                keyPoints: keyPoints
            ))
        }

        // Flashcards tipo "completa el hueco"
        var cards: [GeneratedStudyMaterial.Card] = []
        for sentence in list.prefix(15) {
            guard let word = keyword(in: sentence),
                  let range = sentence.range(of: word, options: .caseInsensitive) else { continue }
            var hidden = sentence
            hidden.replaceSubrange(range, with: "_____")
            cards.append(.init(front: "Completa: \(hidden)", back: "**\(word)**\n\n\(sentence)"))
        }

        // Test con distractores sacados del propio texto
        var pool: [String] = []
        for sentence in list {
            if let word = keyword(in: sentence), !pool.contains(where: { $0.lowercased() == word.lowercased() }) {
                pool.append(word)
            }
        }
        var questions: [GeneratedStudyMaterial.Question] = []
        for sentence in list.prefix(10) {
            guard let word = keyword(in: sentence),
                  let range = sentence.range(of: word, options: .caseInsensitive) else { continue }
            let distractors = pool.filter { $0.lowercased() != word.lowercased() }.shuffled().prefix(3)
            guard distractors.count == 3 else { continue }
            var hidden = sentence
            hidden.replaceSubrange(range, with: "_____")
            let options = (Array(distractors) + [word]).shuffled()
            questions.append(.init(
                prompt: hidden,
                options: options,
                correctIndex: options.firstIndex(of: word) ?? 0,
                explanation: "Frase original: \(sentence)"
            ))
        }

        guard !cards.isEmpty || !sections.isEmpty else { throw AIServiceError.emptyResult }
        return GeneratedStudyMaterial(title: title, summary: sections, flashcards: cards, quiz: questions)
    }

    func answer(question: String, context: String) async throws -> String {
        let questionWords = Set(words(question).map { $0.lowercased() }.filter { $0.count >= 4 })
        let scored = sentences(context)
            .map { sentence -> (String, Int) in
                let overlap = Set(words(sentence).map { $0.lowercased() }).intersection(questionWords).count
                return (sentence, overlap)
            }
            .filter { $0.1 > 0 }
            .sorted { $0.1 > $1.1 }
            .prefix(3)

        guard !scored.isEmpty else {
            return "No encuentro eso en tus apuntes. Prueba con otras palabras, o activa una IA en **Ajustes** para respuestas más completas."
        }
        let lines = scored.map { "• \($0.0)" }.joined(separator: "\n\n")
        return "Esto es lo que dicen tus apuntes:\n\n\(lines)"
    }

    // MARK: Ayudantes

    private func sentences(_ text: String) -> [String] {
        var out: [String] = []
        text.enumerateSubstrings(in: text.startIndex..<text.endIndex, options: .bySentences) { substring, _, _, _ in
            if let sentence = substring?.trimmingCharacters(in: .whitespacesAndNewlines), sentence.count > 25 {
                out.append(sentence)
            }
        }
        return out
    }

    private func words(_ text: String) -> [String] {
        text.components(separatedBy: CharacterSet.letters.inverted).filter { !$0.isEmpty }
    }

    private func keyword(in sentence: String) -> String? {
        words(sentence).filter { $0.count >= 6 }.max { $0.count < $1.count }
    }

    private func highlight(_ sentence: String) -> String {
        guard let word = keyword(in: sentence),
              let range = sentence.range(of: word) else { return sentence }
        var result = sentence
        result.replaceSubrange(range, with: "**\(word)**")
        return result
    }

    private func topSentences(_ list: [String], in text: String, count: Int) -> [String] {
        var frequency: [String: Int] = [:]
        for word in words(text).map({ $0.lowercased() }) where word.count >= 5 {
            frequency[word, default: 0] += 1
        }
        let scored = list.enumerated().map { index, sentence -> (Int, Double) in
            let score = words(sentence).map { Double(frequency[$0.lowercased()] ?? 0) }.reduce(0, +)
            return (index, score / Double(max(words(sentence).count, 1)).squareRoot())
        }
        return scored
            .sorted { $0.1 > $1.1 }
            .prefix(count)
            .map(\.0)
            .sorted()
            .map { list[$0] }
    }
}
