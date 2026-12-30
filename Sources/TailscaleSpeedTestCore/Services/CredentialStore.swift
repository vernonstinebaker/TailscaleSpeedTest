import Foundation

public enum CredentialStoreError: Error, Equatable, Sendable {
    case storeFailed
    case retrieveFailed
    case deleteFailed
}

extension CredentialStoreError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .storeFailed:
            "Failed to save credential to secure storage."
        case .retrieveFailed:
            "Failed to read credential from secure storage."
        case .deleteFailed:
            "Failed to delete credential from secure storage."
        }
    }
}

public protocol CredentialStore: Sendable {
    func storeCredential(_ credential: String, for key: String) throws // periphery:ignore
    func retrieveCredential(for key: String) throws -> String? // periphery:ignore
    func deleteCredential(for key: String) throws // periphery:ignore
}

public final class InMemoryCredentialStore: @unchecked Sendable, CredentialStore {
    private let lock = NSLock()
    private var storage: [String: String] = [:]

    public init() {}

    public func storeCredential(_ credential: String, for key: String) throws {
        lock.withLock { storage[key] = credential }
    }

    public func retrieveCredential(for key: String) throws -> String? {
        lock.withLock { storage[key] }
    }

    public func deleteCredential(for key: String) throws {
        lock.withLock { storage[key] = nil }
    }
}

#if canImport(Security)
    import Security

    public final class KeychainCredentialStore: CredentialStore {
        private let service: String

        public init(service: String = "com.tailscale-speed-test.credentials") {
            self.service = service
        }

        public func storeCredential(_ credential: String, for key: String) throws {
            guard let data = credential.data(using: .utf8) else {
                throw CredentialStoreError.storeFailed
            }

            let updateQuery: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: key,
                kSecAttrSynchronizable as String: kSecAttrSynchronizableAny
            ]
            let attributesToUpdate: [String: Any] = [
                kSecValueData as String: data,
                kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlocked
            ]

            let updateStatus = SecItemUpdate(updateQuery as CFDictionary, attributesToUpdate as CFDictionary)
            if updateStatus == errSecSuccess {
                return
            }

            var addQuery: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: key,
                kSecValueData as String: data,
                kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlocked,
                kSecAttrSynchronizable as String: true as Any
            ]

            var addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            if addStatus != errSecSuccess, addStatus != errSecDuplicateItem {
                addQuery[kSecAttrSynchronizable as String] = false as Any
                addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            }

            guard addStatus == errSecSuccess else {
                throw CredentialStoreError.storeFailed
            }
        }

        public func retrieveCredential(for key: String) throws -> String? {
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: key,
                kSecReturnData as String: true,
                kSecMatchLimit as String: kSecMatchLimitOne,
                kSecAttrSynchronizable as String: kSecAttrSynchronizableAny
            ]

            var result: AnyObject?
            let status = SecItemCopyMatching(query as CFDictionary, &result)

            guard status == errSecSuccess, let data = result as? Data else {
                if status == errSecItemNotFound {
                    return nil
                }
                throw CredentialStoreError.retrieveFailed
            }

            return String(data: data, encoding: .utf8)
        }

        public func deleteCredential(for key: String) throws {
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: key,
                kSecAttrSynchronizable as String: kSecAttrSynchronizableAny
            ]

            let status = SecItemDelete(query as CFDictionary)
            guard status == errSecSuccess || status == errSecItemNotFound else {
                throw CredentialStoreError.deleteFailed
            }
        }
    }
#endif
