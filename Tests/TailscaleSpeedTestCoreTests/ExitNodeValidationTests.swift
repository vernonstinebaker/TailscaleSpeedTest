import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Test
func validateValidNodePasses() throws {
    let validator = ExitNodeValidation()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "valid-node"),
        displayName: "My Exit",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try validator.validateNodeFields(node)
}

@Test
func validateEmptyDisplayNameThrows() {
    let validator = ExitNodeValidation()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    #expect(throws: ExitNodeValidationError.emptyDisplayName) {
        try validator.validateNodeFields(node)
    }
}

@Test
func validateWhitespaceOnlyDisplayNameThrows() {
    let validator = ExitNodeValidation()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "   ",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    #expect(throws: ExitNodeValidationError.emptyDisplayName) {
        try validator.validateNodeFields(node)
    }
}

@Test
func validateEmptyIdentifierThrows() {
    let validator = ExitNodeValidation()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: ""),
        displayName: "My Node",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    #expect(throws: ExitNodeValidationError.emptyIdentifier) {
        try validator.validateNodeFields(node)
    }
}

@Test
func validateValidTailscaleIP() {
    let validator = ExitNodeValidation()
    #expect(validator.isValidTailscaleIP("100.64.0.1"))
    #expect(validator.isValidTailscaleIP("100.87.74.78"))
    #expect(validator.isValidTailscaleIP("10.0.0.1"))
}

@Test
func validateInvalidIPRejected() {
    let validator = ExitNodeValidation()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Bad IP",
        tailscaleIP: "not-an-ip",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    #expect(throws: ExitNodeValidationError.invalidIP("not-an-ip")) {
        try validator.validateNodeFields(node)
    }
}

@Test
func validateValidIPv6Passes() throws {
    let validator = ExitNodeValidation()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "IPv6 Node",
        tailscaleIP: "fd7a:115c:a1e0:ac82:4843:ca90:697d:c36e",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try validator.validateNodeFields(node)
}

@Test
func validateIPv6RejectedWhenMalformed() {
    let validator = ExitNodeValidation()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Bad IPv6",
        tailscaleIP: "not:an:ipv6",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    #expect(throws: ExitNodeValidationError.invalidIP("not:an:ipv6")) {
        try validator.validateNodeFields(node)
    }
}

@Test
func validateNilIPPasses() throws {
    let validator = ExitNodeValidation()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "No IP",
        tailscaleIP: nil,
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try validator.validateNodeFields(node)
}

@Test
func validateForSaveRejectsDuplicate() async throws {
    let validator = ExitNodeValidation()
    let repo = InMemoryExitNodeRepository()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Original",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(node)

    let duplicate = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Duplicate",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    await #expect(throws: ExitNodeValidationError.duplicateIdentifier) {
        try await validator.validateForSave(duplicate, in: repo)
    }
}

@Test
func validateForUpdateAcceptsExistingNode() async throws {
    let validator = ExitNodeValidation()
    let repo = InMemoryExitNodeRepository()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Original",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await repo.saveNode(node)

    let updated = ExitNode(
        id: ExitNodeIdentifier(rawValue: "n1"),
        displayName: "Updated Name",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 200)
    )
    try await validator.validateForUpdate(updated, in: repo)
}

@Test
func validateForSavePassesWithNewNode() async throws {
    let validator = ExitNodeValidation()
    let repo = InMemoryExitNodeRepository()
    let node = ExitNode(
        id: ExitNodeIdentifier(rawValue: "new-node"),
        displayName: "Brand New",
        source: .manual,
        createdAt: Date(timeIntervalSince1970: 100),
        updatedAt: Date(timeIntervalSince1970: 100)
    )
    try await validator.validateForSave(node, in: repo)
}

@Test(arguments: ["999.999.999.999", "100.300.0.1", "256.0.0.1", "100.64.0.1 ", "fd7a:zzzz::1", "fd7a:"])
func validateRejectsOutOfRangeOrMalformedAddresses(address: String) {
    let validator = ExitNodeValidation()
    #expect(!validator.isValidTailscaleIP(address))
}

@Test(arguments: ["100.64.0.1", "100.127.255.254", "192.0.2.10", "fd7a:115c:a1e0::1", "2001:db8::1"])
func validateAcceptsValidIPv4AndIPv6Addresses(address: String) {
    let validator = ExitNodeValidation()
    #expect(validator.isValidTailscaleIP(address))
}
