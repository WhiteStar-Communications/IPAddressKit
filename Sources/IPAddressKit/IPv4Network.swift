import Foundation

public struct IPv4Network: Hashable, CustomStringConvertible {
    public let network: UInt32
    public let prefix: Int

    /// Creates a network from a raw 32-bit value and prefix length. Host bits in `network` are masked off.
    public init(network: UInt32, prefix: Int) {
        precondition(0...32 ~= prefix, "IPv4 prefix must be 0...32, got \(prefix)")
        let mask = ipv4PrefixToMask(prefix)
        self.network = network & mask
        self.prefix = prefix
    }

    /// Creates a network from CIDR notation like "10.0.0.0/8". Throws if host bits are set.
    public init(string: String) throws {
        let parsed = try ipv4ParseCIDR(string)
        self.network = parsed.network
        self.prefix = parsed.prefix
    }

    public var mask: UInt32 { ipv4PrefixToMask(prefix) }

    public var networkAddress: IPv4Address { IPv4Address(value: network) }

    public var broadcastAddress: IPv4Address {
        IPv4Address(value: network | ~mask)
    }

    /// Total number of addresses in this network, including network and broadcast.
    public var addressCount: UInt64 {
        UInt64(1) << UInt64(32 - prefix)
    }

    public func contains(ipaddress address: IPv4Address) -> Bool {
        (address.value & mask) == network
    }

    public func contains(network other: IPv4Network) -> Bool {
        guard other.prefix >= self.prefix else { return false }
        return (other.network & mask) == self.network
    }

    public var description: String { "\(ipv4IntToString(network))/\(prefix)" }
}
