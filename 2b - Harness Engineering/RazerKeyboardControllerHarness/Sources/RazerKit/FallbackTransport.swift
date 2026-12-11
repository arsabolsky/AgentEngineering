/// A transport that can switch to another underlying channel when a whole transaction fails.
public protocol FailoverTransport: Transport {
    /// True once a full transaction has succeeded; after that, errors propagate normally.
    var isCommitted: Bool { get }
    /// Called after a full, successful transaction. Commits to the current candidate.
    func transactionSucceeded()
    /// Called after a failed transaction. Returns true if the transaction should be rerun
    /// (on the next candidate); false if the candidates are exhausted or already committed.
    func failover(after error: Error) -> Bool
    /// The most informative error once every candidate has failed.
    var exhaustedError: Error { get }
}

/// Tries candidates in order. A candidate is committed only after a full successful
/// transaction (send, wait, receive, valid OK reply); until then any failure moves on to the next.
public final class FallbackTransport: FailoverTransport {
    public let candidates: [Transport]
    private let log: ((String) -> Void)?
    private var index = 0
    private var errors: [Error] = []
    public private(set) var isCommitted = false

    public init(_ candidates: [Transport], log: ((String) -> Void)? = nil) {
        self.candidates = candidates
        self.log = log
    }

    /// The committed candidate, or nil until a transaction has succeeded.
    public var active: Transport? {
        isCommitted && index < candidates.count ? candidates[index] : nil
    }

    public var name: String { active.map { "auto(\($0.name))" } ?? "auto" }

    public func sendFeatureReport(_ bytes: [UInt8]) throws {
        guard index < candidates.count else { throw RazerError.deviceNotFound }
        try candidates[index].sendFeatureReport(bytes)
    }

    public func receiveFeatureReport() throws -> [UInt8] {
        guard index < candidates.count else { throw RazerError.deviceNotFound }
        return try candidates[index].receiveFeatureReport()
    }

    public func transactionSucceeded() {
        isCommitted = true
    }

    public func failover(after error: Error) -> Bool {
        guard !isCommitted else { return false }
        errors.append(error)
        guard index < candidates.count else { return false }
        let failed = candidates[index].name
        if index + 1 < candidates.count {
            log?("auto: \(failed) failed (\(error)), trying \(candidates[index + 1].name)")
            index += 1
            return true
        }
        log?("auto: \(failed) failed (\(error)), no more transports")
        return false
    }

    public var exhaustedError: Error {
        errors.first(where: { ($0 as? RazerError) != .deviceNotFound }) ?? RazerError.deviceNotFound
    }
}
