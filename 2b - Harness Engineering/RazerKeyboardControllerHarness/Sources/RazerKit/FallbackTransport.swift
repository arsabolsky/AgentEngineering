/// Tries each candidate on the first send and keeps the first that works.
public final class FallbackTransport: Transport {
    public let candidates: [Transport]
    public private(set) var active: Transport?

    public init(_ candidates: [Transport]) {
        self.candidates = candidates
    }

    public var name: String { active.map { "auto(\($0.name))" } ?? "auto" }

    public func sendFeatureReport(_ bytes: [UInt8]) throws {
        if let active {
            try active.sendFeatureReport(bytes)
            return
        }
        var errors: [Error] = []
        for candidate in candidates {
            do {
                try candidate.sendFeatureReport(bytes)
                active = candidate
                return
            } catch {
                errors.append(error)
            }
        }
        if let informative = errors.first(where: { ($0 as? RazerError) != .deviceNotFound }) {
            throw informative
        }
        throw RazerError.deviceNotFound
    }

    public func receiveFeatureReport() throws -> [UInt8] {
        guard let active else { throw RazerError.deviceNotFound }
        return try active.receiveFeatureReport()
    }
}
