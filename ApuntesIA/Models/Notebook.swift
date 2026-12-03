import Foundation
import SwiftData

/// Un cuaderno agrupa temas de una misma asignatura (Química, Historia…).
@Model
final class Notebook {
    var title: String = ""
    var icon: String = "book.closed.fill"
    var colorName: String = "violet"
    var createdAt: Date = Date()
    var order: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \StudySet.notebook)
    var studySets: [StudySet] = []

    init(title: String, icon: String, color: SubjectColor, order: Int = 0) {
        self.title = title
        self.icon = icon
        self.colorName = color.rawValue
        self.order = order
        self.createdAt = Date()
    }

    // MARK: - Valores calculados (no se guardan)

    var color: SubjectColor {
        SubjectColor(rawValue: colorName) ?? .violet
    }

    var sortedStudySets: [StudySet] {
        studySets.sorted { $0.lastActivityDate > $1.lastActivityDate }
    }

    var flashcardCount: Int {
        studySets.reduce(0) { $0 + $1.flashcards.count }
    }

    var masteryProgress: Double {
        let cards = studySets.flatMap(\.flashcards)
        guard !cards.isEmpty else { return 0 }
        return Double(cards.filter(\.isMastered).count) / Double(cards.count)
    }
}
