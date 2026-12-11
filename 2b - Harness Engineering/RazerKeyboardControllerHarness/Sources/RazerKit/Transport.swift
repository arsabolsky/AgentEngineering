/// A channel for Razer 90-byte feature reports (HID SET_REPORT / GET_REPORT).
public protocol Transport: AnyObject {
    var name: String { get }
    func sendFeatureReport(_ bytes: [UInt8]) throws
    func receiveFeatureReport() throws -> [UInt8]
}
