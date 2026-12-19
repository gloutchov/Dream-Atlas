import DreamAtlasAI
import DreamAtlasCore
import Foundation
import Security

struct AICredentials {
    enum Slot {
        case local(LocalAIProvider, port: Int)
        case remote(RemoteAIProvider)
    }

    let slot: Slot

    private var query: [String: Any] {
        let bundleID = Bundle.main.bundleIdentifier ?? "org.dreamatlas.app"
        let service: String
        let account: String
        switch slot {
        case let .local(provider, port):
            service = bundleID + ".local-ai"
            account = "\(provider.rawValue):\(port)"
        case let .remote(provider):
            service = bundleID + ".remote-ai"
            account = provider.rawValue
        }
        return [kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: account,
                kSecAttrSynchronizable as String: false]
    }

    func exists() throws -> Bool {
        let status = SecItemCopyMatching(query as CFDictionary, nil)
        if status == errSecItemNotFound { return false }
        guard status == errSecSuccess else { throw LocalAIError.keychain }
        return true
    }

    func read() throws -> String? {
        var request = query
        request[kSecReturnData as String] = true
        var item: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let bytes = item as? Data,
              let value = String(data: bytes, encoding: .utf8) else { throw LocalAIError.keychain }
        guard LocalAIClient.validCredential(value) else { throw LocalAIError.credential }
        return value
    }

    func save(_ value: String) throws {
        guard LocalAIClient.validCredential(value) else { throw LocalAIError.credential }
        let data = [kSecValueData as String: Data(value.utf8)]
        let updated = SecItemUpdate(query as CFDictionary, data as CFDictionary)
        if updated == errSecItemNotFound {
            let item = query.merging(data) { _, value in value }
            let added = SecItemAdd(item as CFDictionary, nil)
            if added == errSecDuplicateItem {
                guard SecItemUpdate(query as CFDictionary, data as CFDictionary) == errSecSuccess else {
                    throw LocalAIError.keychain
                }
            } else if added != errSecSuccess {
                throw LocalAIError.keychain
            }
        } else if updated != errSecSuccess {
            throw LocalAIError.keychain
        }
    }

    func remove() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw LocalAIError.keychain }
    }
}
