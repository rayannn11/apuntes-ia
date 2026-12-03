import SwiftUI
import SwiftData

// MARK: - ViewModel

@Observable
final class QuizViewModel {
    private(set) var questions: [QuizQuestion] = []
    private(set) var index = 0
    private(set) var selected: Int?
    private(set) var correctCount = 0
    private(set) var failed: [QuizQuestion] = []
    private(set) var isFinished = false
    private(set) var hasStarted = false

    var current: QuizQuestion? {
        questions.indices.contains(index) ? questions[index] : nil
    }

    var hasAnswered: Bool { selected != nil }

    var isLast: Bool { index >= questions.count - 1 }

    var progress: Double {
        guard !questions.isEmpty else { return 0 }
        return Double(index + (hasAnswered ? 1 : 0)) / Double(questions.count)
    }

    var score: Double {
        guard !questions.isEmpty else { return 0 }
        return Double(correctCount) / Double(questions.count)
    }

    func start(_ newQuestions: [QuizQuestion], shuffle: Bool = true) {
        questions = shuffle ? newQuestions.shuffled() : newQuestions
        index = 0
        selected = nil
        correctCount = 0
        failed = []
        isFinished = false
        hasStarted = true
    }

    /// Devuelve true si la respuesta es correcta.
    @discardableResult
    func select(_ option: Int) -> Bool {
        guard selected == nil, let question = current else { return false }
        selected = option
        let isCorrect = option == question.correctIndex
        if isCorrect {
            correctCount += 1
        } else {
            failed.append(question)
        }
        return isCorrect
    }

    func next() {
        if index + 1 < questions.count {
            index += 1
            selected = nil
        } else {
            isFinished = true
        }
    }
}

// MARK: - Vista

struct QuizView: View {
    let studySet: StudySet

    @Environment(\.modelContext) private var modelContext
    @State private var quiz = QuizViewModel()
    @State private var shakeTrigger: CGFloat = 0

    private var tint: Color {
        studySet.notebook?.color.color ?? Theme.Palette.mint
    }

    var body: some View {
        Group {
            if studySet.quizQuestions.isEmpty {
                ContentUnavailableView(
                    "Sin preguntas",
                    systemImage: "checklist",
                    description: Text("Este tema no tiene preguntas de test.")
                )
            } else if quiz.isFinished {
                resultsView
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
            } else if let question = quiz.current {
                questionView(question)
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: quiz.isFinished)
        .onAppear {
            if !quiz.hasStarted {
                quiz.start(studySet.quizQuestions)
            }
        }
    }

    // MARK: Pregunta

    private func questionView(_ question: QuizQuestion) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 12) {
                        AnimatedProgressBar(progress: quiz.progress, tint: tint)
                        Text("\(quiz.index + 1)/\(quiz.questions.count)")
                            .font(.system(.subheadline, design: .rounded, weight: .bold))
                            .foregroundStyle(Theme.Palette.textSecondary)
                            .monospacedDigit()
                    }

                    Text(question.prompt)
                        .font(.system(.title3, design: .rounded, weight: .bold))
                        .foregroundStyle(Theme.Palette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .id(question.persistentModelID)
                        .transition(.push(from: .trailing))

                    VStack(spacing: 10) {
                        ForEach(Array(question.options.enumerated()), id: \.offset) { optionIndex, option in
                            optionButton(option, index: optionIndex, question: question)
                        }
                    }
                    .modifier(ShakeEffect(animatableData: shakeTrigger))

                    if quiz.hasAnswered {
                        feedbackCard(question)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }

            if quiz.hasAnswered {
                Button {
                    Haptics.impact(.light)
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                        quiz.next()
                    }
                    if quiz.isFinished {
                        saveResult()
                    }
                } label: {
                    Label(quiz.isLast ? "Ver resultado" : "Siguiente", systemImage: quiz.isLast ? "flag.checkered" : "arrow.right")
                }
                .buttonStyle(PrimaryButtonStyle(tint: tint))
                .padding(.horizontal, 20)
                .padding(.bottom, 14)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: quiz.hasAnswered)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: quiz.index)
    }

    private func optionButton(_ option: String, index optionIndex: Int, question: QuizQuestion) -> some View {
        let letters = ["A", "B", "C", "D", "E", "F"]
        let letter = optionIndex < letters.count ? letters[optionIndex] : "\(optionIndex + 1)"
        let isCorrect = optionIndex == question.correctIndex
        let isSelected = quiz.selected == optionIndex
        let answered = quiz.hasAnswered

        let accent: Color = {
            guard answered else { return tint }
            if isCorrect { return Theme.Palette.success }
            if isSelected { return Theme.Palette.error }
            return Theme.Palette.textSecondary
        }()

        return Button {
            guard !answered else { return }
            let correct = quiz.select(optionIndex)
            StudyActivity.record(in: modelContext, questions: 1)
            if correct {
                Haptics.success()
            } else {
                Haptics.error()
                withAnimation(.linear(duration: 0.4)) {
                    shakeTrigger += 1
                }
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(answered && (isCorrect || isSelected) ? accent : accent.opacity(0.14))
                        .frame(width: 34, height: 34)
                    if answered && isCorrect {
                        Image(systemName: "checkmark").font(.system(size: 14, weight: .heavy)).foregroundStyle(.white)
                    } else if answered && isSelected {
                        Image(systemName: "xmark").font(.system(size: 14, weight: .heavy)).foregroundStyle(.white)
                    } else {
                        Text(letter)
                            .font(.system(.subheadline, design: .rounded, weight: .heavy))
                            .foregroundStyle(accent)
                    }
                }

                Text(option)
                    .font(.body.weight(.medium))
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }
            .padding(14)
            .background(
                answered && (isCorrect || isSelected) ? accent.opacity(0.12) : Theme.Palette.surface,
                in: RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                    .strokeBorder(answered && (isCorrect || isSelected) ? accent : Theme.Palette.stroke, lineWidth: answered && (isCorrect || isSelected) ? 2 : 1)
            )
            .opacity(answered && !isCorrect && !isSelected ? 0.55 : 1)
            .scaleEffect(answered && isCorrect ? 1.02 : 1)
        }
        .buttonStyle(.bouncy)
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: answered)
    }

    private func feedbackCard(_ question: QuizQuestion) -> some View {
        let wasCorrect = quiz.selected == question.correctIndex
        let color = wasCorrect ? Theme.Palette.success : Theme.Palette.error

        return VStack(alignment: .leading, spacing: 8) {
            Label(wasCorrect ? "¡Correcto!" : "Incorrecto", systemImage: wasCorrect ? "checkmark.seal.fill" : "xmark.octagon.fill")
                .font(Theme.Fonts.headline)
                .foregroundStyle(color)

            if !wasCorrect {
                Text("La respuesta correcta es: **\(question.correctAnswer)**")
                    .font(.subheadline)
                    .foregroundStyle(Theme.Palette.textPrimary)
            }

            if !question.explanation.isEmpty {
                Text(AttributedString.markdown(question.explanation))
                    .font(.subheadline)
                    .foregroundStyle(Theme.Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(color.opacity(0.10), in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }

    // MARK: Resultado

    private var resultsView: some View {
        ScrollView {
            VStack(spacing: 22) {
                ScoreRing(score: quiz.score, tint: scoreColor)
                    .frame(width: 170, height: 170)
                    .padding(.top, 24)

                VStack(spacing: 6) {
                    Text(scoreMessage)
                        .font(Theme.Fonts.title)
                        .foregroundStyle(Theme.Palette.textPrimary)
                    Text("\(quiz.correctCount) de \(quiz.questions.count) respuestas correctas")
                        .font(.body)
                        .foregroundStyle(Theme.Palette.textSecondary)
                }

                if !quiz.failed.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Revisa tus fallos", trailing: "\(quiz.failed.count)")
                        ForEach(quiz.failed, id: \.persistentModelID) { question in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(question.prompt)
                                    .font(Theme.Fonts.headline)
                                    .foregroundStyle(Theme.Palette.textPrimary)
                                Label(question.correctAnswer, systemImage: "checkmark.circle.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Theme.Palette.success)
                                if !question.explanation.isEmpty {
                                    Text(AttributedString.markdown(question.explanation))
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.Palette.textSecondary)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .studyCard()
                        }
                    }
                }

                VStack(spacing: 10) {
                    if !quiz.failed.isEmpty {
                        Button {
                            let failed = quiz.failed
                            withAnimation(.spring) { quiz.start(failed) }
                        } label: {
                            Label("Practicar solo los fallos", systemImage: "scope")
                        }
                        .buttonStyle(PrimaryButtonStyle(tint: Theme.Palette.coral))
                    }

                    Button {
                        withAnimation(.spring) { quiz.start(studySet.quizQuestions) }
                    } label: {
                        Label("Repetir test", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(quiz.failed.isEmpty ? AnyButtonStyle(PrimaryButtonStyle(tint: tint)) : AnyButtonStyle(SecondaryButtonStyle()))
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
    }

    private var scoreColor: Color {
        switch quiz.score {
        case 0.8...: return Theme.Palette.success
        case 0.5..<0.8: return Theme.Palette.amber
        default: return Theme.Palette.error
        }
    }

    private var scoreMessage: String {
        switch quiz.score {
        case 1: return "¡Perfecto! 🏆"
        case 0.8..<1: return "¡Muy bien! 🎉"
        case 0.5..<0.8: return "¡Vas por buen camino! 💪"
        default: return "Toca repasar un poco 📚"
        }
    }

    private func saveResult() {
        let result = QuizResult(
            correctCount: quiz.correctCount,
            totalCount: quiz.questions.count,
            failedPrompts: quiz.failed.map(\.prompt)
        )
        modelContext.insert(result)
        studySet.quizResults.append(result)
        studySet.lastStudiedAt = Date()
        try? modelContext.save()
        if quiz.score >= 0.8 { Haptics.success() }
    }
}

// MARK: - Anillo de puntuación

struct ScoreRing: View {
    let score: Double
    let tint: Color

    @State private var shown: Double = 0

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.15), lineWidth: 16)
            Circle()
                .trim(from: 0, to: shown)
                .stroke(tint.gradient, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(Int((shown * 100).rounded()))%")
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .contentTransition(.numericText())
                Text("acierto")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.Palette.textSecondary)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 1.2, dampingFraction: 0.85).delay(0.2)) {
                shown = score
            }
        }
    }
}

/// Permite elegir un estilo de botón u otro en tiempo de ejecución.
struct AnyButtonStyle: ButtonStyle {
    private let makeBodyClosure: (Configuration) -> AnyView

    init<S: ButtonStyle>(_ style: S) {
        makeBodyClosure = { configuration in AnyView(style.makeBody(configuration: configuration)) }
    }

    func makeBody(configuration: Configuration) -> some View {
        makeBodyClosure(configuration)
    }
}
