import Foundation
import IOKit.hid

enum HIDTransportError: LocalizedError {
    case deviceNotFound
    case couldNotOpen(Int32)
    case reportFailed(Int32)

    var errorDescription: String? {
        switch self {
        case .deviceNotFound:
            return "Cynosa Chroma (USB 1532:022A) was not found. Connect it and try again."
        case .couldNotOpen(let code):
            return "Could not open the keyboard's HID interface (error \(code))."
        case .reportFailed(let code):
            return "macOS could not send a lighting command (error \(code))."
        }
    }
}

/// Finds the Cynosa's vendor HID collection without taking over its normal keyboard input.
final class RazerHIDTransport: FeatureReportTransport {
    private let manager: IOHIDManager
    private let device: IOHIDDevice

    init() throws {
        manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let match: [String: Any] = [
            kIOHIDVendorIDKey as String: 0x1532,
            kIOHIDProductIDKey as String: 0x022A
        ]
        IOHIDManagerSetDeviceMatching(manager, match as CFDictionary)
        let openResult = IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        guard openResult == kIOReturnSuccess else {
            throw HIDTransportError.couldNotOpen(openResult)
        }

        let devices = (IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice>) ?? []
        guard let device = devices.first else {
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
            throw HIDTransportError.deviceNotFound
        }
        let deviceOpenResult = IOHIDDeviceOpen(device, IOOptionBits(kIOHIDOptionsTypeNone))
        guard deviceOpenResult == kIOReturnSuccess else {
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
            throw HIDTransportError.couldNotOpen(deviceOpenResult)
        }
        self.device = device
    }

    func send(_ report: [UInt8]) throws {
        guard report.count == RazerProtocol.reportLength else { return }
        let result = report.withUnsafeBufferPointer { buffer in
            IOHIDDeviceSetReport(device, kIOHIDReportTypeFeature, 0,
                                 buffer.baseAddress!, report.count)
        }
        guard result == kIOReturnSuccess else {
            throw HIDTransportError.reportFailed(result)
        }
    }

    deinit {
        IOHIDDeviceClose(device, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
    }
}
