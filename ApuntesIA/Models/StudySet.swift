import Foundation
import SwiftData

/// De dónde salió el contenido original del tema.
enum SourceType: String, Codable, CaseIterable {
    case pdf
    case scan
    case text

    var label: String {
        switch self {
        case .pdf: return "PDF"
        case .scan: return "Escaneado"
        case .text: return "Texto"
        }
    }

    var icon: String {
        switch self {
        case .pdf: return "doc.richtext.fill"
        case .scan: return "camera.viewfinder"
        case .text: return "text.alignleft"
        }
    }
}

/// Un tema de estudio generado a partir de unos apuntes:
/// contiene el resumen, las flashcards, el test y los resultados.
@Model
final class StudySet {
    var title: String = ""
    var sourceText: String = ""
    var sourceTypeRaw: String = "text"
    var createdAt: Date = Date()
    var lastStudiedAt: Date?

    var notebook: Notebook?

    @Relationship(deleteRule: .cascade, inverse: \Flashcard.studySet)
    var flashcards: [Flashcard] = []

    @Relationship(deleteRule: .cascade, inverse: \QuizQuestion.studySet)
    var quizQuestions: [QuizQuestion] = []

    @Relationship(deleteRule: .cascade, inverse: \SummarySection.studySet)
    var summarySections: [SummarySection] = []

    @Relationship(deleteRule: .cascade, inverse: \QuizResult.studySet)
    var quizResults: [QuizResult] = []

    init(title: String, sourceText: String, sourceType: SourceType) {
        self.title = title
        self.sourceText = sourceText
        self.sourceTypeRaw = sourceType.rawValue
        self.createdAt = Date()
    }

    // MARK: - Valores calculados (no se guardan)

    var sourceType: SourceType {
        get { SourceType(rawValue: sourceTypeRaw) ?? .text }
        set { sourceTypeRaw = newValue.rawValue }
    }

    var lastActivityDate: Date {
        lastStudiedAt ?? createdAt
    }

    var sortedFlashcards: [Flashcard] {
        flashcards.sorted { $0.order < $1.order }
    }

    var sortedQuestions: [QuizQuestion] {
        quizQuestions.sorted { $0.order < $1.order }
    }

    var sortedSections: [SummarySection] {
        summarySections.sorted { $0.order < $1.order }
    }

    /// Tarjetas que toca repasar hoy según la repetición espaciada.
    var dueCount: Int {
        let now = Date()
        return flashcards.filter { $0.dueDate <= now }.count
    }

    var masteryProgress: Double {
        guard !flashcards.isEmpty else { return 0 }
        return Double(flashcards.filter(\.isMastered).count) / Double(flashcards.count)
    }

    var bestScore: Double? {
        quizResults.map(\.percentage).max()
    }
}
