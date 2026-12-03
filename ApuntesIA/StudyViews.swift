import SwiftUI

// MARK: - Flashcards

struct FlashcardsView: View {
    let cards: [Flashcard]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            TabView {
                ForEach(cards) { card in
                    CardView(card: card)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 50)
                }
            }
            .tabViewStyle(.page)
            .navigationTitle("Flashcards (\(cards.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}

struct CardView: View {
    let card: Flashcard
    @State private var flipped = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(flipped ? Color.green.opacity(0.18) : Color.blue.opacity(0.15))
            VStack(spacing: 12) {
                Text(flipped ? "Respuesta" : "Pregunta")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                ScrollView {
                    Text(flipped ? card.answer : card.question)
                        .font(.title3)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
                Text("Toca para girar")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
        }
        .padding(.vertical, 24)
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.25)) { flipped.toggle() }
        }
    }
}

// MARK: - Test

struct QuizView: View {
    let questions: [QuizQuestion]
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    @State private var selected: Int?
    @State private var score = 0
    @State private var finished = false

    var body: some View {
        NavigationStack {
            Group {
                if finished {
                    VStack(spacing: 16) {
                        Text("Resultado")
                            .font(.title2.bold())
                        Text("\(score) / \(questions.count)")
                            .font(.system(size: 56, weight: .bold, design: .rounded))
                        Button("Repetir") {
                            index = 0; selected = nil; score = 0; finished = false
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else {
                    let q = questions[index]
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Pregunta \(index + 1) de \(questions.count)")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            Text(q.question)
                                .font(.title3.bold())
                            ForEach(q.options.indices, id: \.self) { i in
                                Button {
                                    guard selected == nil else { return }
                                    selected = i
                                    if i == q.correctIndex { score += 1 }
                                } label: {
                                    Text(q.options[i])
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding()
                                        .background(background(for: i, correct: q.correctIndex))
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                                .buttonStyle(.plain)
                            }
                            if selected != nil {
                                Button(index + 1 == questions.count ? "Ver resultado" : "Siguiente") {
                                    if index + 1 == questions.count {
                                        finished = true
                                    } else {
                                        index += 1
                                        selected = nil
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Test")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }

    private func background(for i: Int, correct: Int) -> Color {
        guard let s = selected else { return Color(.secondarySystemBackground) }
        if i == correct { return Color.green.opacity(0.35) }
        if i == s { return Color.red.opacity(0.35) }
        return Color(.secondarySystemBackground)
    }
}

// MARK: - Resumen

struct SummaryView: View {
    let summary: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(summary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            .navigationTitle("Resumen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    ShareLink(item: summary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}
