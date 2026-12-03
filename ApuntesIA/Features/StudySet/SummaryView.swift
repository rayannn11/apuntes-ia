import SwiftUI

/// Resumen inteligente con formato limpio tipo Notion.
struct SummaryView: View {
    let studySet: StudySet

    private var tint: Color {
        studySet.notebook?.color.color ?? Theme.Palette.violet
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                if studySet.summarySections.isEmpty {
                    ContentUnavailableView(
                        "Sin resumen",
                        systemImage: "doc.text",
                        description: Text("Este tema no tiene resumen todavía.")
                    )
                    .padding(.top, 30)
                } else {
                    ForEach(Array(studySet.sortedSections.enumerated()), id: \.element.persistentModelID) { index, section in
                        SummarySectionCard(section: section, number: index + 1, tint: tint)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Label(studySet.sourceType.label, systemImage: studySet.sourceType.icon)
                Text("·")
                Text(studySet.createdAt.formatted(date: .abbreviated, time: .omitted))
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.Palette.textSecondary)

            Text(studySet.title)
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.Palette.textPrimary)

            HStack(spacing: 6) {
                StatChip(icon: "list.bullet.rectangle", text: "\(studySet.summarySections.count) secciones", tint: tint)
                StatChip(icon: "rectangle.on.rectangle.angled", text: "\(studySet.flashcards.count) tarjetas", tint: tint)
                StatChip(icon: "checklist", text: "\(studySet.quizQuestions.count) preguntas", tint: tint)
            }
        }
        .padding(.top, 6)
    }
}

struct SummarySectionCard: View {
    let section: SummarySection
    let number: Int
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(number)")
                    .font(.system(.subheadline, design: .rounded, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(tint.gradient, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                Text(section.heading)
                    .font(Theme.Fonts.title3)
                    .foregroundStyle(Theme.Palette.textPrimary)
            }

            if !section.body.isEmpty {
                Text(AttributedString.markdown(section.body))
                    .font(.body)
                    .foregroundStyle(Theme.Palette.textPrimary.opacity(0.9))
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }

            if !section.keyPoints.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(section.keyPoints.enumerated()), id: \.offset) { _, point in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Image(systemName: "sparkle")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(tint)
                            Text(AttributedString.markdown(point))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Theme.Palette.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(tint.opacity(0.09), in: RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .studyCard()
    }
}
