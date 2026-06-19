import Foundation

public struct IPv6Network: Hashable, CustomStringConvertible {
    let network: UInt128
    public let prefix: Int

    init(network: UInt128, prefix: Int) {
        precondition(0...128 ~= prefix, "IPv6 prefix must be 0...128, got \(prefix)")
        let mask = ipv6PrefixToMask(prefix)
        self.network = network & mask
        self.prefix = prefix
    }

    public init(high: UInt64, low: UInt64, prefix: Int) {
        self.init(network: UInt128(high: high, low: low), prefix: prefix)
    }

    /// Creates a network from CIDR notation like "2001:db8::/32". Throws if host bits are set.
    public init(string: String) throws {
        let parsed = try ipv6ParseCIDR(string)
        self.network = parsed.network
        self.prefix = parsed.prefix
    }

    var mask: UInt128 { ipv6PrefixToMask(prefix) }

    public var networkAddress: IPv6Address { IPv6Address(value: network) }

    /// Last address in the network (the largest address whose bits in the host portion are all 1).
    public var lastAddress: IPv6Address {
        IPv6Address(value: network | ~mask)
    }

    public func contains(ipaddress address: IPv6Address) -> Bool {
        (address.storage & mask) == network
    }

    public func contains(network other: IPv6Network) -> Bool {
        guard other.prefix >= self.prefix else { return false }
        return (other.network & mask) == self.network
    }

    public var description: String { "\(ipv6ValueToString(network))/\(prefix)" }
}
