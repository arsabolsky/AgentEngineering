import Testing
import RazerProtocol
@testable import RazerKit

/// Records sent frames and returns scripted responses in order (an empty array once exhausted).
final class ScriptedTransport: Transport {
    let name: String
    var sent: [[UInt8]] = []
    var responses: [[UInt8]]
    var sendError: RazerError?
    var receiveError: RazerError?

    init(name: String = "scripted", responses: [[UInt8]] = [], sendError: RazerError? = nil,
         receiveError: RazerError? = nil) {
        self.name = name; self.responses = responses; self.sendError = sendError
        self.receiveError = receiveError
    }
    func sendFeatureReport(_ bytes: [UInt8]) throws {
        if let sendError { throw sendError }
        sent.append(bytes)
    }
    func receiveFeatureReport() throws -> [UInt8] {
        if let receiveError { throw receiveError }
        return responses.isEmpty ? [] : responses.removeFirst()
    }
}

final class SleepRecorder { var calls: [UInt32] = [] }

func reply(_ request: RazerReport, _ status: ResponseStatus) -> [UInt8] {
    var r = request
    r.status = status.rawValue
    return r.bytes
}

@Suite struct RazerKeyboardTests {
    let request = RazerCommand.brightness(255)

    func makeKeyboard(_ t: ScriptedTransport) -> (RazerKeyboard, SleepRecorder) {
        let rec = SleepRecorder()
        return (RazerKeyboard(transport: t, sleep: { rec.calls.append($0) }), rec)
    }

    @Test func successOnFirstAttempt() throws {
        let t = ScriptedTransport(responses: [reply(request, .success)])
        let (kb, rec) = makeKeyboard(t)
        let response = try kb.send(request)
        #expect(t.sent == [request.bytes])
        #expect(rec.calls == [600])
        #expect(response.responseStatus == .success)
    }

    @Test func busyIsAccepted() throws {
        let t = ScriptedTransport(responses: [reply(request, .busy)])
        let (kb, _) = makeKeyboard(t)
        try kb.send(request)
        #expect(t.sent.count == 1)
    }

    @Test func retriesAfterFailureThenSucceeds() throws {
        let t = ScriptedTransport(responses: [reply(request, .failure), reply(request, .success)])
        let (kb, rec) = makeKeyboard(t)
        try kb.send(request)
        #expect(t.sent.count == 2)
        #expect(rec.calls == [600, 10_000, 600])
    }

    @Test func givesUpAfterFiveFailures() {
        let t = ScriptedTransport(responses: Array(repeating: reply(request, .failure), count: 9))
        let (kb, _) = makeKeyboard(t)
        #expect(throws: RazerError.badResponse(0x03)) { try kb.send(request) }
        #expect(t.sent.count == 5)
    }

    @Test func echoMismatchIsRetriedThenReported() {
        let other = RazerCommand.staticColor(.pink)   // same class 0x0F, different command id
        let t = ScriptedTransport(responses: Array(repeating: reply(other, .success), count: 5))
        let (kb, _) = makeKeyboard(t)
        #expect(throws: RazerError.echoMismatch) { try kb.send(request) }
        #expect(t.sent.count == 5)
    }

    @Test func shortResponseIsReported() {
        let t = ScriptedTransport(responses: [])
        let (kb, _) = makeKeyboard(t)
        #expect(throws: RazerError.invalidResponseLength(0)) { try kb.send(request) }
        #expect(t.sent.count == 5)
    }

    @Test func transportErrorPropagatesImmediately() {
        let t = ScriptedTransport(sendError: .permissionDenied)
        let (kb, rec) = makeKeyboard(t)
        #expect(throws: RazerError.permissionDenied) { try kb.send(request) }
        #expect(rec.calls.isEmpty)
    }

    @Test func setStaticColorSendsReferenceFrame() throws {
        let cmd = RazerCommand.staticColor(.pink)
        let t = ScriptedTransport(responses: [reply(cmd, .success)])
        let (kb, _) = makeKeyboard(t)
        try kb.setStaticColor(.pink)
        #expect(t.sent == [cmd.bytes])
        #expect(t.sent[0][88] == 0x78)
    }

    @Test func setBrightnessSendsReferenceFrame() throws {
        let t = ScriptedTransport(responses: [reply(request, .success)])
        let (kb, _) = makeKeyboard(t)
        try kb.setBrightness(255)
        #expect(t.sent[0][88] == 0xF3)
    }
}
