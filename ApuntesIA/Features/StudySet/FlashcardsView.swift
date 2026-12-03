import SwiftUI
import SwiftData

// MARK: - ViewModel

/// Sesión de repaso: cola de tarjetas, volteo y puntuación.
@Observable
final class FlashcardSessionViewModel {
    private(set) var queue: [Flashcard] = []
    private(set) var totalInSession = 0
    private(set) var stats: [ReviewRating: Int] = [:]
    private(set) var hasStarted = false
    var isFlipped = false

    var current: Flashcard? { queue.first }

    var isFinished: Bool { hasStarted && queue.isEmpty && totalInSession > 0 }

    var remaining: Int { queue.count }

    var progress: Double {
        guard totalInSession > 0 else { return 0 }
        return Double(totalInSession - queue.count) / Double(totalInSession)
    }

    /// Empieza por las tarjetas pendientes; si no hay, repasa todas.
    func start(with cards: [Flashcard], onlyDue: Bool = true) {
        let now = Date()
        let sorted = cards.sorted { $0.order < $1.order }
        let due = sorted.filter { $0.dueDate <= now }
        queue = (onlyDue && !due.isEmpty) ? due : sorted
        totalInSession = queue.count
        stats = [:]
        isFlipped = false
        hasStarted = true
    }

    func rate(_ rating: ReviewRating) {
        guard !queue.isEmpty else { return }
        let card = queue.removeFirst()
        card.review(rating)
        stats[rating, default: 0] += 1
        // Si no la sabía, vuelve al final de la cola en esta misma sesión.
        if rating == .again {
            queue.append(card)
        }
        isFlipped = false
    }
}

// MARK: - Vista

struct FlashcardsView: View {
    let studySet: StudySet

    @Environment(\.modelContext) private var modelContext
    @State private var session = FlashcardSessionViewModel()
    @State private var drag: CGSize = .zero
    @State private var isAnimatingOut = false

    private var tint: Color {
        studySet.notebook?.color.color ?? Theme.Palette.sky
    }

    var body: some View {
        Group {
            if studySet.flashcards.isEmpty {
                ContentUnavailableView(
                    "Sin tarjetas",
                    systemImage: "rectangle.on.rectangle.angled",
                    description: Text("Este tema no tiene flashcards.")
                )
            } else if session.isFinished {
                finishedView
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
            } else {
                studyView
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: session.isFinished)
        .onAppear {
            if !session.hasStarted {
                session.start(with: studySet.flashcards)
            }
        }
    }

    // MARK: Estudio

    private var studyView: some View {
        VStack(spacing: 18) {
            HStack(spacing: 12) {
                AnimatedProgressBar(progress: session.progress, tint: tint)
                Text("\(session.totalInSession - session.remaining)/\(session.totalInSession)")
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .foregroundStyle(Theme.Palette.textSecondary)
                    .monospacedDigit()
            }
            .padding(.horizontal, 20)

            ZStack {
                ForEach(Array(session.queue.prefix(3)).reversed(), id: \.persistentModelID) { card in
                    cardView(card)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 24)

            controls
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
        }
    }

    @ViewBuilder
    private func cardView(_ card: Flashcard) -> some View {
        let depth = session.queue.firstIndex(of: card) ?? 0
        let isTop = depth == 0

        FlipCardView(
            angle: isTop && session.isFlipped ? 180 : 0,
            front: card.front,
            back: card.back,
            tint: tint
        )
        .overlay(alignment: .topLeading) {
            if isTop { swipeLabel(text: "FÁCIL", color: Theme.Palette.mint, visible: drag.width > 30) }
        }
        .overlay(alignment: .topTrailing) {
            if isTop { swipeLabel(text: "REPASAR", color: Theme.Palette.coral, visible: drag.width < -30) }
        }
        .scaleEffect(1 - CGFloat(depth) * 0.05)
        .offset(y: CGFloat(depth) * 14)
        .offset(isTop ? drag : .zero)
        .rotationEffect(.degrees(isTop ? Double(drag.width / 22) : 0))
        .opacity(depth > 2 ? 0 : 1)
        .zIndex(Double(10 - depth))
        .allowsHitTesting(isTop && !isAnimatingOut)
        .onTapGesture {
            guard isTop else { return }
            Haptics.impact(.light)
            withAnimation(.spring(response: 0.55, dampingFraction: 0.78)) {
                session.isFlipped.toggle()
            }
        }
        .gesture(
            DragGesture()
                .onChanged { value in
                    guard isTop else { return }
                    drag = value.translation
                }
                .onEnded { value in
                    guard isTop else { return }
                    if value.translation.width > 110 {
                        swipeAway(.easy, direction: 1)
                    } else if value.translation.width < -110 {
                        swipeAway(.again, direction: -1)
                    } else {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                            drag = .zero
                        }
                    }
                }
        )
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: depth)
    }

    private func swipeLabel(text: String, color: Color, visible: Bool) -> some View {
        Text(text)
            .font(.system(.headline, design: .rounded, weight: .heavy))
            .foregroundStyle(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(color, lineWidth: 3)
            )
            .rotationEffect(.degrees(text == "FÁCIL" ? -12 : 12))
            .padding(22)
            .opacity(visible ? min(1, Double(abs(drag.width) - 30) / 70) : 0)
    }

    @ViewBuilder
    private var controls: some View {
        if session.isFlipped {
            HStack(spacing: 10) {
                ratingButton(.again, color: Theme.Palette.coral, icon: "arrow.counterclockwise")
                ratingButton(.hard, color: Theme.Palette.amber, icon: "tortoise.fill")
                ratingButton(.easy, color: Theme.Palette.mint, icon: "checkmark")
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else {
            VStack(spacing: 8) {
                Button {
                    Haptics.impact(.light)
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.78)) {
                        session.isFlipped = true
                    }
                } label: {
                    Label("Mostrar respuesta", systemImage: "arrow.triangle.2.circlepath")
                }
                .buttonStyle(PrimaryButtonStyle(tint: tint))

                Text("Desliza → si la sabías · ← si no")
                    .font(.caption)
                    .foregroundStyle(Theme.Palette.textSecondary)
            }
            .transition(.opacity)
        }
    }

    private func ratingButton(_ rating: ReviewRating, color: Color, icon: String) -> some View {
        Button {
            if rating == .easy {
                swipeAway(.easy, direction: 1)
            } else if rating == .again {
                swipeAway(.again, direction: -1)
            } else {
                commit(rating)
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .bold))
                Text(rating.label)
                    .font(.system(.caption, design: .rounded, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous))
            .shadow(color: color.opacity(0.35), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(.bouncy)
        .disabled(isAnimatingOut)
    }

    // MARK: Acciones

    private func swipeAway(_ rating: ReviewRating, direction: CGFloat) {
        isAnimatingOut = true
        withAnimation(.easeIn(duration: 0.22)) {
            drag = CGSize(width: direction * 600, height: drag.height + 40)
        }
        Task {
            try? await Task.sleep(for: .milliseconds(230))
            commit(rating)
            drag = .zero
            isAnimatingOut = false
        }
    }

    private func commit(_ rating: ReviewRating) {
        Haptics.impact(rating == .again ? .rigid : .medium)
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            session.rate(rating)
        }
        studySet.lastStudiedAt = Date()
        StudyActivity.record(in: modelContext, cards: 1)
        if session.isFinished {
            Haptics.success()
            try? modelContext.save()
        }
    }

    // MARK: Final

    private var finishedView: some View {
        ScrollView {
            VStack(spacing: 22) {
                Image(systemName: "party.popper.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(Theme.brandGradient)
                    .symbolEffect(.bounce, value: session.isFinished)
                    .padding(.top, 40)

                VStack(spacing: 6) {
                    Text("¡Sesión completada!")
                        .font(Theme.Fonts.title)
                        .foregroundStyle(Theme.Palette.textPrimary)
                    Text("Has repasado \(session.totalInSession) tarjetas")
                        .font(.body)
                        .foregroundStyle(Theme.Palette.textSecondary)
                }

                HStack(spacing: 10) {
                    statTile(ReviewRating.again.label, value: session.stats[.again] ?? 0, color: Theme.Palette.coral)
                    statTile(ReviewRating.hard.label, value: session.stats[.hard] ?? 0, color: Theme.Palette.amber)
                    statTile(ReviewRating.easy.label, value: session.stats[.easy] ?? 0, color: Theme.Palette.mint)
                }

                VStack(spacing: 8) {
                    Text("Dominio del tema")
                        .font(Theme.Fonts.headline)
                        .foregroundStyle(Theme.Palette.textPrimary)
                    AnimatedProgressBar(progress: studySet.masteryProgress, tint: tint, height: 10)
                    Text("\(Int(studySet.masteryProgress * 100)) % de las tarjetas dominadas")
                        .font(.caption)
                        .foregroundStyle(Theme.Palette.textSecondary)
                }
                .studyCard()

                Button {
                    withAnimation(.spring) {
                        session.start(with: studySet.flashcards, onlyDue: false)
                    }
                } label: {
                    Label("Repasar todas otra vez", systemImage: "arrow.clockwise")
                }
                .buttonStyle(PrimaryButtonStyle(tint: tint))
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
    }

    private func statTile(_ title: String, value: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(color)
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.Palette.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .studyCard(padding: 12)
    }
}

// MARK: - Tarjeta que se voltea en 3D

struct FlipCardView: View, Animatable {
    var angle: Double
    let front: String
    let back: String
    let tint: Color

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    var body: some View {
        ZStack {
            if angle < 90 {
                face(text: front, caption: "PREGUNTA", isAnswer: false)
            } else {
                face(text: back, caption: "RESPUESTA", isAnswer: true)
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
            }
        }
        .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
    }

    private func face(text: String, caption: String, isAnswer: Bool) -> some View {
        VStack(spacing: 16) {
            Text(caption)
                .font(.system(.caption, design: .rounded, weight: .heavy))
                .tracking(1.5)
                .foregroundStyle(isAnswer ? Color.white.opacity(0.85) : tint)

            Spacer(minLength: 0)

            Text(AttributedString.markdown(text))
                .font(.system(isAnswer ? .title3 : .title2, design: .rounded, weight: isAnswer ? .semibold : .bold))
                .foregroundStyle(isAnswer ? Color.white : Theme.Palette.textPrimary)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)

            Spacer(minLength: 0)

            Label(isAnswer ? "Toca para ver la pregunta" : "Toca para voltear", systemImage: "hand.tap.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(isAnswer ? Color.white.opacity(0.75) : Theme.Palette.textSecondary)
        }
        .padding(26)
        .frame(maxWidth: .infinity, maxHeight: 430)
        .background {
            if isAnswer {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(tint.gradient)
            } else {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Theme.Palette.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .strokeBorder(tint.opacity(0.25), lineWidth: 2)
                    )
            }
        }
        .shadow(color: Color.black.opacity(0.10), radius: 18, x: 0, y: 10)
    }
}
