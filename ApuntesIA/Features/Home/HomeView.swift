import SwiftUI
import SwiftData

/// Pantalla principal estilo Knowunity: saludo, racha, búsqueda,
/// "Continúa estudiando" y cuadrícula de cuadernos.
struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Notebook.order) private var notebooks: [Notebook]
    @Query(sort: \StudyActivity.day, order: .reverse) private var activities: [StudyActivity]

    @State private var viewModel = HomeViewModel()
    @AppStorage("userName") private var userName = "Rayane"

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    StreakCard(info: viewModel.streak(from: activities))
                    SearchField(text: $viewModel.searchText)

                    if viewModel.isSearching {
                        searchResults
                    } else {
                        recentSection
                        notebooksSection
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 130)
                .animation(.snappy, value: viewModel.isSearching)
            }
            .scrollDismissesKeyboard(.immediately)
            .background(Theme.Palette.background.ignoresSafeArea())
            .safeAreaInset(edge: .top, spacing: 0) { glassStatusBar }
            .overlay(alignment: .bottom) { addButtonBar }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Notebook.self) { notebook in
                NotebookDetailView(notebook: notebook)
            }
            .navigationDestination(for: StudySet.self) { studySet in
                StudySetView(studySet: studySet)
            }
            .sheet(isPresented: $viewModel.isShowingNewNotebook) {
                NewNotebookSheet(nextOrder: notebooks.count)
            }
        }
        .sheet(isPresented: $viewModel.isShowingCreateSheet) {
            CreateMaterialSheet(notebooks: notebooks)
        }
        .sheet(isPresented: $viewModel.isShowingSettings) {
            SettingsView()
        }
    }

    // MARK: - Cabecera

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Date().formatted(.dateTime.weekday(.wide).day().month(.wide)).capitalized)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.Palette.textSecondary)

                Text(greetingText)
                    .font(Theme.Fonts.largeTitle)
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }

            Spacer(minLength: 0)

            Button {
                Haptics.selection()
                viewModel.isShowingSettings = true
            } label: {
                Text(initial)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(Theme.brandGradient, in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.5), lineWidth: 2))
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Theme.Palette.textSecondary)
                            .padding(4)
                            .background(Theme.Palette.surface, in: Circle())
                            .offset(x: 3, y: 3)
                    }
                    .shadow(color: Theme.Palette.violet.opacity(0.3), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(.bouncy)
            .accessibilityLabel("Ajustes")
        }
    }

    private var greetingText: String {
        let greeting = viewModel.greeting()
        return userName.isEmpty ? "\(greeting) 👋" : "\(greeting), \(userName) 👋"
    }

    private var initial: String {
        userName.first.map { String($0).uppercased() } ?? "🙂"
    }

    // MARK: - Continúa estudiando

    @ViewBuilder
    private var recentSection: some View {
        let recents = viewModel.recentStudySets(in: notebooks)
        if !recents.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                SectionHeader(title: "Continúa estudiando")

                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 14) {
                        ForEach(recents) { studySet in
                            NavigationLink(value: studySet) {
                                RecentSetCard(studySet: studySet)
                            }
                            .buttonStyle(.bouncy)
                        }
                    }
                    .scrollTargetLayout()
                    .padding(.vertical, 12)
                }
                .scrollTargetBehavior(.viewAligned)
                .contentMargins(.horizontal, 20, for: .scrollContent)
                .padding(.horizontal, -20)
            }
        }
    }

    // MARK: - Cuadernos

    private var notebooksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Tus cuadernos", trailing: "\(notebooks.count)")
            notebookGrid(notebooks, showsNewButton: true)
        }
    }

    private func notebookGrid(_ items: [Notebook], showsNewButton: Bool) -> some View {
        LazyVGrid(columns: columns, spacing: 14) {
            ForEach(items) { notebook in
                NavigationLink(value: notebook) {
                    NotebookCard(notebook: notebook)
                }
                .buttonStyle(.bouncy)
                .contextMenu {
                    Button(role: .destructive) {
                        withAnimation(.snappy) {
                            modelContext.delete(notebook)
                        }
                    } label: {
                        Label("Eliminar cuaderno", systemImage: "trash")
                    }
                }
            }

            if showsNewButton {
                newNotebookButton
            }
        }
    }

    private var newNotebookButton: some View {
        Button {
            Haptics.selection()
            viewModel.isShowingNewNotebook = true
        } label: {
            VStack(spacing: 10) {
                Image(systemName: "plus")
                    .font(.system(size: 22, weight: .bold))
                    .frame(width: 44, height: 44)
                    .background(Theme.Palette.violet.opacity(0.12), in: Circle())
                Text("Nuevo cuaderno")
                    .font(Theme.Fonts.headline)
            }
            .foregroundStyle(Theme.Palette.violet)
            .frame(maxWidth: .infinity, minHeight: 170)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .strokeBorder(
                        Theme.Palette.violet.opacity(0.45),
                        style: StrokeStyle(lineWidth: 2, dash: [7, 6])
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        }
        .buttonStyle(.bouncy)
    }

    // MARK: - Resultados de búsqueda

    @ViewBuilder
    private var searchResults: some View {
        let foundNotebooks = viewModel.filteredNotebooks(notebooks)
        let foundSets = viewModel.matchingStudySets(in: notebooks)

        if foundNotebooks.isEmpty && foundSets.isEmpty {
            ContentUnavailableView.search(text: viewModel.searchText)
                .padding(.top, 30)
        } else {
            if !foundSets.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Temas", trailing: "\(foundSets.count)")
                    ForEach(foundSets) { studySet in
                        NavigationLink(value: studySet) {
                            StudySetRow(studySet: studySet)
                        }
                        .buttonStyle(.bouncy)
                    }
                }
            }
            if !foundNotebooks.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Cuadernos", trailing: "\(foundNotebooks.count)")
                    notebookGrid(foundNotebooks, showsNewButton: false)
                }
            }
        }
    }

    // MARK: - Barra de estado con cristal y botón flotante

    private var glassStatusBar: some View {
        Color.clear
            .frame(height: 0)
            .background(.ultraThinMaterial, ignoresSafeAreaEdges: .top)
    }

    private var addButtonBar: some View {
        FloatingAddButton {
            viewModel.isShowingCreateSheet = true
        }
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity)
        .background(alignment: .bottom) {
            LinearGradient(
                colors: [Theme.Palette.background.opacity(0), Theme.Palette.background],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 120)
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }
}

#Preview("Claro") {
    HomeView()
        .modelContainer(MockData.previewContainer)
}

#Preview("Oscuro") {
    HomeView()
        .modelContainer(MockData.previewContainer)
        .preferredColorScheme(.dark)
}
