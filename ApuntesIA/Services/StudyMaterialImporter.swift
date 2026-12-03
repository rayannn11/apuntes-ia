import Foundation
import SwiftData

/// Convierte la respuesta de la IA en objetos de SwiftData y los guarda.
enum StudyMaterialImporter {

    @discardableResult
    static func save(
        _ material: GeneratedStudyMaterial,
        sourceText: String,
        source: SourceType,
        in notebook: Notebook,
        context: ModelContext
    ) -> StudySet {
        let cleanTitle = material.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let studySet = StudySet(
            title: cleanTitle.isEmpty ? "Nuevo tema" : String(cleanTitle.prefix(80)),
            sourceText: sourceText,
            sourceType: source
        )
        studySet.lastStudiedAt = Date()
        context.insert(studySet)
        notebook.studySets.append(studySet)

        for (index, item) in material.summary.enumerated() {
            let heading = item.heading.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !heading.isEmpty || !item.body.isEmpty else { continue }
            let section = SummarySection(
                heading: heading.isEmpty ? "Sección \(index + 1)" : heading,
                body: item.body,
                keyPoints: item.keyPoints.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty },
                order: index
            )
            context.insert(section)
            studySet.summarySections.append(section)
        }

        var cardOrder = 0
        for item in material.flashcards {
            let front = item.front.trimmingCharacters(in: .whitespacesAndNewlines)
            let back = item.back.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !front.isEmpty, !back.isEmpty else { continue }
            let card = Flashcard(front: front, back: back, order: cardOrder)
            cardOrder += 1
            context.insert(card)
            studySet.flashcards.append(card)
        }

        var questionOrder = 0
        for item in material.quiz {
            let options = item.options
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            guard options.count >= 2, !item.prompt.isEmpty else { continue }
            let question = QuizQuestion(
                prompt: item.prompt,
                options: options,
                correctIndex: min(max(item.correctIndex, 0), options.count - 1),
                explanation: item.explanation,
                order: questionOrder
            )
            questionOrder += 1
            context.insert(question)
            studySet.quizQuestions.append(question)
        }

        try? context.save()
        return studySet
    }
}
