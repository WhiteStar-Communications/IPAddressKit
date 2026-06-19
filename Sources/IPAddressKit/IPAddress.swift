import Foundation

public enum IPAddress: Hashable, CustomStringConvertible {
    case v4(IPv4Address)
    case v6(IPv6Address)

    /// Parses either an IPv4 or IPv6 address. IPv6 is attempted first when the string contains ":".
    public init(string: String) throws {
        if string.contains(":") {
            self = .v6(try IPv6Address(string: string))
        } else {
            self = .v4(try IPv4Address(string: string))
        }
    }

    public var description: String {
        switch self {
        case .v4(let a): return a.description
        case .v6(let a): return a.description
        }
    }

    public var isLoopback: Bool {
        switch self {
        case .v4(let a): return a.isLoopback
        case .v6(let a): return a.isLoopback
        }
    }

    public var isPrivate: Bool {
        switch self {
        case .v4(let a): return a.isPrivate
        case .v6(let a): return a.isPrivate
        }
    }

    public var isMulticast: Bool {
        switch self {
        case .v4(let a): return a.isMulticast
        case .v6(let a): return a.isMulticast
        }
    }

    public var isLinkLocal: Bool {
        switch self {
        case .v4(let a): return a.isLinkLocal
        case .v6(let a): return a.isLinkLocal
        }
    }

    public var isUnspecified: Bool {
        switch self {
        case .v4(let a): return a.isUnspecified
        case .v6(let a): return a.isUnspecified
        }
    }
}
