import Foundation
import SwiftData

/// Un registro por día estudiado. Sirve para calcular la racha.
@Model
final class StudyActivity {
    var day: Date = Date()
    var cardsReviewed: Int = 0
    var questionsAnswered: Int = 0

    init(day: Date) {
        self.day = Calendar.current.startOfDay(for: day)
    }

    /// Suma actividad al día de hoy (lo crea si no existe).
    static func record(in context: ModelContext, cards: Int = 0, questions: Int = 0, date: Date = Date()) {
        let day = Calendar.current.startOfDay(for: date)
        let descriptor = FetchDescriptor<StudyActivity>(
            predicate: #Predicate<StudyActivity> { $0.day == day }
        )

        if let existing = try? context.fetch(descriptor).first {
            existing.cardsReviewed += cards
            existing.questionsAnswered += questions
        } else {
            let activity = StudyActivity(day: day)
            activity.cardsReviewed = cards
            activity.questionsAnswered = questions
            context.insert(activity)
        }
    }
}

/// Lista de todos los modelos para crear el contenedor de SwiftData.
enum AppSchema {
    static let models: [any PersistentModel.Type] = [
        Notebook.self,
        StudySet.self,
        Flashcard.self,
        QuizQuestion.self,
        QuizResult.self,
        SummarySection.self,
        StudyActivity.self
    ]
}
