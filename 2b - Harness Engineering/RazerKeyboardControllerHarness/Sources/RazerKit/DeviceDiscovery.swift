import CRazerUSB
import RazerProtocol

public struct DeviceInfo: Equatable, Sendable {
    public let vendorID: Int
    public let productID: Int

    public init(vendorID: Int, productID: Int) {
        self.vendorID = vendorID
        self.productID = productID
    }

    public var name: String { RazerConstants.productName(productID) }
    public var isSupported: Bool {
        vendorID == RazerConstants.vendorID && productID == RazerConstants.cynosaChromaProductID
    }
}

public enum DeviceDiscovery {
    /// All attached USB devices with Razer's vendor ID.
    public static func listRazerDevices() -> [DeviceInfo] {
        var pids = [UInt16](repeating: 0, count: 64)
        let count = crz_list_products(UInt16(RazerConstants.vendorID), &pids, Int32(pids.count))
        guard count > 0 else { return [] }
        return pids.prefix(Int(count)).map {
            DeviceInfo(vendorID: RazerConstants.vendorID, productID: Int($0))
        }
    }
}
