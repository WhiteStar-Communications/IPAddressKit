import Foundation

public struct IPv6Address: Hashable, CustomStringConvertible {
    /// Internal 128-bit value. The high 64 bits hold the leading groups, the low 64 bits hold the trailing groups.
    let storage: UInt128

    public init(string: String) throws {
        self.storage = try ipv6StringToValue(string)
    }

    public init(high: UInt64, low: UInt64) {
        self.storage = UInt128(high: high, low: low)
    }

    public init(bytes: [UInt8]) {
        precondition(bytes.count == 16, "IPv6 address requires 16 bytes")
        self.storage = UInt128(bytes: bytes)
    }

    init(value: UInt128) {
        self.storage = value
    }

    public var high: UInt64 { storage.high }
    public var low: UInt64 { storage.low }
    public var bytes: [UInt8] { storage.bytes }

    public var description: String { ipv6ValueToString(storage) }

    /// Returns true for `::1`.
    public var isLoopback: Bool {
        storage == UInt128(high: 0, low: 1)
    }

    /// Returns true for `::`.
    public var isUnspecified: Bool {
        storage == .zero
    }

    /// Returns true for the unique local address range `fc00::/7`.
    public var isPrivate: Bool {
        IPv6Network(network: UInt128(high: 0xFC00_0000_0000_0000, low: 0), prefix: 7)
            .contains(ipaddress: self)
    }

    /// Returns true for the multicast range `ff00::/8`.
    public var isMulticast: Bool {
        IPv6Network(network: UInt128(high: 0xFF00_0000_0000_0000, low: 0), prefix: 8)
            .contains(ipaddress: self)
    }

    /// Returns true for the link-local range `fe80::/10`.
    public var isLinkLocal: Bool {
        IPv6Network(network: UInt128(high: 0xFE80_0000_0000_0000, low: 0), prefix: 10)
            .contains(ipaddress: self)
    }

    /// Returns true if this address is an IPv4-mapped IPv6 address (`::ffff:a.b.c.d`).
    public var isIPv4Mapped: Bool {
        storage.high == 0 && (storage.low >> 32) == 0x0000_FFFF
    }

    /// If this address is IPv4-mapped, returns the embedded IPv4 address.
    public var mappedIPv4Address: IPv4Address? {
        guard isIPv4Mapped else { return nil }
        return IPv4Address(value: UInt32(storage.low & 0xFFFF_FFFF))
    }

    /// Returns the network containing this address with the given prefix length, with host bits cleared.
    public func network(withPrefix prefix: Int) -> IPv6Network? {
        guard 0...128 ~= prefix else { return nil }
        let masked = storage & ipv6PrefixToMask(prefix)
        return IPv6Network(network: masked, prefix: prefix)
    }
}
