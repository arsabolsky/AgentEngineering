import Foundation
import IOKit
import IOKit.hid
import RazerProtocol

/// Feature reports through IOHIDManager. macOS sets wIndex to the HID interface that owns the device.
public final class HIDTransport: Transport {
    public let name = "hid"
    private let vendorID: Int
    private let productID: Int
    private let preferredInterface: Int
    private var manager: IOHIDManager?
    private var device: IOHIDDevice?

    public init(vendorID: Int = RazerConstants.vendorID,
                productID: Int = RazerConstants.cynosaChromaProductID,
                preferredInterface: Int = Int(RazerConstants.reportIndex)) {
        self.vendorID = vendorID
        self.productID = productID
        self.preferredInterface = preferredInterface
    }

    deinit {
        if let device { IOHIDDeviceClose(device, IOOptionBits(kIOHIDOptionsTypeNone)) }
    }

    static func maxFeatureReportSize(_ d: IOHIDDevice) -> Int {
        (IOHIDDeviceGetProperty(d, kIOHIDMaxFeatureReportSizeKey as CFString) as? NSNumber)?.intValue ?? 0
    }

    static func interfaceNumber(_ d: IOHIDDevice) -> Int? {
        let service = IOHIDDeviceGetService(d)
        guard service != 0 else { return nil }
        let value = IORegistryEntrySearchCFProperty(
            service, kIOServicePlane, "bInterfaceNumber" as CFString, kCFAllocatorDefault,
            IOOptionBits(kIORegistryIterateRecursively | kIORegistryIterateParents))
        return (value as? NSNumber)?.intValue
    }

    private func open() throws -> IOHIDDevice {
        if let device { return device }
        let mgr = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matching: [String: Any] = [kIOHIDVendorIDKey: vendorID, kIOHIDProductIDKey: productID]
        IOHIDManagerSetDeviceMatching(mgr, matching as CFDictionary)
        let all = (IOHIDManagerCopyDevices(mgr) as? Set<IOHIDDevice>) ?? []
        let candidates = all
            .filter { Self.maxFeatureReportSize($0) >= RazerConstants.reportLength }
            .sorted { a, b in
                let pa = Self.interfaceNumber(a) == preferredInterface
                let pb = Self.interfaceNumber(b) == preferredInterface
                return pa && !pb
            }
        guard let chosen = candidates.first else { throw RazerError.deviceNotFound }
        let kr = IOHIDDeviceOpen(chosen, IOOptionBits(kIOHIDOptionsTypeNone))
        guard kr == 0 else { throw RazerError.from(ioReturn: kr) }
        manager = mgr
        device = chosen
        return chosen
    }

    public func sendFeatureReport(_ bytes: [UInt8]) throws {
        guard bytes.count == RazerConstants.reportLength else {
            throw RazerError.ioFailure(Int32(bitPattern: 0xE00002C2)) // kIOReturnBadArgument
        }
        let dev = try open()
        // Report ID 0: pass the 90 payload bytes with no leading ID byte.
        let kr = bytes.withUnsafeBufferPointer { buf in
            IOHIDDeviceSetReport(dev, kIOHIDReportTypeFeature, 0, buf.baseAddress!, buf.count)
        }
        guard kr == 0 else { throw RazerError.from(ioReturn: kr) }
    }

    public func receiveFeatureReport() throws -> [UInt8] {
        let dev = try open()
        var buffer = [UInt8](repeating: 0, count: RazerConstants.reportLength)
        var length = CFIndex(buffer.count)
        let kr = buffer.withUnsafeMutableBufferPointer { buf in
            IOHIDDeviceGetReport(dev, kIOHIDReportTypeFeature, 0, buf.baseAddress!, &length)
        }
        guard kr == 0 else { throw RazerError.from(ioReturn: kr) }
        return Array(buffer.prefix(length))
    }
}
