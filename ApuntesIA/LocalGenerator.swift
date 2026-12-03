import Foundation

/// Modo básico sin IA: usa reglas sencillas. Se usa cuando el iPhone no tiene Apple Intelligence.
struct LocalGenerator: StudyGenerator {

    private func sentences(_ text: String) -> [String] {
        var out: [String] = []
        text.enumerateSubstrings(in: text.startIndex..<text.endIndex, options: .bySentences) { s, _, _, _ in
            if let s = s?.trimmingCharacters(in: .whitespacesAndNewlines), s.count > 25 {
                out.append(s)
            }
        }
        return out
    }

    private func words(_ s: String) -> [String] {
        s.components(separatedBy: CharacterSet.letters.inverted).filter { !$0.isEmpty }
    }

    private func keyword(in sentence: String) -> String? {
        words(sentence).filter { $0.count >= 6 }.max(by: { $0.count < $1.count })
    }

    func flashcards(from text: String) async throws -> [Flashcard] {
        let list = sentences(text)
        guard !list.isEmpty else { throw StudyError.textTooShort }
        var cards: [Flashcard] = []
        for s in list.prefix(15) {
            guard let k = keyword(in: s), let r = s.range(of: k, options: .caseInsensitive) else { continue }
            var hidden = s
            hidden.replaceSubrange(r, with: "_____")
            cards.append(Flashcard(question: "Completa: " + hidden, answer: k + "\n\n" + s))
        }
        guard !cards.isEmpty else { throw StudyError.nothingGenerated }
        return cards
    }

    func quiz(from text: String) async throws -> [QuizQuestion] {
        let list = sentences(text)
        guard !list.isEmpty else { throw StudyError.textTooShort }
        var pool: [String] = []
        for s in list {
            if let k = keyword(in: s), !pool.contains(where: { $0.lowercased() == k.lowercased() }) {
                pool.append(k)
            }
        }
        var questions: [QuizQuestion] = []
        for s in list.prefix(10) {
            guard let k = keyword(in: s), let r = s.range(of: k, options: .caseInsensitive) else { continue }
            let distractors = pool.filter { $0.lowercased() != k.lowercased() }.shuffled().prefix(3)
            guard distractors.count == 3 else { continue }
            var hidden = s
            hidden.replaceSubrange(r, with: "_____")
            let options = (Array(distractors) + [k]).shuffled()
            let idx = options.firstIndex(of: k) ?? 0
            questions.append(QuizQuestion(question: hidden, options: options, correctIndex: idx))
        }
        guard !questions.isEmpty else { throw StudyError.nothingGenerated }
        return questions
    }

    func summary(from text: String) async throws -> String {
        let list = sentences(text)
        guard !list.isEmpty else { throw StudyError.textTooShort }
        var freq: [String: Int] = [:]
        for w in words(text).map({ $0.lowercased() }) where w.count >= 5 {
            freq[w, default: 0] += 1
        }
        let scored = list.enumerated().map { (i, s) -> (Int, Double) in
            let score = words(s).map { Double(freq[$0.lowercased()] ?? 0) }.reduce(0, +)
            return (i, score)
        }
        let top = scored.sorted { $0.1 > $1.1 }.prefix(min(5, max(2, list.count / 3))).map { $0.0 }.sorted()
        return top.map { "• " + list[$0] }.joined(separator: "\n\n")
    }
}
