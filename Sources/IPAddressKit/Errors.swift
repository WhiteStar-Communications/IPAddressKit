import Foundation

public enum IPAddressError: Error, Equatable {
    case invalidFormat(String)
    case valueOutOfRange(String)
    case invalidPrefix(String)
    case hostBitsSet(String)
}
