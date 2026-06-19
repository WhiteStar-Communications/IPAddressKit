import Foundation

public struct IPv4Address: Hashable, CustomStringConvertible {
    public let value: UInt32

    public init(value: UInt32) {
        self.value = value
    }

    public init(string: String) throws {
        self.value = try ipv4StringToInt(string)
    }

    public init(octets: (UInt8, UInt8, UInt8, UInt8)) {
        self.value = (UInt32(octets.0) << 24)
            | (UInt32(octets.1) << 16)
            | (UInt32(octets.2) << 8)
            | UInt32(octets.3)
    }

    public var octets: (UInt8, UInt8, UInt8, UInt8) {
        (
            UInt8((value >> 24) & 0xFF),
            UInt8((value >> 16) & 0xFF),
            UInt8((value >> 8) & 0xFF),
            UInt8(value & 0xFF)
        )
    }

    public var description: String { ipv4IntToString(value) }

    /// Returns true for 127.0.0.0/8.
    public var isLoopback: Bool {
        IPv4Network(network: 0x7F00_0000, prefix: 8).contains(ipaddress: self)
    }

    /// Returns true for the IETF-reserved private address ranges.
    public var isPrivate: Bool {
        // 10.0.0.0/8
        IPv4Network(network: 0x0A00_0000, prefix: 8).contains(ipaddress: self) ||
        // 172.16.0.0/12
        IPv4Network(network: 0xAC10_0000, prefix: 12).contains(ipaddress: self) ||
        // 192.168.0.0/16
        IPv4Network(network: 0xC0A8_0000, prefix: 16).contains(ipaddress: self)
    }

    /// Returns true for 224.0.0.0/4.
    public var isMulticast: Bool {
        IPv4Network(network: 0xE000_0000, prefix: 4).contains(ipaddress: self)
    }

    /// Returns true for 169.254.0.0/16.
    public var isLinkLocal: Bool {
        IPv4Network(network: 0xA9FE_0000, prefix: 16).contains(ipaddress: self)
    }

    /// Returns true for 0.0.0.0.
    public var isUnspecified: Bool {
        value == 0
    }

    /// Returns the network containing this address with the given prefix length, with host bits cleared.
    public func network(withPrefix prefix: Int) -> IPv4Network? {
        guard 0...32 ~= prefix else { return nil }
        let masked = value & ipv4PrefixToMask(prefix)
        return IPv4Network(network: masked, prefix: prefix)
    }
}
