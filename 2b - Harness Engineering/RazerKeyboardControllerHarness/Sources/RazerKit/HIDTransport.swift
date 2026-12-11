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

    /// Picks the HID interface to use: the preferred one if it can carry a 90-byte feature
    /// report, else any that can. Empty list means no device; no big-enough interface is a
    /// distinct error so the user isn't told to plug the keyboard in.
    static func chooseInterface<T>(_ items: [T], featureSize: (T) -> Int,
                                   interfaceNumber: (T) -> Int?, preferred: Int) throws -> T {
        guard !items.isEmpty else { throw RazerError.deviceNotFound }
        let usable = items.filter { featureSize($0) >= RazerConstants.reportLength }
        guard !usable.isEmpty else { throw RazerError.noUsableInterface(interfaces: items.count) }
        return usable.first(where: { interfaceNumber($0) == preferred }) ?? usable[0]
    }

    private func open() throws -> IOHIDDevice {
        if let device { return device }
        let mgr = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matching: [String: Any] = [kIOHIDVendorIDKey: vendorID, kIOHIDProductIDKey: productID]
        IOHIDManagerSetDeviceMatching(mgr, matching as CFDictionary)
        let all = (IOHIDManagerCopyDevices(mgr) as? Set<IOHIDDevice>) ?? []
        let chosen = try Self.chooseInterface(Array(all), featureSize: Self.maxFeatureReportSize,
                                              interfaceNumber: Self.interfaceNumber,
                                              preferred: preferredInterface)
        let kr = IOHIDDeviceOpen(chosen, IOOptionBits(kIOHIDOptionsTypeNone))
        guard kr == 0 else { throw RazerError.from(ioReturn: kr) }
        manager = mgr
        device = chosen
        return chosen
    }

    public func sendFeatureReport(_ bytes: [UInt8]) throws {
        guard bytes.count == RazerConstants.reportLength else {
            throw RazerError.ioFailure(RazerError.kIOReturnBadArgument)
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
