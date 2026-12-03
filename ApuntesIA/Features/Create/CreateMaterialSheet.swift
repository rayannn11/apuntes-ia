import SwiftUI
import SwiftData
import PhotosUI
import UniformTypeIdentifiers

/// Modal que aparece al pulsar (+): elegir cuaderno y origen del contenido.
/// Extrae el texto (PDF / OCR / texto), lo envía a la IA y guarda el resultado.
struct CreateMaterialSheet: View {
    let notebooks: [Notebook]

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var selectedNotebookID: PersistentIdentifier?
    @State private var phase: Phase = .choosing
    @State private var isPasting = false
    @State private var pastedText = ""

    @State private var showingFileImporter = false
    @State private var showingScanChoice = false
    @State private var showingScanner = false
    @State private var showingPhotoPicker = false
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var processingTask: Task<Void, Never>?

    @Namespace private var chipNamespace

    enum Phase: Equatable {
        case choosing
        case processing
        case failed(String)
    }

    /// Lo que el usuario ha aportado.
    enum Input {
        case file(URL)
        case images([UIImage])
        case photos([PhotosPickerItem])
        case text(String)

        var source: SourceType {
            switch self {
            case .file(let url):
                return UTType(filenameExtension: url.pathExtension)?.conforms(to: .image) == true ? .scan : (url.pathExtension.lowercased() == "pdf" ? .pdf : .text)
            case .images, .photos: return .scan
            case .text: return .text
            }
        }
    }

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()

            switch phase {
            case .choosing:
                chooser
                    .transition(.opacity.combined(with: .move(edge: .leading)))
            case .processing:
                AIProcessingView(engine: AIServiceFactory.activeEngineName) {
                    processingTask?.cancel()
                    phase = .choosing
                }
                .transition(.opacity.combined(with: .scale(scale: 0.92)))
            case .failed(let message):
                failureView(message)
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: phase)
        .presentationDetents([.large])
        .presentationDragIndicator(phase == .processing ? .hidden : .visible)
        .presentationCornerRadius(32)
        .interactiveDismissDisabled(phase == .processing)
        .onAppear {
            if selectedNotebookID == nil {
                selectedNotebookID = notebooks.first?.persistentModelID
            }
        }
        .fileImporter(
            isPresented: $showingFileImporter,
            allowedContentTypes: [.pdf, .plainText, .text, .rtf, .image],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                process(.file(url))
            }
        }
        .confirmationDialog("Escanear apuntes", isPresented: $showingScanChoice, titleVisibility: .visible) {
            if DocumentScannerView.isSupported {
                Button("Usar la cámara") { showingScanner = true }
            }
            Button("Elegir fotos de la galería") { showingPhotoPicker = true }
            Button("Cancelar", role: .cancel) {}
        }
        .photosPicker(
            isPresented: $showingPhotoPicker,
            selection: $photoItems,
            maxSelectionCount: 10,
            matching: .images
        )
        .onChange(of: photoItems) { _, items in
            guard !items.isEmpty else { return }
            photoItems = []
            process(.photos(items))
        }
        .fullScreenCover(isPresented: $showingScanner) {
            DocumentScannerView { images in
                showingScanner = false
                if !images.isEmpty { process(.images(images)) }
            } onCancel: {
                showingScanner = false
            }
            .ignoresSafeArea()
        }
    }

    private var selectedNotebook: Notebook? {
        notebooks.first { $0.persistentModelID == selectedNotebookID }
    }

    private var trimmedText: String {
        pastedText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Pantalla de elección

    private var chooser: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Crear material")
                        .font(Theme.Fonts.largeTitle)
                        .foregroundStyle(Theme.Palette.textPrimary)
                    Text("La IA convierte tus apuntes en resúmenes, flashcards y tests.")
                        .font(.body)
                        .foregroundStyle(Theme.Palette.textSecondary)
                    Label(AIServiceFactory.activeEngineName, systemImage: "cpu")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.Palette.violet)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Theme.Palette.violet.opacity(0.1), in: Capsule())
                        .padding(.top, 4)
                }
                .padding(.top, 28)

                if notebooks.isEmpty {
                    ContentUnavailableView(
                        "Primero crea un cuaderno",
                        systemImage: "books.vertical",
                        description: Text("Cierra esta ventana y pulsa «Nuevo cuaderno».")
                    )
                } else {
                    notebookPicker
                    importOptions
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var notebookPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("¿En qué cuaderno?")
                .font(Theme.Fonts.headline)
                .foregroundStyle(Theme.Palette.textPrimary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(notebooks) { notebook in
                        notebookChip(notebook)
                    }
                }
                .padding(.vertical, 4)
            }
            .contentMargins(.horizontal, 20, for: .scrollContent)
            .padding(.horizontal, -20)
        }
    }

    private func notebookChip(_ notebook: Notebook) -> some View {
        let isSelected = notebook.persistentModelID == selectedNotebookID

        return Button {
            Haptics.selection()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                selectedNotebookID = notebook.persistentModelID
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: notebook.icon)
                Text(notebook.title)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(isSelected ? Color.white : Theme.Palette.textPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background {
                if isSelected {
                    Capsule()
                        .fill(notebook.color.gradient)
                        .matchedGeometryEffect(id: "selectedChip", in: chipNamespace)
                } else {
                    Capsule()
                        .fill(Theme.Palette.surface)
                        .overlay(Capsule().strokeBorder(Theme.Palette.stroke, lineWidth: 1))
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var importOptions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Añade tus apuntes")
                .font(Theme.Fonts.headline)
                .foregroundStyle(Theme.Palette.textPrimary)

            Button {
                Haptics.selection()
                showingFileImporter = true
            } label: {
                ImportOptionCard(
                    icon: "doc.richtext.fill",
                    title: "Subir PDF o archivo",
                    subtitle: "PDF, texto o imagen desde Archivos",
                    tint: Theme.Palette.sky
                )
            }
            .buttonStyle(.bouncy)

            Button {
                Haptics.selection()
                showingScanChoice = true
            } label: {
                ImportOptionCard(
                    icon: "camera.viewfinder",
                    title: "Escanear apuntes",
                    subtitle: "Cámara o galería · lee también tu letra",
                    tint: Theme.Palette.mint
                )
            }
            .buttonStyle(.bouncy)

            Button {
                Haptics.selection()
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                    isPasting.toggle()
                }
            } label: {
                ImportOptionCard(
                    icon: "text.alignleft",
                    title: "Pegar texto",
                    subtitle: "Desde cualquier app o web",
                    tint: Theme.Palette.violet,
                    isExpanded: isPasting
                )
            }
            .buttonStyle(.bouncy)

            if isPasting {
                pasteEditor
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    private var pasteEditor: some View {
        VStack(spacing: 12) {
            TextEditor(text: $pastedText)
                .scrollContentBackground(.hidden)
                .font(.body)
                .foregroundStyle(Theme.Palette.textPrimary)
                .frame(minHeight: 170)
                .padding(12)
                .background(
                    Theme.Palette.surface,
                    in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                )
                .overlay(alignment: .topLeading) {
                    if pastedText.isEmpty {
                        Text("Pega aquí tus apuntes…")
                            .foregroundStyle(Theme.Palette.textSecondary)
                            .padding(.horizontal, 17)
                            .padding(.vertical, 20)
                            .allowsHitTesting(false)
                    }
                }
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                        .strokeBorder(Theme.Palette.stroke, lineWidth: 1)
                )

            HStack {
                Button {
                    if let clip = UIPasteboard.general.string {
                        pastedText = clip
                        Haptics.selection()
                    }
                } label: {
                    Label("Pegar del portapapeles", systemImage: "doc.on.clipboard")
                        .font(.subheadline.weight(.semibold))
                }
                .tint(Theme.Palette.violet)
                Spacer()
                Text("\(trimmedText.count) caracteres")
                    .font(.caption)
                    .foregroundStyle(Theme.Palette.textSecondary)
                    .monospacedDigit()
            }

            Button {
                process(.text(trimmedText))
            } label: {
                Label("Generar con IA", systemImage: "sparkles")
            }
            .buttonStyle(.primary)
            .disabled(trimmedText.count < 40)
            .opacity(trimmedText.count < 40 ? 0.5 : 1)
        }
    }

    // MARK: - Error

    private func failureView(_ message: String) -> some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 54))
                .foregroundStyle(Theme.Palette.coral)
                .symbolEffect(.bounce, value: message)
            Text("Algo ha fallado")
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.Palette.textPrimary)
            Text(message)
                .font(.body)
                .foregroundStyle(Theme.Palette.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
            Spacer()
            VStack(spacing: 10) {
                Button {
                    phase = .choosing
                } label: {
                    Label("Volver a intentarlo", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.primary)
                Button("Cerrar") { dismiss() }
                    .buttonStyle(.secondary)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }

    // MARK: - Proceso completo: texto → IA → SwiftData

    private func process(_ input: Input) {
        guard let notebook = selectedNotebook else { return }
        Haptics.impact(.medium)
        phase = .processing

        processingTask = Task {
            do {
                let rawText: String
                switch input {
                case .file(let url):
                    rawText = try await TextExtractor.text(fromFileAt: url)
                case .images(let images):
                    rawText = try await TextExtractor.text(from: images)
                case .photos(let items):
                    var images: [UIImage] = []
                    for item in items {
                        if let data = try? await item.loadTransferable(type: Data.self),
                           let image = UIImage(data: data) {
                            images.append(image)
                        }
                    }
                    guard !images.isEmpty else { throw TextExtractionError.unreadableFile }
                    rawText = try await TextExtractor.text(from: images)
                case .text(let text):
                    rawText = text
                }

                let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard text.count >= 40 else { throw TextExtractionError.noTextFound }
                try Task.checkCancellation()

                let material = try await AIServiceFactory.make().generateStudyMaterial(from: text)
                try Task.checkCancellation()

                StudyMaterialImporter.save(material, sourceText: text, source: input.source, in: notebook, context: modelContext)
                Haptics.success()
                dismiss()
            } catch is CancellationError {
                phase = .choosing
            } catch {
                if Task.isCancelled {
                    phase = .choosing
                    return
                }
                Haptics.error()
                phase = .failed(error.localizedDescription)
            }
        }
    }
}

// MARK: - Tarjeta de opción

struct ImportOptionCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let tint: Color
    var isExpanded: Bool = false

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 52, height: 52)
                .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(Theme.Fonts.headline)
                    .foregroundStyle(Theme.Palette.textPrimary)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Theme.Palette.textSecondary)
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.Palette.textSecondary)
                .rotationEffect(.degrees(isExpanded ? 90 : 0))
        }
        .studyCard(padding: 14)
    }
}

// MARK: - Animación de carga de la IA

struct AIProcessingView: View {
    var engine: String = ""
    var onCancel: (() -> Void)? = nil

    @State private var rotation: Double = 0
    @State private var pulse = false
    @State private var messageIndex = 0

    private let messages = [
        "Leyendo tus apuntes…",
        "Detectando los conceptos clave…",
        "Escribiendo el resumen…",
        "Creando flashcards…",
        "Preparando tu test…",
        "Últimos retoques ✨"
    ]

    var body: some View {
        VStack(spacing: 36) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Theme.Palette.violet.opacity(0.10))
                    .frame(width: 200, height: 200)
                    .scaleEffect(pulse ? 1.08 : 0.9)

                Circle()
                    .fill(Theme.Palette.sky.opacity(0.10))
                    .frame(width: 160, height: 160)
                    .scaleEffect(pulse ? 0.92 : 1.06)

                Circle()
                    .trim(from: 0, to: 0.72)
                    .stroke(
                        AngularGradient(
                            colors: [Theme.Palette.violet, Theme.Palette.sky, Theme.Palette.mint, Theme.Palette.violet],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .frame(width: 128, height: 128)
                    .rotationEffect(.degrees(rotation))

                Image(systemName: "sparkles")
                    .font(.system(size: 46, weight: .semibold))
                    .foregroundStyle(Theme.brandGradient)
                    .symbolEffect(.pulse, options: .repeating)
            }

            VStack(spacing: 10) {
                Text("La IA está trabajando")
                    .font(Theme.Fonts.title)
                    .foregroundStyle(Theme.Palette.textPrimary)

                Text(messages[messageIndex])
                    .font(.body.weight(.medium))
                    .foregroundStyle(Theme.Palette.textSecondary)
                    .id(messageIndex)
                    .transition(.push(from: .bottom))

                if !engine.isEmpty {
                    Text(engine)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.Palette.violet)
                        .padding(.top, 6)
                }
            }
            .frame(height: 100)

            Spacer()

            if let onCancel {
                Button("Cancelar", action: onCancel)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.Palette.textSecondary)
                    .padding(.bottom, 24)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            withAnimation(.linear(duration: 1.1).repeatForever(autoreverses: false)) {
                rotation = 360
            }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1.6))
                withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                    messageIndex = (messageIndex + 1) % messages.count
                }
            }
        }
    }
}
