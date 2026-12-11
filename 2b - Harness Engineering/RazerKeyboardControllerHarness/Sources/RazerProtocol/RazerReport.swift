public enum RazerConstants {
    public static let vendorID = 0x1532
    public static let cynosaChromaProductID = 0x022A
    public static let reportLength = 90
    public static let transactionID: UInt8 = 0x3F
    public static let reportIndex: UInt16 = 0x01
    public static let varStore: UInt8 = 0x01
    public static let backlightLED: UInt8 = 0x05

    public static let knownProducts: [Int: String] = [
        0x022A: "Razer Cynosa Chroma",
        0x022C: "Razer Cynosa Chroma Pro",
        0x023F: "Razer Cynosa Lite",
        0x025E: "Razer Cynosa V2",
    ]

    public static func productName(_ productID: Int) -> String {
        if let name = knownProducts[productID] { return name }
        let s = String(productID, radix: 16, uppercase: true)
        return "Razer device 0x" + String(repeating: "0", count: max(0, 4 - s.count)) + s
    }
}

public enum ResponseStatus: UInt8, Sendable {
    case new = 0x00, busy = 0x01, success = 0x02, failure = 0x03, timeout = 0x04, notSupported = 0x05

    /// openrazer treats busy and success as acceptable.
    public var isOK: Bool { self == .busy || self == .success }
}

/// The 90-byte Razer feature report (openrazer `struct razer_report`).
public struct RazerReport: Equatable, Sendable {
    public static let argumentsLength = 80

    public var status: UInt8
    public var transactionID: UInt8
    public var remainingPackets: UInt16
    public var protocolType: UInt8
    public var dataSize: UInt8
    public var commandClass: UInt8
    public var commandID: UInt8
    /// Always exactly 80 bytes (zero-padded).
    public private(set) var arguments: [UInt8]

    public init(status: UInt8 = 0, transactionID: UInt8, remainingPackets: UInt16 = 0,
                protocolType: UInt8 = 0, dataSize: UInt8, commandClass: UInt8,
                commandID: UInt8, arguments: [UInt8]) {
        precondition(arguments.count <= Self.argumentsLength, "too many arguments")
        self.status = status
        self.transactionID = transactionID
        self.remainingPackets = remainingPackets
        self.protocolType = protocolType
        self.dataSize = dataSize
        self.commandClass = commandClass
        self.commandID = commandID
        self.arguments = arguments + [UInt8](repeating: 0, count: Self.argumentsLength - arguments.count)
    }

    public init?(parsing bytes: [UInt8]) {
        guard bytes.count == RazerConstants.reportLength else { return nil }
        self.init(status: bytes[0], transactionID: bytes[1],
                  remainingPackets: UInt16(bytes[2]) << 8 | UInt16(bytes[3]),
                  protocolType: bytes[4], dataSize: bytes[5], commandClass: bytes[6],
                  commandID: bytes[7], arguments: Array(bytes[8..<88]))
    }

    /// XOR of bytes 2...87 (openrazer `razer_calculate_crc`).
    public static func crc(_ frame: [UInt8]) -> UInt8 {
        precondition(frame.count == RazerConstants.reportLength)
        return frame[2..<88].reduce(0, ^)
    }

    public var bytes: [UInt8] {
        var f = [UInt8](repeating: 0, count: RazerConstants.reportLength)
        f[0] = status
        f[1] = transactionID
        f[2] = UInt8(remainingPackets >> 8)
        f[3] = UInt8(remainingPackets & 0xFF)
        f[4] = protocolType
        f[5] = dataSize
        f[6] = commandClass
        f[7] = commandID
        f.replaceSubrange(8..<88, with: arguments)
        f[88] = Self.crc(f)
        return f
    }

    public var responseStatus: ResponseStatus? { ResponseStatus(rawValue: status) }
}
