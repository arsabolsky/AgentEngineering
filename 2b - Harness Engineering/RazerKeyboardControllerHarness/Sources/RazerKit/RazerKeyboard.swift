import Foundation
import RazerProtocol

/// Sends commands to a Cynosa Chroma: SET_REPORT, wait 600 µs, GET_REPORT, validate, retry (max 5).
public final class RazerKeyboard {
    public static let responseWaitMicroseconds: UInt32 = 600
    public static let retryDelayMicroseconds: UInt32 = 10_000
    public static let maxAttempts = 5

    public let transport: Transport
    private let sleep: (UInt32) -> Void

    public init(transport: Transport, sleep: @escaping (UInt32) -> Void = { _ = usleep($0) }) {
        self.transport = transport
        self.sleep = sleep
    }

    public func setStaticColor(_ color: RGB) throws {
        try send(RazerCommand.staticColor(color))
    }

    public func setBrightness(_ level: UInt8) throws {
        try send(RazerCommand.brightness(level))
    }

    /// Transport errors are thrown immediately; bad, mismatched or short replies are retried.
    @discardableResult
    public func send(_ request: RazerReport) throws -> RazerReport {
        let frame = request.bytes
        var lastError = RazerError.echoMismatch
        for attempt in 1...Self.maxAttempts {
            if attempt > 1 { sleep(Self.retryDelayMicroseconds) }
            try transport.sendFeatureReport(frame)
            sleep(Self.responseWaitMicroseconds)
            let raw = try transport.receiveFeatureReport()
            guard let response = RazerReport(parsing: raw) else {
                lastError = .invalidResponseLength(raw.count)
                continue
            }
            guard response.remainingPackets == request.remainingPackets,
                  response.commandClass == request.commandClass,
                  response.commandID == request.commandID else {
                lastError = .echoMismatch
                continue
            }
            if response.responseStatus?.isOK == true { return response }
            lastError = .badResponse(response.status)
        }
        throw lastError
    }
}
