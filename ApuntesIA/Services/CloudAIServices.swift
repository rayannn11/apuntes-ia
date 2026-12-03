import Foundation

// MARK: - OpenAI (Structured Outputs con JSON Schema)

struct OpenAIService: AIServiceProtocol {
    let apiKey: String
    let model: String

    private let endpoint = URL(string: "https://api.openai.com/v1/chat/completions")!

    private var headers: [String: String] {
        ["Authorization": "Bearer \(apiKey)"]
    }

    func generateStudyMaterial(from text: String) async throws -> GeneratedStudyMaterial {
        let body: [String: Any] = [
            "model": model,
            "temperature": 0.4,
            "messages": [
                ["role": "system", "content": StudyPrompt.system],
                ["role": "user", "content": StudyPrompt.userMessage(for: text)]
            ],
            "response_format": [
                "type": "json_schema",
                "json_schema": [
                    "name": "study_material",
                    "strict": true,
                    "schema": StudyMaterialSchema.openAI
                ] as [String: Any]
            ] as [String: Any]
        ]

        let json = try await HTTP.postJSON(url: endpoint, body: body, headers: headers)
        let message = try firstMessage(in: json)

        if let refusal = message["refusal"] as? String, !refusal.isEmpty {
            throw AIServiceError.refused(refusal)
        }
        guard let content = message["content"] as? String else { throw AIServiceError.invalidResponse }
        return try HTTP.decodeMaterial(content)
    }

    func answer(question: String, context: String) async throws -> String {
        let body: [String: Any] = [
            "model": model,
            "temperature": 0.5,
            "messages": [
                ["role": "system", "content": StudyPrompt.chatSystem],
                ["role": "user", "content": StudyPrompt.chatMessage(question: question, context: context)]
            ]
        ]
        let json = try await HTTP.postJSON(url: endpoint, body: body, headers: headers)
        let message = try firstMessage(in: json)
        guard let content = message["content"] as? String, !content.isEmpty else {
            throw AIServiceError.invalidResponse
        }
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func firstMessage(in json: [String: Any]) throws -> [String: Any] {
        guard
            let choices = json["choices"] as? [[String: Any]],
            let message = choices.first?["message"] as? [String: Any]
        else { throw AIServiceError.invalidResponse }
        return message
    }
}

// MARK: - Google Gemini (responseSchema)

struct GeminiService: AIServiceProtocol {
    let apiKey: String
    let model: String

    private var endpoint: URL {
        let safeModel = model.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? model
        return URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(safeModel):generateContent")!
    }

    private var headers: [String: String] {
        ["x-goog-api-key": apiKey]
    }

    func generateStudyMaterial(from text: String) async throws -> GeneratedStudyMaterial {
        let body: [String: Any] = [
            "systemInstruction": ["parts": [["text": StudyPrompt.system]]],
            "contents": [
                ["role": "user", "parts": [["text": StudyPrompt.userMessage(for: text)]]]
            ],
            "generationConfig": [
                "temperature": 0.4,
                "responseMimeType": "application/json",
                "responseSchema": StudyMaterialSchema.gemini
            ] as [String: Any]
        ]
        let json = try await HTTP.postJSON(url: endpoint, body: body, headers: headers)
        return try HTTP.decodeMaterial(try firstText(in: json))
    }

    func answer(question: String, context: String) async throws -> String {
        let body: [String: Any] = [
            "systemInstruction": ["parts": [["text": StudyPrompt.chatSystem]]],
            "contents": [
                ["role": "user", "parts": [["text": StudyPrompt.chatMessage(question: question, context: context)]]]
            ],
            "generationConfig": ["temperature": 0.5]
        ]
        let json = try await HTTP.postJSON(url: endpoint, body: body, headers: headers)
        return try firstText(in: json).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func firstText(in json: [String: Any]) throws -> String {
        guard
            let candidates = json["candidates"] as? [[String: Any]],
            let content = candidates.first?["content"] as? [String: Any],
            let parts = content["parts"] as? [[String: Any]]
        else {
            if let feedback = json["promptFeedback"] as? [String: Any],
               let reason = feedback["blockReason"] as? String {
                throw AIServiceError.refused(reason)
            }
            throw AIServiceError.invalidResponse
        }
        let text = parts.compactMap { $0["text"] as? String }.joined()
        guard !text.isEmpty else { throw AIServiceError.emptyResult }
        return text
    }
}
