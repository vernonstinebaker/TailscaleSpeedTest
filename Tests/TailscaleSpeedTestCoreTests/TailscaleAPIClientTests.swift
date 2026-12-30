import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Test
func apiClientConfigurationStoresTailnetAndKey() {
    let config = TailscaleAPIConfiguration(tailnet: "example.com", apiKey: "tskey-api-xxxxx")
    #expect(config.tailnet == "example.com")
    #expect(config.apiKey == "tskey-api-xxxxx")
}

@Test
func apiClientBuildsCorrectRequestURL() {
    let config = TailscaleAPIConfiguration(tailnet: "my-tailnet.org", apiKey: "tskey-api-test123")
    let url = config.devicesURL
    #expect(url.absoluteString == "https://api.tailscale.com/api/v2/tailnet/my-tailnet.org/devices")
}

@Test
func stubClientReturnsPresetDevices() async throws {
    let expected = [
        TailscaleDeviceDTO(id: "1", nodeId: "n1", name: "node1.ts.net", hostname: "node1"),
        TailscaleDeviceDTO(id: "2", nodeId: "n2", name: "node2.ts.net", hostname: "node2")
    ]
    let client = StubTailscaleAPIClient(result: .success(expected))
    let devices = try await client.fetchDevices(tailnet: "test.ts.net", apiKey: "tskey-test")
    #expect(devices.count == 2)
    #expect(devices[0].nodeId == "n1")
}

@Test
func stubClientReturnsError() async {
    let client = StubTailscaleAPIClient(result: .failure(TailscaleAPIError.unauthorized))
    do {
        _ = try await client.fetchDevices(tailnet: "test.ts.net", apiKey: "bad-key")
        Issue.record("Expected error")
    } catch {
        #expect((error as? TailscaleAPIError) == .unauthorized)
    }
}

@Test
func stubClientReturnsEmptyList() async throws {
    let client = StubTailscaleAPIClient(result: .success([]))
    let devices = try await client.fetchDevices(tailnet: "test.ts.net", apiKey: "key")
    #expect(devices.isEmpty)
}

@Test
func apiClientConfigurationWithTailnetFormattedAsEmail() {
    let config = TailscaleAPIConfiguration(tailnet: "user@example.com", apiKey: "tskey-test")
    #expect(config.tailnet == "user@example.com")
    #expect(config.devicesURL.absoluteString.contains("user%40example.com") || config.devicesURL.absoluteString
        .contains("user@example.com"))
}

@Test
func apiClientEncodesPathSegmentsSafely() {
    let config = TailscaleAPIConfiguration(tailnet: "my tailnet/evil", apiKey: "tskey-test")
    #expect(config.devicesURL.absoluteString == "https://api.tailscale.com/api/v2/tailnet/my%20tailnet%2Fevil/devices")
}
