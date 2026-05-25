import Foundation
@testable import TailscaleSpeedTestCore
import Testing

@Test
func decodeDevicesResponseFromFixture() throws {
    let json = """
    {
      "devices": [
        {
          "addresses": ["100.87.74.78", "fd7a:115c:a1e0:ac82:4843:ca90:697d:c36e"],
          "id": "92960230385",
          "nodeId": "n292kg92CNTRL",
          "name": "pangolin.tailfe8c.ts.net",
          "hostname": "pangolin",
          "user": "amelie@example.com",
          "tags": ["tag:exit-node"],
          "os": "linux",
          "created": "2022-12-01T05:23:30Z",
          "lastSeen": "2022-12-01T05:23:30Z",
          "advertisedRoutes": ["0.0.0.0/0", "::/0", "10.0.0.0/16"],
          "enabledRoutes": ["0.0.0.0/0", "::/0"],
          "isExternal": false,
          "authorized": true,
          "keyExpiryDisabled": false,
          "clientVersion": "v1.36.0",
          "updateAvailable": false
        },
        {
          "addresses": ["100.64.0.1"],
          "id": "12345",
          "nodeId": "n12345abcDE",
          "name": "server.beta.ts.net",
          "hostname": "server",
          "user": "bob@example.com",
          "tags": ["tag:ci"],
          "os": "linux",
          "created": "2022-11-15T10:00:00Z",
          "advertisedRoutes": ["192.168.1.0/24"],
          "enabledRoutes": [],
          "isExternal": false,
          "authorized": true
        }
      ]
    }
    """
    let data = try #require(json.data(using: .utf8))
    let response = try JSONDecoder().decode(TailscaleDevicesResponse.self, from: data)
    #expect(response.devices.count == 2)

    let first = response.devices[0]
    #expect(first.nodeId == "n292kg92CNTRL")
    #expect(first.id == "92960230385")
    #expect(first.name == "pangolin.tailfe8c.ts.net")
    #expect(first.hostname == "pangolin")
    #expect(first.user == "amelie@example.com")
    #expect(first.addresses == ["100.87.74.78", "fd7a:115c:a1e0:ac82:4843:ca90:697d:c36e"])
    #expect(first.tags == ["tag:exit-node"])
    #expect(first.os == "linux")
    #expect(first.advertisedRoutes == ["0.0.0.0/0", "::/0", "10.0.0.0/16"])
    #expect(first.enabledRoutes == ["0.0.0.0/0", "::/0"])
    #expect(first.isExternal == false)
    #expect(first.authorized == true)

    let second = response.devices[1]
    #expect(second.nodeId == "n12345abcDE")
    #expect(second.tags == ["tag:ci"])
}

@Test
func decodeEmptyDevicesResponse() throws {
    let json = #"{"devices": []}"#
    let data = try #require(json.data(using: .utf8))
    let response = try JSONDecoder().decode(TailscaleDevicesResponse.self, from: data)
    #expect(response.devices.isEmpty)
}

@Test
func decodeDeviceWithMinimalFields() throws {
    let json = """
    {
      "devices": [
        {
          "id": "minimal-id",
          "nodeId": "nMinimal01"
        }
      ]
    }
    """
    let data = try #require(json.data(using: .utf8))
    let response = try JSONDecoder().decode(TailscaleDevicesResponse.self, from: data)
    #expect(response.devices.count == 1)
    let device = response.devices[0]
    #expect(device.id == "minimal-id")
    #expect(device.nodeId == "nMinimal01")
    #expect(device.name == nil)
    #expect(device.hostname == nil)
    #expect(device.addresses == nil)
    #expect(device.tags == nil)
    #expect(device.os == nil)
}

@Test
func deviceDTOCodableRoundTrip() throws {
    let device = TailscaleDeviceDTO(
        id: "123",
        nodeId: "nTest01",
        name: "test.ts.net",
        hostname: "test",
        addresses: ["100.64.0.1"],
        tags: ["tag:exit-node"],
        os: "linux",
        user: "user@test.com",
        advertisedRoutes: ["0.0.0.0/0"],
        enabledRoutes: ["0.0.0.0/0"],
        isExternal: false,
        authorized: true,
        lastSeen: "2022-12-01T05:23:30Z",
        created: "2022-11-01T00:00:00Z"
    )
    let data = try JSONEncoder().encode(device)
    let decoded = try JSONDecoder().decode(TailscaleDeviceDTO.self, from: data)
    #expect(decoded.id == device.id)
    #expect(decoded.nodeId == device.nodeId)
    #expect(decoded.name == device.name)
    #expect(decoded.tags == device.tags)
}
