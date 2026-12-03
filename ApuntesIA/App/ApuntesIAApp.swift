import SwiftUI
import SwiftData

@main
struct ApuntesIAApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: AppSchema.models)
    }
}

/// Punto de entrada visual: carga los datos de prueba la primera vez.
struct RootView: View {
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        HomeView()
            .tint(Theme.Palette.violet)
            .task {
                MockData.seedIfNeeded(modelContext)
            }
    }
}
