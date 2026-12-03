import Foundation
import SwiftData

/// Los tres botones de repaso de una flashcard.
enum ReviewRating: String, Codable, CaseIterable {
    case again
    case hard
    case easy

    var label: String {
        switch self {
        case .again: return "No lo sabía"
        case .hard: return "Difícil"
        case .easy: return "Fácil"
        }
    }
}

/// Tarjeta de memoria con datos de repetición espaciada (SM-2 simplificado).
@Model
final class Flashcard {
    var front: String = ""
    var back: String = ""
    var order: Int = 0

    // Repetición espaciada
    var easeFactor: Double = 2.5
    var intervalDays: Int = 0
    var repetitions: Int = 0
    var dueDate: Date = Date()
    var lastReviewedAt: Date?

    var studySet: StudySet?

    init(front: String, back: String, order: Int = 0) {
        self.front = front
        self.back = back
        self.order = order
        self.dueDate = Date()
    }

    var isMastered: Bool {
        repetitions >= 3
    }

    /// Actualiza el calendario de repaso según la respuesta del usuario.
    func review(_ rating: ReviewRating, now: Date = Date()) {
        let calendar = Calendar.current

        switch rating {
        case .again:
            repetitions = 0
            intervalDays = 0
            easeFactor = max(1.3, easeFactor - 0.2)
            dueDate = now.addingTimeInterval(10 * 60) // vuelve en 10 minutos

        case .hard:
            repetitions += 1
            let base = Double(max(intervalDays, 1))
            intervalDays = max(1, Int((base * 1.2).rounded()))
            easeFactor = max(1.3, easeFactor - 0.15)
            dueDate = calendar.date(byAdding: .day, value: intervalDays, to: now) ?? now

        case .easy:
            repetitions += 1
            if repetitions == 1 {
                intervalDays = 1
            } else if repetitions == 2 {
                intervalDays = 4
            } else {
                intervalDays = max(1, Int((Double(intervalDays) * easeFactor).rounded()))
            }
            easeFactor += 0.1
            dueDate = calendar.date(byAdding: .day, value: intervalDays, to: now) ?? now
        }

        lastReviewedAt = now
    }
}
