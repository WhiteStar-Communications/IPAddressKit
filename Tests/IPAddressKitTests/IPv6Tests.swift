import Testing
@testable import IPAddressKit

@Suite("IPv6Address")
struct IPv6AddressTests {
    @Test func parsesFullForm() throws {
        let addr = try IPv6Address(string: "2001:0db8:0000:0000:0000:0000:0000:0001")
        #expect(addr.description == "2001:db8::1")
    }

    @Test func parsesDoubleColon() throws {
        #expect(try IPv6Address(string: "::").description == "::")
        #expect(try IPv6Address(string: "::1").description == "::1")
        #expect(try IPv6Address(string: "fe80::").description == "fe80::")
        #expect(try IPv6Address(string: "2001:db8::1").description == "2001:db8::1")
    }

    @Test func rejectsDoubleDoubleColon() {
        #expect(throws: IPAddressError.self) {
            _ = try IPv6Address(string: "2001::db8::1")
        }
    }

    @Test func rejectsTooManyGroups() {
        #expect(throws: IPAddressError.self) {
            _ = try IPv6Address(string: "1:2:3:4:5:6:7:8:9")
        }
    }

    @Test func parsesIPv4Mapped() throws {
        let addr = try IPv6Address(string: "::ffff:192.0.2.1")
        #expect(addr.isIPv4Mapped)
        #expect(addr.mappedIPv4Address?.description == "192.0.2.1")
    }

    @Test func canonicalFormatting() throws {
        // RFC 5952: longest zero run is shortened to "::"; leading zeros stripped.
        let addr = try IPv6Address(string: "2001:0db8:0:0:1:0:0:1")
        #expect(addr.description == "2001:db8::1:0:0:1")
    }

    @Test func classifiesAddresses() throws {
        #expect(try IPv6Address(string: "::1").isLoopback)
        #expect(try IPv6Address(string: "::").isUnspecified)
        #expect(try IPv6Address(string: "fe80::1").isLinkLocal)
        #expect(try IPv6Address(string: "ff02::1").isMulticast)
        #expect(try IPv6Address(string: "fc00::1").isPrivate)
        #expect(try IPv6Address(string: "fd12:3456::1").isPrivate)
        #expect(try !IPv6Address(string: "2001:db8::1").isPrivate)
    }

    @Test func acceptsZoneIdentifier() throws {
        let addr = try IPv6Address(string: "fe80::1%en0")
        #expect(addr.isLinkLocal)
    }
}

@Suite("IPv6Network")
struct IPv6NetworkTests {
    @Test func parsesCIDR() throws {
        let net = try IPv6Network(string: "2001:db8::/32")
        #expect(net.prefix == 32)
        #expect(net.description == "2001:db8::/32")
    }

    @Test func rejectsHostBits() {
        #expect(throws: IPAddressError.self) {
            _ = try IPv6Network(string: "2001:db8::1/32")
        }
    }

    @Test func containsAddress() throws {
        let net = try IPv6Network(string: "2001:db8::/32")
        #expect(net.contains(ipaddress: try IPv6Address(string: "2001:db8::1")))
        #expect(net.contains(ipaddress: try IPv6Address(string: "2001:db8:abcd::1")))
        #expect(!net.contains(ipaddress: try IPv6Address(string: "2001:db9::1")))
    }

    @Test func containsSubnetwork() throws {
        let outer = try IPv6Network(string: "2001:db8::/32")
        let inner = try IPv6Network(string: "2001:db8:abcd::/48")
        #expect(outer.contains(network: inner))
        #expect(!inner.contains(network: outer))
    }
}

@Suite("Unified IPAddress / IPNetwork")
struct UnifiedTests {
    @Test func parsesEitherFamily() throws {
        if case .v4(let a) = try IPAddress(string: "10.0.0.1") {
            #expect(a.description == "10.0.0.1")
        } else {
            Issue.record("expected v4")
        }
        if case .v6(let a) = try IPAddress(string: "2001:db8::1") {
            #expect(a.description == "2001:db8::1")
        } else {
            Issue.record("expected v6")
        }
    }

    @Test func networkContainsAddressOfMatchingFamily() throws {
        let net = try IPNetwork(string: "10.0.0.0/8")
        #expect(net.contains(try IPAddress(string: "10.1.2.3")))
        #expect(!net.contains(try IPAddress(string: "2001:db8::1")))
    }
}
