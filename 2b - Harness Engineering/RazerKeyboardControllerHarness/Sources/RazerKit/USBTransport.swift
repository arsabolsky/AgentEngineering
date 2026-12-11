import CRazerUSB
import RazerProtocol

/// Device-level USB control transfers through IOUSBLib (the librazermacos approach).
public final class USBTransport: Transport {
    public let name = "usb"
    private let vendorID: UInt16
    private let productID: UInt16
    private let reportIndex: UInt16
    private var device: OpaquePointer?

    public init(vendorID: UInt16 = UInt16(RazerConstants.vendorID),
                productID: UInt16 = UInt16(RazerConstants.cynosaChromaProductID),
                reportIndex: UInt16 = RazerConstants.reportIndex) {
        self.vendorID = vendorID
        self.productID = productID
        self.reportIndex = reportIndex
    }

    deinit {
        if let device { crz_close(device) }
    }

    private func open() throws -> OpaquePointer {
        if let device { return device }
        var opened: OpaquePointer?
        let kr = crz_open(vendorID, productID, &opened)
        guard kr == KERN_SUCCESS, let opened else { throw RazerError.from(ioReturn: kr) }
        device = opened
        return opened
    }

    public func sendFeatureReport(_ bytes: [UInt8]) throws {
        guard bytes.count == RazerConstants.reportLength else {
            throw RazerError.ioFailure(RazerError.kIOReturnBadArgument)
        }
        let dev = try open()
        var buffer = bytes
        var transferred: UInt32 = 0
        // bmRequestType 0x21 (class | interface | out), SET_REPORT 0x09, feature report id 0.
        let kr = crz_control(dev, 0x21, 0x09, 0x0300, reportIndex,
                             &buffer, UInt16(buffer.count), &transferred)
        guard kr == KERN_SUCCESS else { throw RazerError.from(ioReturn: kr) }
        try Self.checkSent(transferred: transferred)
    }

    /// A SET_REPORT that moved fewer than 90 bytes did not deliver the whole frame.
    static func checkSent(transferred: UInt32) throws {
        guard transferred == UInt32(RazerConstants.reportLength) else {
            throw RazerError.ioFailure(RazerError.kIOReturnUnderrun)
        }
    }

    public func receiveFeatureReport() throws -> [UInt8] {
        let dev = try open()
        var buffer = [UInt8](repeating: 0, count: RazerConstants.reportLength)
        var transferred: UInt32 = 0
        // bmRequestType 0xA1 (class | interface | in), GET_REPORT 0x01.
        let kr = crz_control(dev, 0xA1, 0x01, 0x0300, reportIndex,
                             &buffer, UInt16(buffer.count), &transferred)
        guard kr == KERN_SUCCESS else { throw RazerError.from(ioReturn: kr) }
        return Array(buffer.prefix(Int(transferred)))
    }
}
