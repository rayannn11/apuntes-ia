import Foundation
import SwiftData

/// Datos de prueba para ver la interfaz desde el primer minuto.
/// Se cargan solo la primera vez que se abre la app (si no hay cuadernos).
enum MockData {

    // MARK: - Contenedor para las Previews de Xcode

    @MainActor
    static let previewContainer: ModelContainer = {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        do {
            let container = try ModelContainer(
                for: Notebook.self, StudySet.self, Flashcard.self, QuizQuestion.self,
                QuizResult.self, SummarySection.self, StudyActivity.self,
                configurations: configuration
            )
            seed(container.mainContext)
            return container
        } catch {
            fatalError("No se pudo crear el contenedor de preview: \(error)")
        }
    }()

    // MARK: - Carga inicial

    static func seedIfNeeded(_ context: ModelContext) {
        let count = (try? context.fetchCount(FetchDescriptor<Notebook>())) ?? 0
        guard count == 0 else { return }
        seed(context)
    }

    static func seed(_ context: ModelContext) {
        let quimica = makeNotebook("Química", icon: "flask.fill", color: .violet, order: 0, context: context)
        let biologia = makeNotebook("Biología", icon: "leaf.fill", color: .mint, order: 1, context: context)
        let historia = makeNotebook("Historia", icon: "building.columns.fill", color: .amber, order: 2, context: context)
        let mates = makeNotebook("Matemáticas", icon: "function", color: .sky, order: 3, context: context)
        let fisica = makeNotebook("Física", icon: "atom", color: .coral, order: 4, context: context)
        _ = makeNotebook("Inglés", icon: "character.bubble.fill", color: .pink, order: 5, context: context)

        // Química · Termoquímica
        makeSet(
            "Termoquímica: entalpía y ley de Hess",
            source: .pdf, in: quimica, daysAgo: 0, mastered: 3, context: context,
            flashcards: [
                ("¿Qué es la entalpía (H)?", "Una función de estado que, a presión constante, mide el calor intercambiado: ΔH = Qp."),
                ("¿Qué indica ΔH < 0?", "Reacción exotérmica: el sistema libera calor al entorno."),
                ("Enuncia la ley de Hess", "Si una reacción es suma de otras, su ΔH es la suma de las ΔH de esas reacciones."),
                ("¿Qué es la entalpía de formación estándar?", "La ΔH al formarse 1 mol de compuesto a partir de sus elementos en estado estándar (25 °C, 1 bar)."),
                ("Fórmula de la energía libre de Gibbs", "ΔG = ΔH − TΔS. Si ΔG < 0, el proceso es espontáneo."),
                ("¿Qué mide la entropía (S)?", "El grado de desorden o de dispersión de la energía de un sistema.")
            ],
            quiz: [
                ("Una reacción con ΔH = −285 kJ/mol es…", ["Endotérmica", "Exotérmica", "Isotérmica", "Siempre no espontánea"], 1,
                 "ΔH negativo significa que el sistema libera calor: es exotérmica."),
                ("Según la ley de Hess, la ΔH de una reacción global…", ["Depende del camino seguido", "Es la suma de las ΔH de las etapas", "Siempre vale cero", "Solo depende de la temperatura"], 1,
                 "La entalpía es una función de estado: no depende del camino, por eso se pueden sumar las etapas."),
                ("Un proceso es espontáneo cuando…", ["ΔG > 0", "ΔG = 0", "ΔG < 0", "ΔS < 0"], 2,
                 "Con ΔG < 0 el proceso ocurre por sí solo a T y P constantes.")
            ],
            summary: [
                ("Entalpía y calor de reacción",
                 "La **entalpía** es una función de estado. A presión constante, el calor que se intercambia coincide con **ΔH**.",
                 ["ΔH < 0 → exotérmica (libera calor)", "ΔH > 0 → endotérmica (absorbe calor)"]),
                ("Ley de Hess",
                 "Como la entalpía no depende del camino, la **ΔH de una reacción** se calcula sumando las de reacciones intermedias.",
                 ["Si inviertes una reacción, cambia el signo de ΔH", "Si la multiplicas, multiplica también ΔH"]),
                ("Espontaneidad",
                 "La **energía libre de Gibbs** combina entalpía y entropía: **ΔG = ΔH − TΔS**.",
                 ["ΔG < 0 → espontáneo", "ΔG > 0 → no espontáneo", "ΔG = 0 → equilibrio"])
            ],
            results: [(2, 3), (3, 3)]
        )

        // Química · Cinética
        makeSet(
            "Cinética química",
            source: .scan, in: quimica, daysAgo: 1, mastered: 1, context: context,
            flashcards: [
                ("¿Qué es la velocidad de reacción?", "La variación de la concentración de reactivos o productos por unidad de tiempo."),
                ("¿Qué es la energía de activación (Ea)?", "La energía mínima que deben tener las moléculas para que el choque sea eficaz."),
                ("¿Qué hace un catalizador?", "Baja la energía de activación y acelera la reacción sin consumirse."),
                ("Ecuación de Arrhenius", "k = A · e^(−Ea/RT)")
            ],
            quiz: [
                ("Un catalizador…", ["Aumenta la Ea", "Cambia la ΔH de la reacción", "Disminuye la Ea", "Se consume en la reacción"], 2,
                 "Ofrece un camino alternativo con menor energía de activación; la ΔH no cambia."),
                ("Si aumenta la temperatura, la constante de velocidad k…", ["Disminuye", "Aumenta", "No cambia", "Se hace cero"], 1,
                 "Según Arrhenius, k crece exponencialmente con T.")
            ],
            summary: [
                ("Velocidad de reacción",
                 "Mide lo rápido que cambian las **concentraciones**. Depende de la temperatura, la concentración, la superficie de contacto y los **catalizadores**.",
                 ["Ley de velocidad: v = k[A]^m[B]^n", "El orden total es m + n"])
            ]
        )

        // Biología
        makeSet(
            "La célula eucariota",
            source: .text, in: biologia, daysAgo: 2, mastered: 2, context: context,
            flashcards: [
                ("¿Función de la mitocondria?", "Producir energía (ATP) mediante la respiración celular."),
                ("¿Qué contienen los ribosomas?", "ARN ribosómico y proteínas; fabrican proteínas."),
                ("¿Dónde está el ADN en la célula eucariota?", "Principalmente en el núcleo, rodeado por la envoltura nuclear."),
                ("¿Qué hace la membrana plasmática?", "Separa la célula del exterior y controla qué entra y qué sale.")
            ],
            quiz: [
                ("¿Qué orgánulo produce la mayor parte del ATP?", ["Ribosoma", "Aparato de Golgi", "Mitocondria", "Lisosoma"], 2,
                 "La respiración celular aerobia ocurre en la mitocondria.")
            ],
            summary: [
                ("Orgánulos principales",
                 "La célula eucariota tiene **núcleo** definido y orgánulos con membrana, como la **mitocondria** o el **retículo endoplasmático**.",
                 ["Núcleo: guarda el ADN", "Mitocondria: energía", "Ribosomas: proteínas"])
            ],
            results: [(1, 1)]
        )

        // Historia
        makeSet(
            "La Revolución francesa",
            source: .pdf, in: historia, daysAgo: 4, mastered: 0, context: context,
            flashcards: [
                ("¿Qué pasó el 14 de julio de 1789?", "La toma de la Bastilla, símbolo del inicio de la Revolución."),
                ("¿Qué fueron los Estados Generales?", "Una asamblea de los tres estamentos (clero, nobleza y tercer estado) convocada por Luis XVI."),
                ("¿Qué fue el Terror?", "La etapa (1793-1794) de represión dirigida por Robespierre y el Comité de Salvación Pública.")
            ],
            quiz: [
                ("¿Quién lideró la etapa del Terror?", ["Napoleón", "Robespierre", "Luis XVI", "Danton"], 1,
                 "Robespierre dirigía el Comité de Salvación Pública.")
            ],
            summary: [
                ("Causas",
                 "Crisis **económica**, sociedad **estamental** injusta e ideas de la **Ilustración**.",
                 ["Deuda del Estado", "Malas cosechas", "Privilegios de clero y nobleza"])
            ]
        )

        // Matemáticas
        makeSet(
            "Derivadas: reglas básicas",
            source: .scan, in: mates, daysAgo: 3, mastered: 2, context: context,
            flashcards: [
                ("Derivada de xⁿ", "n · xⁿ⁻¹"),
                ("Regla de la cadena", "(f∘g)′(x) = f′(g(x)) · g′(x)"),
                ("Derivada de sen(x)", "cos(x)")
            ],
            quiz: [
                ("¿Cuál es la derivada de x³?", ["x²", "3x²", "3x³", "x³/3"], 1,
                 "Se baja el exponente y se resta uno: 3x².")
            ],
            summary: [
                ("Reglas de derivación",
                 "La **derivada** mide la pendiente de la recta tangente. Las reglas básicas permiten derivar sin usar límites.",
                 ["Suma: se deriva cada término", "Producto: f′g + fg′"])
            ]
        )

        // Física
        makeSet(
            "Leyes de Newton",
            source: .text, in: fisica, daysAgo: 6, mastered: 1, context: context,
            flashcards: [
                ("Primera ley (inercia)", "Un cuerpo sigue en reposo o con MRU si la fuerza neta es cero."),
                ("Segunda ley", "F = m · a"),
                ("Tercera ley", "A toda acción le corresponde una reacción igual y de sentido contrario.")
            ],
            quiz: [],
            summary: []
        )

        // Racha: ha estudiado los últimos 5 días (hoy incluido)
        let calendar = Calendar.current
        for offset in [0, 1, 2, 3, 4, 8, 9] {
            if let date = calendar.date(byAdding: .day, value: -offset, to: Date()) {
                let activity = StudyActivity(day: date)
                activity.cardsReviewed = Int.random(in: 5...25)
                context.insert(activity)
            }
        }

        try? context.save()
    }

    // MARK: - Ayudantes

    @discardableResult
    private static func makeNotebook(_ title: String, icon: String, color: SubjectColor, order: Int, context: ModelContext) -> Notebook {
        let notebook = Notebook(title: title, icon: icon, color: color, order: order)
        context.insert(notebook)
        return notebook
    }

    private static func makeSet(
        _ title: String,
        source: SourceType,
        in notebook: Notebook,
        daysAgo: Int,
        mastered: Int,
        context: ModelContext,
        flashcards: [(String, String)],
        quiz: [(String, [String], Int, String)],
        summary: [(String, String, [String])],
        results: [(Int, Int)] = [],
        sourceText: String? = nil
    ) {
        let now = Date()
        let calendar = Calendar.current
        let studiedAt = calendar.date(byAdding: .day, value: -daysAgo, to: now) ?? now

        let defaultText = summary.map { "\($0.0)\n\($0.1)" }.joined(separator: "\n\n")
        let studySet = StudySet(title: title, sourceText: sourceText ?? defaultText, sourceType: source)
        studySet.createdAt = studiedAt.addingTimeInterval(-3 * 86_400)
        studySet.lastStudiedAt = studiedAt
        context.insert(studySet)
        notebook.studySets.append(studySet)

        for (index, item) in flashcards.enumerated() {
            let card = Flashcard(front: item.0, back: item.1, order: index)
            if index < mastered {
                card.repetitions = 3
                card.intervalDays = 7
                card.dueDate = calendar.date(byAdding: .day, value: 5, to: now) ?? now
                card.lastReviewedAt = studiedAt
            }
            context.insert(card)
            studySet.flashcards.append(card)
        }

        for (index, item) in quiz.enumerated() {
            let question = QuizQuestion(prompt: item.0, options: item.1, correctIndex: item.2, explanation: item.3, order: index)
            context.insert(question)
            studySet.quizQuestions.append(question)
        }

        for (index, item) in summary.enumerated() {
            let section = SummarySection(heading: item.0, body: item.1, keyPoints: item.2, order: index)
            context.insert(section)
            studySet.summarySections.append(section)
        }

        for result in results {
            let quizResult = QuizResult(correctCount: result.0, totalCount: result.1, date: studiedAt)
            context.insert(quizResult)
            studySet.quizResults.append(quizResult)
        }
    }
}
