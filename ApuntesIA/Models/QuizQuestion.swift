import Foundation
import SwiftData

/// Pregunta tipo test con 4 opciones y explicación.
@Model
final class QuizQuestion {
    var prompt: String = ""
    var options: [String] = []
    var correctIndex: Int = 0
    var explanation: String = ""
    var order: Int = 0

    var studySet: StudySet?

    init(prompt: String, options: [String], correctIndex: Int, explanation: String, order: Int = 0) {
        self.prompt = prompt
        self.options = options
        self.correctIndex = correctIndex
        self.explanation = explanation
        self.order = order
    }

    var correctAnswer: String {
        options.indices.contains(correctIndex) ? options[correctIndex] : ""
    }
}

/// Resultado guardado de un test terminado (para ver el progreso offline).
@Model
final class QuizResult {
    var date: Date = Date()
    var correctCount: Int = 0
    var totalCount: Int = 0
    var failedPrompts: [String] = []

    var studySet: StudySet?

    init(correctCount: Int, totalCount: Int, failedPrompts: [String] = [], date: Date = Date()) {
        self.correctCount = correctCount
        self.totalCount = totalCount
        self.failedPrompts = failedPrompts
        self.date = date
    }

    var percentage: Double {
        guard totalCount > 0 else { return 0 }
        return Double(correctCount) / Double(totalCount)
    }
}
