import Foundation
#if canImport(Security)
import Security
#endif

/// Errors thrown while persisting or reading the session Bearer token.
enum TokenStoreError: Error, Equatable, Sendable {
    case emptyToken
    case encodingFailed
    case storageFailure(status: Int32)
}

/// Persistence boundary for the authenticated member Bearer token.
///
/// Implementations must never log token values or persist passwords.
protocol TokenStore: Sendable {
    func saveToken(_ token: String) throws
    func readToken() throws -> String?
    func deleteToken() throws
}

/// Thread-safe in-memory token store for unit tests and offline demos.
final class InMemoryTokenStore: TokenStore, @unchecked Sendable {
    private let lock = NSLock()
    private var storedToken: String?
    private var saveFailure: TokenStoreError?

    init(initialToken: String? = nil, saveFailure: TokenStoreError? = nil) {
        self.storedToken = initialToken
        self.saveFailure = saveFailure
    }

    func saveToken(_ token: String) throws {
        guard !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw TokenStoreError.emptyToken
        }
        lock.lock()
        defer { lock.unlock() }
        if let saveFailure {
            throw saveFailure
        }
        storedToken = token
    }

    func readToken() throws -> String? {
        lock.lock()
        defer { lock.unlock() }
        return storedToken
    }

    func deleteToken() throws {
        lock.lock()
        defer { lock.unlock() }
        storedToken = nil
    }
}

#if canImport(Security)
/// Keychain-backed token store for authenticated QA and production sessions.
///
/// Stores only the Bearer token string with `AfterFirstUnlockThisDeviceOnly`
/// accessibility and never logs secrets.
final class KeychainTokenStore: TokenStore, @unchecked Sendable {
    private let service: String
    private let account: String

    init(
        service: String = "com.example.kojaya.dev.session",
        account: String = "member-bearer-token"
    ) {
        self.service = service
        self.account = account
    }

    func saveToken(_ token: String) throws {
        guard !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw TokenStoreError.emptyToken
        }
        guard let data = token.data(using: .utf8) else {
            throw TokenStoreError.encodingFailed
        }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecSuccess {
            return
        }

        if updateStatus == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw TokenStoreError.storageFailure(status: addStatus)
            }
            return
        }

        throw TokenStoreError.storageFailure(status: updateStatus)
    }

    func readToken() throws -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess else {
            throw TokenStoreError.storageFailure(status: status)
        }
        guard let data = result as? Data,
              let token = String(data: data, encoding: .utf8) else {
            throw TokenStoreError.encodingFailed
        }
        return token
    }

    func deleteToken() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw TokenStoreError.storageFailure(status: status)
        }
    }
}
#endif
