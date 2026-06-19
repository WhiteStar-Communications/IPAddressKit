import Testing
@testable import IPAddressKit

@Suite("IPv4Address")
struct IPv4AddressTests {
    @Test func parsesDotDecimal() throws {
        let addr = try IPv4Address(string: "192.168.1.10")
        #expect(addr.value == 0xC0A8_010A)
        #expect(addr.description == "192.168.1.10")
    }

    @Test func parsesZeroAndMax() throws {
        #expect(try IPv4Address(string: "0.0.0.0").value == 0)
        #expect(try IPv4Address(string: "255.255.255.255").value == UInt32.max)
    }

    @Test func rejectsBadOctets() {
        #expect(throws: IPAddressError.self) { _ = try IPv4Address(string: "1.2.3") }
        #expect(throws: IPAddressError.self) { _ = try IPv4Address(string: "1.2.3.256") }
        #expect(throws: IPAddressError.self) { _ = try IPv4Address(string: "1.2.3.a") }
        #expect(throws: IPAddressError.self) { _ = try IPv4Address(string: "1.2.3.01") }
    }

    @Test func classifiesAddresses() throws {
        #expect(try IPv4Address(string: "127.0.0.1").isLoopback)
        #expect(try IPv4Address(string: "10.1.2.3").isPrivate)
        #expect(try IPv4Address(string: "172.16.0.1").isPrivate)
        #expect(try IPv4Address(string: "192.168.5.5").isPrivate)
        #expect(try IPv4Address(string: "224.0.0.1").isMulticast)
        #expect(try IPv4Address(string: "169.254.1.1").isLinkLocal)
        #expect(try IPv4Address(string: "0.0.0.0").isUnspecified)
        #expect(try !IPv4Address(string: "8.8.8.8").isPrivate)
    }

    @Test func derivesNetwork() throws {
        let addr = try IPv4Address(string: "192.168.1.10")
        let net = addr.network(withPrefix: 24)
        #expect(net?.description == "192.168.1.0/24")
    }
}

@Suite("IPv4Network")
struct IPv4NetworkTests {
    @Test func parsesCIDR() throws {
        let net = try IPv4Network(string: "10.0.0.0/8")
        #expect(net.network == 0x0A00_0000)
        #expect(net.prefix == 8)
        #expect(net.description == "10.0.0.0/8")
    }

    @Test func rejectsHostBits() {
        #expect(throws: IPAddressError.self) { _ = try IPv4Network(string: "10.0.0.1/8") }
    }

    @Test func computesMaskAndBroadcast() throws {
        let net = try IPv4Network(string: "192.168.1.0/24")
        #expect(net.mask == 0xFFFF_FF00)
        #expect(net.broadcastAddress.description == "192.168.1.255")
        #expect(net.addressCount == 256)
    }

    @Test func containsAddress() throws {
        let net = try IPv4Network(string: "10.0.0.0/8")
        #expect(net.contains(ipaddress: try IPv4Address(string: "10.255.255.255")))
        #expect(!net.contains(ipaddress: try IPv4Address(string: "11.0.0.1")))
    }

    @Test func containsSubnetwork() throws {
        let outer = try IPv4Network(string: "10.0.0.0/8")
        let inner = try IPv4Network(string: "10.1.0.0/16")
        #expect(outer.contains(network: inner))
        #expect(!inner.contains(network: outer))
    }
}
