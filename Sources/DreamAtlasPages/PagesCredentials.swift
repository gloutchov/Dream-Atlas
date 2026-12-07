import DreamAtlasCore
import Foundation
import Security

package struct PagesCredentials {
    let destination: PagesDestination
    let service: String

    package init(destination: PagesDestination, bundleIdentifier: String?) {
        self.destination = destination
        service = (bundleIdentifier ?? "org.dreamatlas.app") + ".pages"
    }

    package static func isValid(_ token: String) -> Bool {
        token.hasPrefix("github_pat_") && (20...512).contains(token.utf8.count)
        && token.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_") }
    }

    package func exists() throws -> Bool {
        let status = SecItemCopyMatching(query as CFDictionary, nil)
        if status == errSecItemNotFound { return false }
        guard status == errSecSuccess else { throw PagesError.keychain }
        return true
    }

    package func read() throws -> String {
        var parameters = query
        parameters[kSecReturnData as String] = true
        var item: CFTypeRef?
        let status = SecItemCopyMatching(parameters as CFDictionary, &item)
        if status == errSecItemNotFound { throw PagesError.credential }
        guard status == errSecSuccess, let bytes = item as? Data,
              let token = String(data: bytes, encoding: .utf8) else { throw PagesError.keychain }
        guard Self.isValid(token) else { throw PagesError.credential }
        return token
    }

    package func save(_ token: String) throws {
        guard Self.isValid(token) else { throw PagesError.credential }
        let value = [kSecValueData as String: Data(token.utf8)]
        let status = SecItemUpdate(query as CFDictionary, value as CFDictionary)
        if status == errSecItemNotFound {
            let item = query.merging(value) { _, value in value }
            guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw PagesError.keychain }
        } else if status != errSecSuccess {
            throw PagesError.keychain
        }
    }

    package func remove() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw PagesError.keychain }
    }

    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: "\(destination.repositoryID):\(destination.name.lowercased())"]
    }
}
