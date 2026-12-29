import Foundation
import Security

/// Stores the Home Assistant URL + long-lived access token in the Keychain.
enum TokenStore {
    private static let service = "com.e5bulletproof.smarthome"
    private static let accountURL = "ha-base-url"
    private static let accountToken = "ha-token"

    static func save(url: String, token: String) {
        set(account: accountURL, value: url)
        set(account: accountToken, value: token)
    }

    static func load() -> (url: String, token: String)? {
        guard let url = get(account: accountURL),
              let token = get(account: accountToken),
              !url.isEmpty, !token.isEmpty else { return nil }
        return (url, token)
    }

    static func delete() {
        delete(account: accountURL)
        delete(account: accountToken)
    }

    // MARK: - Keychain plumbing

    private static func set(account: String, value: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
        var add = query
        add[kSecValueData as String] = data
        SecItemAdd(add as CFDictionary, nil)
    }

    private static func get(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func delete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}