import SwiftUI

/// Ajustes: nombre, motor de IA y claves de API.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @AppStorage("userName") private var userName = "Rayane"
    @AppStorage(AIProvider.storageKey) private var providerRaw = AIProvider.automatic.rawValue
    @AppStorage(AIDefaults.openAIModelKey) private var openAIModel = AIDefaults.openAIModel
    @AppStorage(AIDefaults.geminiModelKey) private var geminiModel = AIDefaults.geminiModel

    @State private var openAIKey = ""
    @State private var geminiKey = ""

    private var provider: AIProvider {
        AIProvider(rawValue: providerRaw) ?? .automatic
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Perfil") {
                    TextField("Tu nombre", text: $userName)
                        .textContentType(.givenName)
                }

                Section {
                    ForEach(AIProvider.allCases) { option in
                        Button {
                            Haptics.selection()
                            providerRaw = option.rawValue
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: icon(for: option))
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 34, height: 34)
                                    .background(color(for: option).gradient, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(option.title)
                                        .font(Theme.Fonts.headline)
                                        .foregroundStyle(Theme.Palette.textPrimary)
                                    Text(option.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(Theme.Palette.textSecondary)
                                }
                                Spacer(minLength: 0)
                                if provider == option {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(Theme.Palette.violet)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    Text("Motor de IA")
                } footer: {
                    Text("Ahora mismo se usa: \(AIServiceFactory.activeEngineName)")
                }

                if provider == .automatic {
                    Section {
                        Label(
                            AIServiceFactory.isAppleIntelligenceAvailable
                                ? "Apple Intelligence está disponible en este iPhone."
                                : "Este iPhone no tiene Apple Intelligence activada. Se usará el modo básico (sin IA real). Para mejores resultados, usa OpenAI o Gemini.",
                            systemImage: AIServiceFactory.isAppleIntelligenceAvailable ? "checkmark.seal.fill" : "info.circle.fill"
                        )
                        .font(.subheadline)
                        .foregroundStyle(AIServiceFactory.isAppleIntelligenceAvailable ? Theme.Palette.success : Theme.Palette.textSecondary)
                    }
                }

                if provider == .openAI {
                    Section {
                        SecureField("sk-…", text: $openAIKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .onChange(of: openAIKey) { _, newValue in
                                KeychainStore.set(newValue, for: .openAI)
                            }
                        TextField("Modelo", text: $openAIModel)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } header: {
                        Text("OpenAI")
                    } footer: {
                        Text("Crea tu clave en platform.openai.com → API keys. Se guarda solo en este iPhone. Modelos: gpt-4o-mini (barato) o gpt-4o.")
                    }
                }

                if provider == .gemini {
                    Section {
                        SecureField("AIza…", text: $geminiKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .onChange(of: geminiKey) { _, newValue in
                                KeychainStore.set(newValue, for: .gemini)
                            }
                        TextField("Modelo", text: $geminiModel)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } header: {
                        Text("Google Gemini")
                    } footer: {
                        Text("Crea tu clave gratis en aistudio.google.com → Get API key. Se guarda solo en este iPhone.")
                    }
                }

                Section("Acerca de") {
                    LabeledContent("Versión", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0")
                    LabeledContent("Tus apuntes", value: "Se guardan en el iPhone")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.Palette.background.ignoresSafeArea())
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                        .fontWeight(.bold)
                }
            }
            .onAppear {
                openAIKey = KeychainStore.get(.openAI) ?? ""
                geminiKey = KeychainStore.get(.gemini) ?? ""
            }
        }
        .presentationCornerRadius(32)
    }

    private func icon(for provider: AIProvider) -> String {
        switch provider {
        case .automatic: return "iphone"
        case .openAI: return "brain.head.profile"
        case .gemini: return "sparkle"
        }
    }

    private func color(for provider: AIProvider) -> Color {
        switch provider {
        case .automatic: return Theme.Palette.violet
        case .openAI: return Theme.Palette.mint
        case .gemini: return Theme.Palette.sky
        }
    }
}
