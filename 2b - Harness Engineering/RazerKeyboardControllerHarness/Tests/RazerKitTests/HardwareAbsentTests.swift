import Testing
import RazerProtocol
@testable import RazerKit

/// These tests run the real IOKit code paths. They expect no Cynosa Chroma to be attached
/// and are skipped automatically if one is.
let cynosaAttached = DeviceDiscovery.listRazerDevices().contains { $0.isSupported }

@Suite(.enabled(if: !cynosaAttached, "a Cynosa Chroma is attached"))
struct HardwareAbsentTests {
    let frame = RazerCommand.brightness(255).bytes

    @Test func usbTransportReportsNotFound() {
        #expect(throws: RazerError.deviceNotFound) { try USBTransport().sendFeatureReport(frame) }
    }

    @Test func hidTransportReportsNotFound() {
        #expect(throws: RazerError.deviceNotFound) { try HIDTransport().sendFeatureReport(frame) }
    }

    @Test func autoTransportReportsNotFound() {
        let auto = FallbackTransport([USBTransport(), HIDTransport()])
        #expect(throws: RazerError.deviceNotFound) { try RazerKeyboard(transport: auto, sleep: { _ in }).send(RazerCommand.brightness(255)) }
    }

    @Test func receiveWithoutDeviceReportsNotFound() {
        #expect(throws: RazerError.deviceNotFound) { try USBTransport().receiveFeatureReport() }
        #expect(throws: RazerError.deviceNotFound) { try HIDTransport().receiveFeatureReport() }
    }
}

@Suite struct DeviceDiscoveryTests {
    @Test func listsOnlyRazerDevices() {
        for d in DeviceDiscovery.listRazerDevices() { #expect(d.vendorID == 0x1532) }
    }
    @Test func deviceInfoNamesAndSupport() {
        let d = DeviceInfo(vendorID: 0x1532, productID: 0x022A)
        #expect(d.name == "Razer Cynosa Chroma")
        #expect(d.isSupported)
        #expect(!DeviceInfo(vendorID: 0x1532, productID: 0x025E).isSupported)
    }
    @Test func badFrameLengthIsRejectedBeforeOpen() {
        let badArgument = RazerError.ioFailure(RazerError.kIOReturnBadArgument)
        #expect(throws: badArgument) { try USBTransport().sendFeatureReport([]) }
        #expect(throws: badArgument) { try HIDTransport().sendFeatureReport([]) }
        #expect(throws: badArgument) { try USBTransport().sendFeatureReport([UInt8](repeating: 0, count: 91)) }
    }
    @Test func shortUSBSendTransferIsUnderrun() throws {
        try USBTransport.checkSent(transferred: 90)
        #expect(throws: RazerError.ioFailure(RazerError.kIOReturnUnderrun)) { try USBTransport.checkSent(transferred: 64) }
        #expect(throws: RazerError.ioFailure(RazerError.kIOReturnUnderrun)) { try USBTransport.checkSent(transferred: 0) }
    }
    @Test func transportNames() {
        #expect(USBTransport().name == "usb")
        #expect(HIDTransport().name == "hid")
    }
}
