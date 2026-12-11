import RazerProtocol

/// Decorator that reports every frame sent, every reply received and every error to `log`.
/// Keeps the wrapped transport's name so log lines read `[usb] send: ...`.
public final class LoggingTransport: Transport {
    public let inner: Transport
    private let log: (String) -> Void

    public init(_ inner: Transport, log: @escaping (String) -> Void) {
        self.inner = inner
        self.log = log
    }

    public var name: String { inner.name }

    public func sendFeatureReport(_ bytes: [UInt8]) throws {
        log("[\(name)] send: \(bytes.hexString)")
        do {
            try inner.sendFeatureReport(bytes)
        } catch {
            log("[\(name)] error: \(error)")
            throw error
        }
    }

    public func receiveFeatureReport() throws -> [UInt8] {
        do {
            let reply = try inner.receiveFeatureReport()
            log("[\(name)] recv: \(reply.isEmpty ? "(empty)" : reply.hexString)")
            return reply
        } catch {
            log("[\(name)] error: \(error)")
            throw error
        }
    }
}
