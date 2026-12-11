import Foundation

public struct RGB: Equatable, Hashable, Sendable {
    public var r: UInt8
    public var g: UInt8
    public var b: UInt8

    public init(r: UInt8, g: UInt8, b: UInt8) {
        self.r = r; self.g = g; self.b = b
    }

    /// Hot pink #FF1493, the `razerctl pink` default.
    public static let pink = RGB(r: 255, g: 20, b: 147)

    /// Accepts "#RRGGBB" or "RRGGBB" in either case, with surrounding whitespace ignored.
    public init?(hex: String) {
        var s = Substring(hex.trimmingCharacters(in: .whitespaces))
        if s.hasPrefix("#") { s = s.dropFirst() }
        guard s.count == 6, s.allSatisfy(\.isHexDigit), let v = UInt32(s, radix: 16) else { return nil }
        self.init(r: UInt8((v >> 16) & 0xFF), g: UInt8((v >> 8) & 0xFF), b: UInt8(v & 0xFF))
    }

    public var hexString: String { "#" + [r, g, b].map(hex2).joined() }
}

func hex2(_ v: UInt8) -> String {
    let s = String(v, radix: 16, uppercase: true)
    return s.count == 1 ? "0" + s : s
}

extension Array where Element == UInt8 {
    /// Space-separated uppercase hex, e.g. "00 3F FF".
    public var hexString: String { map(hex2).joined(separator: " ") }
}
