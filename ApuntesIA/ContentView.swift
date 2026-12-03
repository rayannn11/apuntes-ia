import SwiftUI

struct ContentView: View {
    @StateObject private var vm = StudyViewModel()
    @AppStorage("notes") private var notes = ""
    @State private var shown: StudyMode?
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                statusBadge

                ZStack(alignment: .topLeading) {
                    TextEditor(text: $notes)
                        .focused($focused)
                        .padding(8)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    if notes.isEmpty {
                        Text("Pega aquí tus apuntes…")
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 16)
                            .allowsHitTesting(false)
                    }
                }

                HStack {
                    Button {
                        if let s = UIPasteboard.general.string { notes = s }
                    } label: {
                        Label("Pegar", systemImage: "doc.on.clipboard")
                    }
                    Spacer()
                    Text("\(notes.count) caracteres")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(role: .destructive) {
                        notes = ""
                    } label: {
                        Label("Borrar", systemImage: "trash")
                    }
                }
                .font(.subheadline)

                HStack(spacing: 10) {
                    actionButton("Flashcards", icon: "rectangle.on.rectangle", mode: .flashcards)
                    actionButton("Test", icon: "checklist", mode: .quiz)
                    actionButton("Resumen", icon: "text.alignleft", mode: .summary)
                }
            }
            .padding()
            .navigationTitle("Apuntes IA")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Listo") { focused = false }
                }
            }
            .overlay {
                if vm.isLoading {
                    ZStack {
                        Color.black.opacity(0.35).ignoresSafeArea()
                        VStack(spacing: 12) {
                            ProgressView()
                            Text("Generando…")
                        }
                        .padding(24)
                        .background(.regularMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
            .alert("No se pudo generar", isPresented: Binding(
                get: { vm.errorMessage != nil },
                set: { if !$0 { vm.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(vm.errorMessage ?? "")
            }
            .sheet(item: $shown) { mode in
                switch mode {
                case .flashcards: FlashcardsView(cards: vm.cards)
                case .quiz: QuizView(questions: vm.questions)
                case .summary: SummaryView(summary: vm.summary)
                }
            }
        }
    }

    private var statusBadge: some View {
        HStack(spacing: 6) {
            Image(systemName: vm.usesAI ? "sparkles" : "wand.and.stars.inverse")
            Text(vm.usesAI ? "IA del iPhone activa" : "Modo básico (este iPhone no tiene Apple Intelligence)")
                .font(.footnote)
            Spacer()
        }
        .foregroundStyle(vm.usesAI ? .green : .orange)
    }

    private func actionButton(_ title: String, icon: String, mode: StudyMode) -> some View {
        Button {
            focused = false
            Task {
                if await vm.generate(mode, text: notes) {
                    shown = mode
                }
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.title3)
                Text(title).font(.footnote.bold())
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
        }
        .buttonStyle(.borderedProminent)
        .disabled(vm.isLoading)
    }
}
