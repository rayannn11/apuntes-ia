import SwiftUI
import SwiftData

/// Lista de temas de un cuaderno.
struct NotebookDetailView: View {
    let notebook: Notebook

    @Environment(\.modelContext) private var modelContext
    @State private var showingCreate = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                hero

                if notebook.studySets.isEmpty {
                    ContentUnavailableView(
                        "Aún no hay temas",
                        systemImage: "tray",
                        description: Text("Pulsa + para crear material con IA a partir de tus apuntes.")
                    )
                    .padding(.top, 20)
                } else {
                    SectionHeader(title: "Temas", trailing: "\(notebook.studySets.count)")

                    ForEach(notebook.sortedStudySets) { studySet in
                        NavigationLink(value: studySet) {
                            StudySetRow(studySet: studySet)
                        }
                        .buttonStyle(.bouncy)
                        .contextMenu {
                            Button(role: .destructive) {
                                withAnimation(.snappy) {
                                    modelContext.delete(studySet)
                                }
                            } label: {
                                Label("Eliminar tema", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 120)
        }
        .background(Theme.Palette.background.ignoresSafeArea())
        .navigationTitle(notebook.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        .overlay(alignment: .bottom) {
            FloatingAddButton { showingCreate = true }
                .padding(.bottom, 10)
        }
        .sheet(isPresented: $showingCreate) {
            CreateMaterialSheet(notebooks: [notebook])
        }
    }

    private var hero: some View {
        let color = notebook.color

        return HStack(spacing: 16) {
            Image(systemName: notebook.icon)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
                .shadow(color: color.color.opacity(0.35), radius: 10, x: 0, y: 6)

            VStack(alignment: .leading, spacing: 8) {
                Text(notebook.title)
                    .font(Theme.Fonts.title)
                    .foregroundStyle(Theme.Palette.textPrimary)

                HStack(spacing: 6) {
                    StatChip(icon: "square.stack.3d.up.fill", text: "\(notebook.studySets.count) temas", tint: color.color)
                    StatChip(icon: "rectangle.on.rectangle.angled", text: "\(notebook.flashcardCount)", tint: color.color)
                }

                AnimatedProgressBar(progress: notebook.masteryProgress, tint: color.color, height: 6)
            }
        }
        .studyCard()
    }
}
