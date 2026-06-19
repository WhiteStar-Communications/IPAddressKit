import Foundation

public enum IPNetwork: Hashable, CustomStringConvertible {
    case v4(IPv4Network)
    case v6(IPv6Network)

    /// Parses either an IPv4 or IPv6 CIDR. IPv6 is attempted first when the address portion contains ":".
    public init(string: String) throws {
        let addressPart = string.split(separator: "/").first.map(String.init) ?? string
        if addressPart.contains(":") {
            self = .v6(try IPv6Network(string: string))
        } else {
            self = .v4(try IPv4Network(string: string))
        }
    }

    public var prefix: Int {
        switch self {
        case .v4(let n): return n.prefix
        case .v6(let n): return n.prefix
        }
    }

    public func contains(_ address: IPAddress) -> Bool {
        switch (self, address) {
        case (.v4(let net), .v4(let addr)):
            return net.contains(ipaddress: addr)
        case (.v6(let net), .v6(let addr)):
            return net.contains(ipaddress: addr)
        default:
            return false
        }
    }

    public var description: String {
        switch self {
        case .v4(let n): return n.description
        case .v6(let n): return n.description
        }
    }
}
