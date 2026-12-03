import Foundation
import Security

/// Guarda las claves de API en el Llavero del iPhone.
/// Si el Llavero no está disponible (algunas apps instaladas con Sideloadly), usa UserDefaults.
enum KeychainStore {
    enum Key: String {
        case openAI = "openai_api_key"
        case gemini = "gemini_api_key"
    }

    private static let service = "com.rayane.apuntesia.v2"

    static func get(_ key: Key) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key.rawValue,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecSuccess, let data = item as? Data, let value = String(data: data, encoding: .utf8) {
            return value
        }
        return UserDefaults.standard.string(forKey: "fallback_" + key.rawValue)
    }

    static func set(_ value: String, for key: Key) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key.rawValue
        ]
        SecItemDelete(base as CFDictionary)
        UserDefaults.standard.removeObject(forKey: "fallback_" + key.rawValue)

        guard !trimmed.isEmpty else { return }

        var attributes = base
        attributes[kSecValueData as String] = Data(trimmed.utf8)
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let status = SecItemAdd(attributes as CFDictionary, nil)
        if status != errSecSuccess {
            UserDefaults.standard.set(trimmed, forKey: "fallback_" + key.rawValue)
        }
    }
}
