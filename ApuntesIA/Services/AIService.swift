import Foundation

// MARK: - Contrato común

/// Lo que la IA devuelve para unos apuntes. Coincide con el JSON Schema de `StudyMaterialSchema`.
struct GeneratedStudyMaterial: Codable {
    struct Section: Codable {
        let heading: String
        let body: String
        let keyPoints: [String]
    }

    struct Card: Codable {
        let front: String
        let back: String
    }

    struct Question: Codable {
        let prompt: String
        let options: [String]
        let correctIndex: Int
        let explanation: String
    }

    let title: String
    let summary: [Section]
    let flashcards: [Card]
    let quiz: [Question]
}

protocol AIServiceProtocol {
    func generateStudyMaterial(from text: String) async throws -> GeneratedStudyMaterial
    func answer(question: String, context: String) async throws -> String
}

enum AIServiceError: LocalizedError {
    case missingAPIKey
    case http(Int, String)
    case invalidResponse
    case refused(String)
    case emptyResult

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Falta la clave de API. Añádela en Ajustes."
        case .http(let code, let message):
            return "Error \(code) de la IA: \(message)"
        case .invalidResponse:
            return "La IA devolvió una respuesta que no se pudo leer. Inténtalo de nuevo."
        case .refused(let reason):
            return "La IA no pudo procesar el texto: \(reason)"
        case .emptyResult:
            return "La IA no generó contenido con estos apuntes. Prueba con un texto más largo."
        }
    }
}

// MARK: - Proveedor elegido en Ajustes

enum AIProvider: String, CaseIterable, Identifiable {
    case automatic
    case openAI
    case gemini

    var id: String { rawValue }

    var title: String {
        switch self {
        case .automatic: return "En el iPhone (gratis)"
        case .openAI: return "OpenAI"
        case .gemini: return "Google Gemini"
        }
    }

    var subtitle: String {
        switch self {
        case .automatic: return "Apple Intelligence si tu iPhone la tiene; si no, modo básico sin conexión."
        case .openAI: return "GPT-4o / GPT-4o-mini. Necesita tu clave de API."
        case .gemini: return "Gemini Flash. Necesita tu clave de API."
        }
    }

    static let storageKey = "aiProvider"

    static var selected: AIProvider {
        AIProvider(rawValue: UserDefaults.standard.string(forKey: storageKey) ?? "") ?? .automatic
    }
}

enum AIDefaults {
    static let openAIModelKey = "openAIModel"
    static let geminiModelKey = "geminiModel"
    static let openAIModel = "gpt-4o-mini"
    static let geminiModel = "gemini-2.5-flash"

    static var currentOpenAIModel: String {
        let value = UserDefaults.standard.string(forKey: openAIModelKey) ?? ""
        return value.trimmingCharacters(in: .whitespaces).isEmpty ? openAIModel : value
    }

    static var currentGeminiModel: String {
        let value = UserDefaults.standard.string(forKey: geminiModelKey) ?? ""
        return value.trimmingCharacters(in: .whitespaces).isEmpty ? geminiModel : value
    }
}

// MARK: - Fábrica

enum AIServiceFactory {
    /// Devuelve el servicio según Ajustes. Si falta la clave, usa el del iPhone.
    static func make() -> AIServiceProtocol {
        switch AIProvider.selected {
        case .openAI:
            if let key = KeychainStore.get(.openAI), !key.isEmpty {
                return OpenAIService(apiKey: key, model: AIDefaults.currentOpenAIModel)
            }
        case .gemini:
            if let key = KeychainStore.get(.gemini), !key.isEmpty {
                return GeminiService(apiKey: key, model: AIDefaults.currentGeminiModel)
            }
        case .automatic:
            break
        }
        return onDevice()
    }

    static func onDevice() -> AIServiceProtocol {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), AppleIntelligenceService.isAvailable {
            return AppleIntelligenceService()
        }
        #endif
        return LocalAIService()
    }

    static var isAppleIntelligenceAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return AppleIntelligenceService.isAvailable
        }
        #endif
        return false
    }

    /// Nombre del motor que se usará ahora mismo (para mostrarlo en la interfaz).
    static var activeEngineName: String {
        switch AIProvider.selected {
        case .openAI where !(KeychainStore.get(.openAI) ?? "").isEmpty:
            return "OpenAI · \(AIDefaults.currentOpenAIModel)"
        case .gemini where !(KeychainStore.get(.gemini) ?? "").isEmpty:
            return "Gemini · \(AIDefaults.currentGeminiModel)"
        default:
            return isAppleIntelligenceAvailable ? "Apple Intelligence (en el iPhone)" : "Modo básico sin conexión"
        }
    }
}

// MARK: - Instrucciones y esquema JSON compartidos

enum StudyPrompt {
    static let maxCharacters = 60_000

    static let system = """
    Eres un tutor experto que crea material de estudio a partir de los apuntes de un estudiante.
    Reglas:
    - Usa SOLO la información de los apuntes. No inventes datos.
    - Escribe en el mismo idioma que los apuntes.
    - "title": un título corto y claro para el tema (máximo 60 caracteres).
    - "summary": de 3 a 6 secciones. "body" es un párrafo claro con los conceptos clave en **negrita** (Markdown). \
    "keyPoints": de 2 a 4 puntos breves por sección.
    - "flashcards": de 8 a 15 tarjetas. "front" es una pregunta concreta; "back" una respuesta breve y correcta.
    - "quiz": de 6 a 10 preguntas tipo examen con EXACTAMENTE 4 opciones plausibles, solo una correcta. \
    "correctIndex" es la posición (0-3) de la correcta. Varía esa posición entre preguntas. \
    "explanation" explica en 1-2 frases por qué es la correcta.
    """

    static let chatSystem = """
    Eres un tutor amable. Responde a la pregunta del estudiante basándote en sus apuntes. \
    Si la respuesta no está en los apuntes, dilo y da una explicación general breve. \
    Responde en el idioma de la pregunta, de forma clara y concisa. Puedes usar **negrita** para conceptos clave.
    """

    static func userMessage(for text: String) -> String {
        "Apuntes:\n\n\(String(text.prefix(maxCharacters)))"
    }

    static func chatMessage(question: String, context: String) -> String {
        "Apuntes:\n\(String(context.prefix(maxCharacters)))\n\nPregunta: \(question)"
    }
}

enum StudyMaterialSchema {
    /// JSON Schema estricto (OpenAI Structured Outputs).
    static var openAI: [String: Any] {
        func object(_ properties: [String: Any]) -> [String: Any] {
            [
                "type": "object",
                "properties": properties,
                "required": Array(properties.keys),
                "additionalProperties": false
            ]
        }
        let string: [String: Any] = ["type": "string"]
        let stringArray: [String: Any] = ["type": "array", "items": string]

        return object([
            "title": string,
            "summary": ["type": "array", "items": object(["heading": string, "body": string, "keyPoints": stringArray])],
            "flashcards": ["type": "array", "items": object(["front": string, "back": string])],
            "quiz": ["type": "array", "items": object([
                "prompt": string,
                "options": stringArray,
                "correctIndex": ["type": "integer"],
                "explanation": string
            ])]
        ])
    }

    /// Esquema en el formato de Gemini (responseSchema).
    static var gemini: [String: Any] {
        func object(_ properties: [String: Any], order: [String]) -> [String: Any] {
            [
                "type": "OBJECT",
                "properties": properties,
                "required": order,
                "propertyOrdering": order
            ]
        }
        let string: [String: Any] = ["type": "STRING"]
        let stringArray: [String: Any] = ["type": "ARRAY", "items": string]

        return object([
            "title": string,
            "summary": ["type": "ARRAY", "items": object(["heading": string, "body": string, "keyPoints": stringArray], order: ["heading", "body", "keyPoints"])],
            "flashcards": ["type": "ARRAY", "items": object(["front": string, "back": string], order: ["front", "back"])],
            "quiz": ["type": "ARRAY", "items": object([
                "prompt": string,
                "options": stringArray,
                "correctIndex": ["type": "INTEGER"],
                "explanation": string
            ], order: ["prompt", "options", "correctIndex", "explanation"])]
        ], order: ["title", "summary", "flashcards", "quiz"])
    }
}

// MARK: - Utilidades de red

enum HTTP {
    static func postJSON(url: URL, body: [String: Any], headers: [String: String]) async throws -> [String: Any] {
        var request = URLRequest(url: url, timeoutInterval: 180)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        for (field, value) in headers {
            request.setValue(value, forHTTPHeaderField: field)
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]

        guard (200..<300).contains(status) else {
            let error = json?["error"] as? [String: Any]
            let message = error?["message"] as? String
                ?? String(data: data, encoding: .utf8)?.prefix(200).description
                ?? "desconocido"
            throw AIServiceError.http(status, message)
        }
        guard let json else { throw AIServiceError.invalidResponse }
        return json
    }

    static func decodeMaterial(_ jsonText: String) throws -> GeneratedStudyMaterial {
        var cleaned = jsonText.trimmingCharacters(in: .whitespacesAndNewlines)
        // Por si el modelo envuelve el JSON en ```json … ```
        if cleaned.hasPrefix("```") {
            cleaned = cleaned
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard let data = cleaned.data(using: .utf8) else { throw AIServiceError.invalidResponse }
        do {
            return try JSONDecoder().decode(GeneratedStudyMaterial.self, from: data)
        } catch {
            throw AIServiceError.invalidResponse
        }
    }
}
