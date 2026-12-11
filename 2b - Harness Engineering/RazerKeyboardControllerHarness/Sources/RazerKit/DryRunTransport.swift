import RazerProtocol

/// Touches no hardware: records frames and echoes each one back with status success.
public final class DryRunTransport: Transport {
    public let name = "dry-run"
    public private(set) var sentFrames: [[UInt8]] = []

    public init() {}

    public func sendFeatureReport(_ bytes: [UInt8]) throws {
        sentFrames.append(bytes)
    }

    public func receiveFeatureReport() throws -> [UInt8] {
        guard let last = sentFrames.last, var echo = RazerReport(parsing: last) else {
            throw RazerError.invalidResponseLength(sentFrames.last?.count ?? 0)
        }
        echo.status = ResponseStatus.success.rawValue
        return echo.bytes
    }
}
