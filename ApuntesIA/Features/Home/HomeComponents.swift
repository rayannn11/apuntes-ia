import SwiftUI

// MARK: - Tarjeta de racha

struct StreakCard: View {
    let info: StreakInfo

    @State private var bounce = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(Theme.flameGradient)
                    .symbolEffect(.bounce, value: bounce)
                    .frame(width: 54, height: 54)
                    .background(
                        Theme.Palette.flame.opacity(0.14),
                        in: RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(info.currentStreak) \(info.currentStreak == 1 ? "día" : "días") de racha")
                        .font(Theme.Fonts.title3)
                        .foregroundStyle(Theme.Palette.textPrimary)
                        .contentTransition(.numericText())
                    Text(info.studiedToday ? "¡Hoy ya has estudiado! Sigue así" : "Estudia hoy para no perder tu racha")
                        .font(.subheadline)
                        .foregroundStyle(Theme.Palette.textSecondary)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 0) {
                ForEach(info.week) { day in
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(day.isDone ? AnyShapeStyle(Theme.flameGradient) : AnyShapeStyle(Theme.Palette.surfaceSecondary))
                                .frame(width: 30, height: 30)
                            if day.isDone {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 12, weight: .heavy))
                                    .foregroundStyle(.white)
                            }
                        }
                        .overlay(
                            Circle()
                                .strokeBorder(day.isToday ? Theme.Palette.flame : Color.clear, lineWidth: 2)
                                .padding(-4)
                        )

                        Text(day.letter)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(day.isToday ? Theme.Palette.textPrimary : Theme.Palette.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .studyCard()
        .onAppear { bounce += 1 }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Tarjeta de cuaderno

/// Diseño visual de un cuaderno (se reutiliza en la vista previa de "Nuevo cuaderno").
struct NotebookCardContent: View {
    let title: String
    let icon: String
    let color: SubjectColor
    let subtitle: String
    let progress: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.22), in: RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous))

            Spacer(minLength: 10)

            Text(title)
                .font(Theme.Fonts.headline)
                .foregroundStyle(.white)
                .lineLimit(1)

            Text(subtitle)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.85))

            AnimatedProgressBar(progress: progress, tint: .white, height: 6)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 170, alignment: .leading)
        .background {
            ZStack(alignment: .bottomTrailing) {
                color.gradient
                Image(systemName: icon)
                    .font(.system(size: 86, weight: .bold))
                    .foregroundStyle(.white.opacity(0.13))
                    .rotationEffect(.degrees(-12))
                    .offset(x: 20, y: 6)
            }
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        }
        .shadow(color: color.color.opacity(0.35), radius: 12, x: 0, y: 8)
    }
}

struct NotebookCard: View {
    let notebook: Notebook

    var body: some View {
        NotebookCardContent(
            title: notebook.title,
            icon: notebook.icon,
            color: notebook.color,
            subtitle: subtitle,
            progress: notebook.masteryProgress
        )
    }

    private var subtitle: String {
        let count = notebook.studySets.count
        return count == 1 ? "1 tema" : "\(count) temas"
    }
}

// MARK: - Tarjeta de "Continúa estudiando"

struct RecentSetCard: View {
    let studySet: StudySet

    var body: some View {
        let tint = studySet.notebook?.color.color ?? Theme.Palette.violet

        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: studySet.notebook?.icon ?? "doc.text.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(tint)
                    .frame(width: 32, height: 32)
                    .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                Text(studySet.notebook?.title ?? "Sin cuaderno")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.Palette.textSecondary)
                    .lineLimit(1)

                Spacer(minLength: 0)

                if studySet.dueCount > 0 {
                    Text("\(studySet.dueCount)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Theme.Palette.coral, in: Capsule())
                        .accessibilityLabel("\(studySet.dueCount) tarjetas pendientes")
                }
            }

            Text(studySet.title)
                .font(Theme.Fonts.headline)
                .foregroundStyle(Theme.Palette.textPrimary)
                .multilineTextAlignment(.leading)
                .lineLimit(2, reservesSpace: true)

            AnimatedProgressBar(progress: studySet.masteryProgress, tint: tint)

            Text("\(Int(studySet.masteryProgress * 100)) % dominado")
                .font(.caption.weight(.medium))
                .foregroundStyle(Theme.Palette.textSecondary)
        }
        .frame(width: 210, alignment: .leading)
        .studyCard()
    }
}

// MARK: - Fila de tema (lista)

struct StudySetRow: View {
    let studySet: StudySet

    var body: some View {
        let tint = studySet.notebook?.color.color ?? Theme.Palette.violet

        HStack(alignment: .top, spacing: 14) {
            Image(systemName: studySet.sourceType.icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 46, height: 46)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous))

            VStack(alignment: .leading, spacing: 8) {
                Text(studySet.title)
                    .font(Theme.Fonts.headline)
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 6) {
                    StatChip(icon: "rectangle.on.rectangle.angled", text: "\(studySet.flashcards.count)", tint: tint)
                    StatChip(icon: "checklist", text: "\(studySet.quizQuestions.count)", tint: tint)
                    if let best = studySet.bestScore {
                        StatChip(icon: "trophy.fill", text: "\(Int(best * 100)) %", tint: Theme.Palette.amber)
                    }
                }

                AnimatedProgressBar(progress: studySet.masteryProgress, tint: tint, height: 6)
            }

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.Palette.textSecondary)
                .padding(.top, 4)
        }
        .studyCard()
    }
}
