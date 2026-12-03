import SwiftUI

// MARK: - Botón flotante (+)

struct FloatingAddButton: View {
    var action: () -> Void

    @State private var taps = 0

    var body: some View {
        Button {
            taps += 1
            action()
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 66, height: 66)
                .background(Theme.brandGradient, in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1))
                .shadow(color: Theme.Palette.violet.opacity(0.45), radius: 16, x: 0, y: 8)
                .symbolEffect(.bounce, value: taps)
        }
        .buttonStyle(.bouncy)
        .sensoryFeedback(.impact(weight: .medium), trigger: taps)
        .accessibilityLabel("Crear nuevo material")
    }
}

// MARK: - Barra de búsqueda

struct SearchField: View {
    @Binding var text: String
    var placeholder: String = "Busca temas o cuadernos"

    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.body.weight(.semibold))
                .foregroundStyle(focused ? Theme.Palette.violet : Theme.Palette.textSecondary)

            TextField(placeholder, text: $text)
                .focused($focused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .foregroundStyle(Theme.Palette.textPrimary)

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.Palette.textSecondary)
                }
                .buttonStyle(.plain)
                .transition(.scale.combined(with: .opacity))
                .accessibilityLabel("Borrar búsqueda")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background(
            Theme.Palette.surface,
            in: RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                .strokeBorder(focused ? Theme.Palette.violet : Theme.Palette.stroke, lineWidth: focused ? 1.5 : 1)
        )
        .animation(.easeOut(duration: 0.2), value: focused)
        .animation(.spring(duration: 0.25), value: text.isEmpty)
    }
}

// MARK: - Cabecera de sección

struct SectionHeader: View {
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(Theme.Fonts.title3)
                .foregroundStyle(Theme.Palette.textPrimary)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.Palette.textSecondary)
            }
        }
    }
}

// MARK: - Chip de estadística

struct StatChip: View {
    let icon: String
    let text: String
    var tint: Color = Theme.Palette.violet

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
            Text(text)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(tint.opacity(0.12), in: Capsule())
    }
}
