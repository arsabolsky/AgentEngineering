public enum RazerError: Error, Equatable, CustomStringConvertible {
    case deviceNotFound
    case permissionDenied
    case notPrivileged
    case exclusiveAccess
    case ioFailure(Int32)
    case badResponse(UInt8)
    case echoMismatch
    case invalidResponseLength(Int)
    case noUsableInterface(interfaces: Int)

    static let kIOReturnBadArgument = Int32(bitPattern: 0xE00002C2)
    static let kIOReturnUnderrun = Int32(bitPattern: 0xE00002E7)

    /// Maps IOKit `IOReturn` codes to errors.
    public static func from(ioReturn code: Int32) -> RazerError {
        switch UInt32(bitPattern: code) {
        case 0xE00002C0: return .deviceNotFound      // kIOReturnNoDevice
        case 0xE00002E2: return .permissionDenied    // kIOReturnNotPermitted (TCC)
        case 0xE00002C1: return .notPrivileged       // kIOReturnNotPrivileged
        case 0xE00002C5: return .exclusiveAccess     // kIOReturnExclusiveAccess
        default: return .ioFailure(code)
        }
    }

    public var description: String {
        switch self {
        case .deviceNotFound:
            return "Razer Cynosa Chroma (USB 1532:022A) not found. Is it plugged in?"
        case .permissionDenied:
            return "macOS denied access to the keyboard. Grant Input Monitoring to your terminal in System Settings > Privacy & Security, then retry."
        case .notPrivileged:
            return "Not privileged to talk to the keyboard (kIOReturnNotPrivileged)."
        case .exclusiveAccess:
            return "Another app (e.g. Razer Synapse) has exclusive access to the keyboard. Quit it and retry."
        case .ioFailure(let code):
            return "USB I/O failed with IOReturn 0x" + String(UInt32(bitPattern: code), radix: 16, uppercase: true)
        case .badResponse(let status):
            let meaning = responseStatusName(status) ?? "unknown status"
            return "Keyboard rejected the command: \(meaning) (status 0x" + String(status, radix: 16, uppercase: true) + ")"
        case .echoMismatch:
            return "Keyboard reply did not match the command sent."
        case .invalidResponseLength(let n):
            return "Keyboard reply had \(n) bytes, expected 90."
        case .noUsableInterface(let n):
            return "Found the Razer Cynosa Chroma (\(n) HID interface(s)) but none exposes a 90-byte feature report. Try --transport usb."
        }
    }
}

private func responseStatusName(_ status: UInt8) -> String? {
    switch status {
    case 0x00: return "new"
    case 0x01: return "busy"
    case 0x02: return "success"
    case 0x03: return "failure"
    case 0x04: return "timeout"
    case 0x05: return "not supported"
    default: return nil
    }
}
