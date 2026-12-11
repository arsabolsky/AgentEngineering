import Foundation

/// Builds the 90-byte feature reports used by the Cynosa Chroma (USB 1532:022A).
enum RazerProtocol {
    static let reportLength = 90
    static let transactionID: UInt8 = 0x3F

    static func setSoftwareMode() -> [UInt8] {
        report(commandClass: 0x00, commandID: 0x04, arguments: [0x03, 0x00])
    }

    static func setBrightness(_ percent: Int) -> [UInt8] {
        let value = UInt8((max(0, min(100, percent)) * 255 + 50) / 100)
        return report(commandClass: 0x0F, commandID: 0x04, arguments: [0x01, 0x00, value])
    }

    static func setStaticColor(red: UInt8, green: UInt8, blue: UInt8) -> [UInt8] {
        // Extended effects: varstore, backlight LED, static effect ID, RGB.
        report(commandClass: 0x0F, commandID: 0x02,
               arguments: [0x01, 0x00, 0x01, red, green, blue])
    }

    private static func report(commandClass: UInt8, commandID: UInt8, arguments: [UInt8]) -> [UInt8] {
        precondition(arguments.count <= 80)
        var bytes = [UInt8](repeating: 0, count: reportLength)
        bytes[1] = transactionID
        bytes[5] = UInt8(arguments.count)
        bytes[6] = commandClass
        bytes[7] = commandID
        for (index, value) in arguments.enumerated() {
            bytes[8 + index] = value
        }
        // Razer's report checksum is the XOR of bytes 2 through 87.
        bytes[88] = bytes[2..<88].reduce(0, ^)
        return bytes
    }
}

protocol FeatureReportTransport {
    func send(_ report: [UInt8]) throws
}

struct RazerController {
    let transport: FeatureReportTransport

    func applyPink(brightness: Int) throws {
        try transport.send(RazerProtocol.setSoftwareMode())
        try transport.send(RazerProtocol.setBrightness(brightness))
        // Razer's pink preset: #FF69B4.
        try transport.send(RazerProtocol.setStaticColor(red: 0xFF, green: 0x69, blue: 0xB4))
    }
}
