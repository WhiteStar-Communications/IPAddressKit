import Foundation

// MARK: - IPv4 helpers

@inlinable
func ipv4PrefixToMask(_ prefix: Int) -> UInt32 {
    guard prefix > 0 else { return 0 }
    guard prefix < 32 else { return UInt32.max }
    return UInt32.max << (32 - prefix)
}

func ipv4IntToString(_ value: UInt32) -> String {
    let a = (value >> 24) & 0xFF
    let b = (value >> 16) & 0xFF
    let c = (value >> 8) & 0xFF
    let d = value & 0xFF
    return "\(a).\(b).\(c).\(d)"
}

func ipv4StringToInt(_ string: String) throws -> UInt32 {
    let octets = string.split(separator: ".", omittingEmptySubsequences: false)
    guard octets.count == 4 else {
        throw IPAddressError.invalidFormat("IPv4 address requires four octets: \(string)")
    }
    var result: UInt32 = 0
    for octet in octets {
        guard !octet.isEmpty, octet.allSatisfy(\.isASCII), octet.allSatisfy({ $0.isNumber }) else {
            throw IPAddressError.invalidFormat("IPv4 octet is not a decimal number: \(octet)")
        }
        // Disallow leading zeros for unambiguous decimal parsing (e.g. "010" might be octal).
        if octet.count > 1, octet.first == "0" {
            throw IPAddressError.invalidFormat("IPv4 octet has leading zero: \(octet)")
        }
        guard let value = UInt32(octet), value <= 255 else {
            throw IPAddressError.valueOutOfRange("IPv4 octet out of range 0...255: \(octet)")
        }
        result = (result << 8) | value
    }
    return result
}

func ipv4ParseCIDR(_ string: String) throws -> (network: UInt32, prefix: Int) {
    let parts = string.split(separator: "/", omittingEmptySubsequences: false)
    guard parts.count == 2 else {
        throw IPAddressError.invalidFormat("IPv4 network requires CIDR notation a.b.c.d/n: \(string)")
    }
    let address = try ipv4StringToInt(String(parts[0]))
    guard let prefix = Int(parts[1]), 0...32 ~= prefix else {
        throw IPAddressError.invalidPrefix("IPv4 prefix must be 0...32: \(parts[1])")
    }
    let mask = ipv4PrefixToMask(prefix)
    if address & ~mask != 0 {
        throw IPAddressError.hostBitsSet("IPv4 network has host bits set: \(string)")
    }
    return (address, prefix)
}

// MARK: - IPv6 helpers

/// 128-bit unsigned integer split into high/low 64-bit halves.
struct UInt128: Equatable, Hashable, Comparable {
    var high: UInt64
    var low: UInt64

    static let zero = UInt128(high: 0, low: 0)
    static let max = UInt128(high: .max, low: .max)

    init(high: UInt64, low: UInt64) {
        self.high = high
        self.low = low
    }

    init(bytes: [UInt8]) {
        precondition(bytes.count == 16, "UInt128 requires 16 bytes")
        var h: UInt64 = 0
        var l: UInt64 = 0
        for i in 0..<8 {
            h = (h << 8) | UInt64(bytes[i])
            l = (l << 8) | UInt64(bytes[i + 8])
        }
        self.high = h
        self.low = l
    }

    var bytes: [UInt8] {
        var result = [UInt8](repeating: 0, count: 16)
        for i in 0..<8 {
            result[i] = UInt8((high >> (56 - i * 8)) & 0xFF)
            result[i + 8] = UInt8((low >> (56 - i * 8)) & 0xFF)
        }
        return result
    }

    static func < (lhs: UInt128, rhs: UInt128) -> Bool {
        if lhs.high != rhs.high { return lhs.high < rhs.high }
        return lhs.low < rhs.low
    }

    static func & (lhs: UInt128, rhs: UInt128) -> UInt128 {
        UInt128(high: lhs.high & rhs.high, low: lhs.low & rhs.low)
    }

    static func | (lhs: UInt128, rhs: UInt128) -> UInt128 {
        UInt128(high: lhs.high | rhs.high, low: lhs.low | rhs.low)
    }

    static prefix func ~ (value: UInt128) -> UInt128 {
        UInt128(high: ~value.high, low: ~value.low)
    }
}

func ipv6PrefixToMask(_ prefix: Int) -> UInt128 {
    guard prefix > 0 else { return .zero }
    guard prefix < 128 else { return .max }
    if prefix <= 64 {
        let h = UInt64.max << (64 - prefix)
        return UInt128(high: h, low: 0)
    } else {
        let l = UInt64.max << (128 - prefix)
        return UInt128(high: .max, low: l)
    }
}

func ipv6StringToValue(_ string: String) throws -> UInt128 {
    // Reject empty or whitespace input early.
    let raw = string.trimmingCharacters(in: .whitespaces)
    guard !raw.isEmpty else {
        throw IPAddressError.invalidFormat("IPv6 address is empty")
    }
    // Strip an optional zone identifier ("fe80::1%en0") which is not stored in the integer value.
    let address: String
    if let zoneIndex = raw.firstIndex(of: "%") {
        address = String(raw[..<zoneIndex])
    } else {
        address = raw
    }

    // Split on "::" first if present, then on ":" within each side.
    let doubleColonRanges = address.ranges(of: "::")
    if doubleColonRanges.count > 1 {
        throw IPAddressError.invalidFormat("IPv6 address contains more than one '::': \(string)")
    }

    var leftGroups: [String] = []
    var rightGroups: [String] = []
    var hasDoubleColon = false

    if let range = doubleColonRanges.first {
        hasDoubleColon = true
        let leftPart = String(address[..<range.lowerBound])
        let rightPart = String(address[range.upperBound...])
        if !leftPart.isEmpty {
            leftGroups = leftPart.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
        }
        if !rightPart.isEmpty {
            rightGroups = rightPart.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
        }
    } else {
        leftGroups = address.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
    }

    // Handle IPv4-embedded form in the final group (e.g. "::ffff:192.0.2.1").
    if let last = rightGroups.last ?? leftGroups.last, last.contains(".") {
        let v4 = try ipv4StringToInt(last)
        let high16 = UInt16((v4 >> 16) & 0xFFFF)
        let low16 = UInt16(v4 & 0xFFFF)
        let replacement = [String(high16, radix: 16), String(low16, radix: 16)]
        if !rightGroups.isEmpty {
            rightGroups.removeLast()
            rightGroups.append(contentsOf: replacement)
        } else {
            leftGroups.removeLast()
            leftGroups.append(contentsOf: replacement)
        }
    }

    let totalProvided = leftGroups.count + rightGroups.count
    if hasDoubleColon {
        guard totalProvided < 8 else {
            throw IPAddressError.invalidFormat("IPv6 address with '::' must have fewer than 8 groups: \(string)")
        }
    } else {
        guard totalProvided == 8 else {
            throw IPAddressError.invalidFormat("IPv6 address requires 8 groups: \(string)")
        }
    }

    let zerosNeeded = hasDoubleColon ? (8 - totalProvided) : 0
    var groups: [UInt16] = []
    groups.reserveCapacity(8)
    for group in leftGroups {
        groups.append(try parseHexGroup(group))
    }
    groups.append(contentsOf: repeatElement(UInt16(0), count: zerosNeeded))
    for group in rightGroups {
        groups.append(try parseHexGroup(group))
    }

    precondition(groups.count == 8)

    var high: UInt64 = 0
    var low: UInt64 = 0
    for i in 0..<4 {
        high = (high << 16) | UInt64(groups[i])
        low = (low << 16) | UInt64(groups[i + 4])
    }
    return UInt128(high: high, low: low)
}

private func parseHexGroup(_ group: String) throws -> UInt16 {
    guard !group.isEmpty, group.count <= 4 else {
        throw IPAddressError.invalidFormat("IPv6 group must be 1-4 hex digits: '\(group)'")
    }
    guard let value = UInt16(group, radix: 16) else {
        throw IPAddressError.invalidFormat("IPv6 group is not a hex number: '\(group)'")
    }
    return value
}

func ipv6ValueToString(_ value: UInt128) -> String {
    var groups: [UInt16] = []
    groups.reserveCapacity(8)
    for i in (0..<4).reversed() {
        groups.append(UInt16((value.high >> (UInt64(i) * 16)) & 0xFFFF))
    }
    for i in (0..<4).reversed() {
        groups.append(UInt16((value.low >> (UInt64(i) * 16)) & 0xFFFF))
    }

    // RFC 5952: find the longest run of zero groups (length >= 2) and replace with "::".
    var bestStart = -1
    var bestLength = 0
    var currentStart = -1
    var currentLength = 0
    for (i, group) in groups.enumerated() {
        if group == 0 {
            if currentStart == -1 { currentStart = i }
            currentLength += 1
            if currentLength > bestLength {
                bestLength = currentLength
                bestStart = currentStart
            }
        } else {
            currentStart = -1
            currentLength = 0
        }
    }

    if bestLength < 2 {
        bestStart = -1
        bestLength = 0
    }

    var parts: [String] = []
    var i = 0
    while i < 8 {
        if i == bestStart {
            parts.append("")
            if bestStart == 0 { parts.append("") }
            i += bestLength
            if i == 8 { parts.append("") }
        } else {
            parts.append(String(groups[i], radix: 16))
            i += 1
        }
    }
    return parts.joined(separator: ":")
}

func ipv6ParseCIDR(_ string: String) throws -> (network: UInt128, prefix: Int) {
    let parts = string.split(separator: "/", omittingEmptySubsequences: false)
    guard parts.count == 2 else {
        throw IPAddressError.invalidFormat("IPv6 network requires CIDR notation address/n: \(string)")
    }
    let address = try ipv6StringToValue(String(parts[0]))
    guard let prefix = Int(parts[1]), 0...128 ~= prefix else {
        throw IPAddressError.invalidPrefix("IPv6 prefix must be 0...128: \(parts[1])")
    }
    let mask = ipv6PrefixToMask(prefix)
    let masked = address & mask
    if masked != address {
        throw IPAddressError.hostBitsSet("IPv6 network has host bits set: \(string)")
    }
    return (address, prefix)
}

// MARK: - String helpers

private extension StringProtocol {
    func ranges(of literal: String) -> [Range<String.Index>] {
        var results: [Range<String.Index>] = []
        var searchStart = self.startIndex
        while let range = self.range(of: literal, range: searchStart..<self.endIndex) {
            results.append(range)
            searchStart = range.upperBound
        }
        return results
    }
}
