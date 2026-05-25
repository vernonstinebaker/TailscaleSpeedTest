import Foundation

public enum CredentialStoreError: Error, Equatable, Sendable {
    case storeFailed
    case retrieveFailed
    case deleteFailed
}

public protocol CredentialStore: Sendable {
    func storeCredential(_ credential: String, for key: String) throws // periphery:ignore
    func retrieveCredential(for key: String) throws -> String? // periphery:ignore
    func deleteCredential(for key: String) throws // periphery:ignore
}

public final class InMemoryCredentialStore: @unchecked Sendable, CredentialStore {
    private var storage: [String: String] = [:]

    public init() {}

    public func storeCredential(_ credential: String, for key: String) throws {
        storage[key] = credential
    }

    public func retrieveCredential(for key: String) throws -> String? {
        storage[key]
    }

    public func deleteCredential(for key: String) throws {
        storage[key] = nil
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

            try? deleteCredential(for: key)

            var query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: key,
                kSecValueData as String: data,
                kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlocked,
                kSecAttrSynchronizable as String: true as Any,
            ]

            var status = SecItemAdd(query as CFDictionary, nil)

            if status != errSecSuccess {
                query[kSecAttrSynchronizable as String] = false as Any
                status = SecItemAdd(query as CFDictionary, nil)
            }

            guard status == errSecSuccess else {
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
                kSecAttrSynchronizable as String: kSecAttrSynchronizableAny,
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
                kSecAttrSynchronizable as String: kSecAttrSynchronizableAny,
            ]

            let status = SecItemDelete(query as CFDictionary)
            guard status == errSecSuccess || status == errSecItemNotFound else {
                throw CredentialStoreError.deleteFailed
            }
        }
    }
#endif
