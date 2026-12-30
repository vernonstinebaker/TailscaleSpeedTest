import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Suite(.serialized)
struct CredentialStoreTests {
    // MARK: - InMemoryCredentialStore Tests

    @Test
    func inMemoryStoreRoundTrip() throws {
        let store = InMemoryCredentialStore()
        try store.storeCredential("tskey-client-secret", for: "oauth-client-1")
        let retrieved = try store.retrieveCredential(for: "oauth-client-1")
        #expect(retrieved == "tskey-client-secret")
    }

    @Test
    func inMemoryStoreReturnsNilForMissingKey() throws {
        let store = InMemoryCredentialStore()
        let retrieved = try store.retrieveCredential(for: "nonexistent")
        #expect(retrieved == nil)
    }

    @Test
    func inMemoryStoreOverwriteReplacesValue() throws {
        let store = InMemoryCredentialStore()
        try store.storeCredential("old-value", for: "key")
        try store.storeCredential("new-value", for: "key")
        let retrieved = try store.retrieveCredential(for: "key")
        #expect(retrieved == "new-value")
    }

    @Test
    func inMemoryStoreDeleteRemovesValue() throws {
        let store = InMemoryCredentialStore()
        try store.storeCredential("secret", for: "key")
        try store.deleteCredential(for: "key")
        let retrieved = try store.retrieveCredential(for: "key")
        #expect(retrieved == nil)
    }

    @Test
    func inMemoryStoreDeleteNonexistentDoesNotThrow() throws {
        let store = InMemoryCredentialStore()
        try store.deleteCredential(for: "ghost")
    }

    @Test
    func inMemoryStoreMultipleKeys() throws {
        let store = InMemoryCredentialStore()
        try store.storeCredential("v1", for: "k1")
        try store.storeCredential("v2", for: "k2")
        #expect(try store.retrieveCredential(for: "k1") == "v1")
        #expect(try store.retrieveCredential(for: "k2") == "v2")
    }

    // MARK: - KeychainCredentialStore Tests

    #if canImport(Security)
        @Test
        func keychainStoreRoundTrip() throws {
            let store = KeychainCredentialStore(service: "test-round-trip")
            defer { try? store.deleteCredential(for: "test-key") }
            try store.storeCredential("supersecret", for: "test-key")
            let retrieved = try store.retrieveCredential(for: "test-key")
            #expect(retrieved == "supersecret")
        }

        @Test
        func keychainStoreReturnsNilForMissingKey() throws {
            let store = KeychainCredentialStore(service: "test-missing")
            defer { try? store.deleteCredential(for: "ghost-key") }
            let retrieved = try store.retrieveCredential(for: "ghost-key")
            #expect(retrieved == nil)
        }

        @Test
        func keychainStoreOverwriteReplacesValue() throws {
            let store = KeychainCredentialStore(service: "test-overwrite")
            defer { try? store.deleteCredential(for: "overwrite-key") }
            try store.storeCredential("first", for: "overwrite-key")
            try store.storeCredential("second", for: "overwrite-key")
            let retrieved = try store.retrieveCredential(for: "overwrite-key")
            #expect(retrieved == "second")
        }

        @Test
        func keychainStoreDeleteRemovesValue() throws {
            let store = KeychainCredentialStore(service: "test-delete")
            try store.storeCredential("delete-me", for: "delete-key")
            try store.deleteCredential(for: "delete-key")
            let retrieved = try store.retrieveCredential(for: "delete-key")
            #expect(retrieved == nil)
        }
    #endif

    @Test
    func inMemoryStoreHandlesConcurrentAccess() async throws {
        let store = InMemoryCredentialStore()
        try await withThrowingTaskGroup(of: Void.self) { group in
            for idx in 0 ..< 100 {
                group.addTask {
                    let key = "key-\(idx % 10)"
                    try store.storeCredential("val-\(idx)", for: key)
                    _ = try store.retrieveCredential(for: key)
                }
            }
            try await group.waitForAll()
        }
        for bucket in 0 ..< 10 {
            #expect(try store.retrieveCredential(for: "key-\(bucket)") != nil)
        }
    }
}
