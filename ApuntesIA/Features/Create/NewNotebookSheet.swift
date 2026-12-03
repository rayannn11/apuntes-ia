import SwiftUI
import SwiftData

/// Crear un cuaderno nuevo: nombre, color e icono, con vista previa en directo.
struct NewNotebookSheet: View {
    let nextOrder: Int

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var title = ""
    @State private var color: SubjectColor = .violet
    @State private var icon = "book.closed.fill"
    @FocusState private var nameFocused: Bool

    private let icons = [
        "book.closed.fill", "flask.fill", "leaf.fill", "atom",
        "function", "globe.europe.africa.fill", "building.columns.fill", "character.bubble.fill",
        "paintpalette.fill", "music.note", "laptopcomputer", "heart.text.square.fill"
    ]

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    NotebookCardContent(
                        title: trimmedTitle.isEmpty ? "Mi asignatura" : trimmedTitle,
                        icon: icon,
                        color: color,
                        subtitle: "0 temas",
                        progress: 0
                    )
                    .frame(maxWidth: 220)
                    .frame(maxWidth: .infinity)
                    .animation(.spring(response: 0.4, dampingFraction: 0.75), value: color)

                    TextField("Nombre (ej. Química)", text: $title)
                        .font(Theme.Fonts.headline)
                        .focused($nameFocused)
                        .submitLabel(.done)
                        .padding(16)
                        .background(
                            Theme.Palette.surface,
                            in: RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                                .strokeBorder(nameFocused ? color.color : Theme.Palette.stroke, lineWidth: nameFocused ? 1.5 : 1)
                        )

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Color")
                            .font(Theme.Fonts.headline)
                            .foregroundStyle(Theme.Palette.textPrimary)

                        HStack(spacing: 0) {
                            ForEach(SubjectColor.allCases) { option in
                                Button {
                                    Haptics.selection()
                                    color = option
                                } label: {
                                    Circle()
                                        .fill(option.gradient)
                                        .frame(width: 40, height: 40)
                                        .overlay(
                                            Circle()
                                                .strokeBorder(Theme.Palette.textPrimary, lineWidth: color == option ? 3 : 0)
                                                .padding(-5)
                                        )
                                        .scaleEffect(color == option ? 1.05 : 1)
                                }
                                .buttonStyle(.plain)
                                .frame(maxWidth: .infinity)
                                .accessibilityLabel(option.name)
                            }
                        }
                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: color)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Icono")
                            .font(Theme.Fonts.headline)
                            .foregroundStyle(Theme.Palette.textPrimary)

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: 10) {
                            ForEach(icons, id: \.self) { symbol in
                                Button {
                                    Haptics.selection()
                                    icon = symbol
                                } label: {
                                    Image(systemName: symbol)
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(icon == symbol ? Color.white : Theme.Palette.textPrimary)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 46)
                                        .background(
                                            icon == symbol ? AnyShapeStyle(color.gradient) : AnyShapeStyle(Theme.Palette.surface),
                                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        )
                                }
                                .buttonStyle(.bouncy)
                            }
                        }
                    }
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.Palette.background.ignoresSafeArea())
            .navigationTitle("Nuevo cuaderno")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Crear") { create() }
                        .fontWeight(.bold)
                        .disabled(trimmedTitle.isEmpty)
                }
            }
        }
        .presentationDetents([.large])
        .presentationCornerRadius(32)
        .onAppear { nameFocused = true }
    }

    private func create() {
        let notebook = Notebook(title: trimmedTitle, icon: icon, color: color, order: nextOrder)
        modelContext.insert(notebook)
        try? modelContext.save()
        Haptics.success()
        dismiss()
    }
}
