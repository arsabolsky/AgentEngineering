import Testing
import RazerProtocol
@testable import RazerKit

@Suite struct FallbackTransportTests {
    let request = RazerCommand.brightness(1)

    func keyboard(_ f: FallbackTransport) -> RazerKeyboard {
        RazerKeyboard(transport: f, sleep: { _ in })
    }

    @Test func usesFirstWorkingTransportAndSticksWithIt() throws {
        let a = ScriptedTransport(name: "a", sendError: .deviceNotFound)
        let b = ScriptedTransport(name: "b", responses: [reply(request, .success), reply(request, .success)])
        let f = FallbackTransport([a, b])
        let kb = keyboard(f)
        #expect(f.name == "auto")
        try kb.send(request)
        try kb.send(request)
        #expect(b.sent.count == 2)
        #expect(f.name == "auto(b)")
        #expect(f.active === b)
    }

    @Test func receiveFailureOnFirstFallsBackToSecond() throws {
        let a = ScriptedTransport(name: "a", receiveError: .ioFailure(1))
        let b = ScriptedTransport(name: "b", responses: [reply(request, .success)])
        let f = FallbackTransport([a, b])
        try keyboard(f).send(request)
        #expect(a.sent.count == 1)
        #expect(b.sent.count == 1)
        #expect(f.name == "auto(b)")
    }

    @Test func garbageRepliesFallBackToSecond() throws {
        let other = RazerCommand.staticColor(.pink)
        let a = ScriptedTransport(name: "a", responses: Array(repeating: reply(other, .success), count: 5))
        let b = ScriptedTransport(name: "b", responses: [reply(request, .success)])
        let f = FallbackTransport([a, b])
        try keyboard(f).send(request)
        #expect(a.sent.count == 5)
        #expect(b.sent.count == 1)
        #expect(f.name == "auto(b)")
    }

    @Test func allNotFoundMeansNotFound() {
        let f = FallbackTransport([ScriptedTransport(sendError: .deviceNotFound),
                                   ScriptedTransport(sendError: .deviceNotFound)])
        #expect(throws: RazerError.deviceNotFound) { try keyboard(f).send(request) }
    }

    @Test func emptyFallbackIsNotFound() {
        #expect(throws: RazerError.deviceNotFound) { try keyboard(FallbackTransport([])).send(request) }
    }

    @Test func prefersInformativeError() {
        let f = FallbackTransport([ScriptedTransport(sendError: .permissionDenied),
                                   ScriptedTransport(sendError: .deviceNotFound)])
        #expect(throws: RazerError.permissionDenied) { try keyboard(f).send(request) }
    }

    @Test func noFailoverAfterCommit() throws {
        let a = ScriptedTransport(name: "a", responses: [reply(request, .success)])
        let b = ScriptedTransport(name: "b", responses: [reply(request, .success)])
        let f = FallbackTransport([a, b])
        let kb = keyboard(f)
        try kb.send(request)
        a.receiveError = .ioFailure(7)
        #expect(throws: RazerError.ioFailure(7)) { try kb.send(request) }
        #expect(b.sent.isEmpty)
        #expect(f.active === a)
    }

    @Test func failoverIsLogged() throws {
        var lines: [String] = []
        let a = ScriptedTransport(name: "usb", sendError: .deviceNotFound)
        let b = ScriptedTransport(name: "hid", responses: [reply(request, .success)])
        let f = FallbackTransport([a, b], log: { lines.append($0) })
        try keyboard(f).send(request)
        #expect(lines == ["auto: usb failed (\(RazerError.deviceNotFound)), trying hid"])
    }

    @Test func sendAndReceiveDelegateToCurrentCandidate() throws {
        let a = ScriptedTransport(name: "a", responses: [request.bytes])
        let f = FallbackTransport([a])
        try f.sendFeatureReport(request.bytes)
        #expect(try f.receiveFeatureReport() == request.bytes)
        #expect(f.active == nil)   // not committed until a transaction succeeds
    }
}

@Suite struct DryRunTransportTests {
    @Test func recordsAndEchoesSuccess() throws {
        let t = DryRunTransport()
        let kb = RazerKeyboard(transport: t, sleep: { _ in })
        try kb.setBrightness(255)
        try kb.setStaticColor(.pink)
        #expect(t.sentFrames == [RazerCommand.brightness(255).bytes, RazerCommand.staticColor(.pink).bytes])
        #expect(t.name == "dry-run")
    }
}

@Suite struct RazerErrorTests {
    @Test func mapsIOReturnCodes() {
        #expect(RazerError.from(ioReturn: Int32(bitPattern: 0xE00002C0)) == .deviceNotFound)
        #expect(RazerError.from(ioReturn: Int32(bitPattern: 0xE00002E2)) == .permissionDenied)
        #expect(RazerError.from(ioReturn: Int32(bitPattern: 0xE00002C1)) == .notPrivileged)
        #expect(RazerError.from(ioReturn: Int32(bitPattern: 0xE00002C5)) == .exclusiveAccess)
        #expect(RazerError.from(ioReturn: Int32(bitPattern: 0xE000404F)) == .ioFailure(Int32(bitPattern: 0xE000404F)))
    }
    @Test func descriptionsAreHelpful() {
        #expect(RazerError.deviceNotFound.description.contains("Cynosa Chroma"))
        #expect(RazerError.permissionDenied.description.contains("Input Monitoring"))
        #expect(RazerError.ioFailure(Int32(bitPattern: 0xE000404F)).description.contains("0xE000404F"))
        #expect(RazerError.badResponse(0x05).description.contains("not supported"))
    }
}

struct FakeInterface: Equatable { var size: Int; var number: Int? }

@Suite struct HIDInterfaceChoiceTests {
    func choose(_ items: [FakeInterface], preferred: Int = 1) throws -> FakeInterface {
        try HIDTransport.chooseInterface(items, featureSize: \.size, interfaceNumber: \.number, preferred: preferred)
    }

    @Test func emptyListIsNotFound() {
        #expect(throws: RazerError.deviceNotFound) { try choose([]) }
    }

    @Test func noLargeEnoughInterfaceIsNoUsableInterface() {
        let items = [FakeInterface(size: 8, number: 0), FakeInterface(size: 0, number: 1)]
        #expect(throws: RazerError.noUsableInterface(interfaces: 2)) { try choose(items) }
    }

    @Test func prefersPreferredInterface() throws {
        let items = [FakeInterface(size: 90, number: 0), FakeInterface(size: 90, number: 1)]
        #expect(try choose(items) == items[1])
    }

    @Test func fallsBackToAnyLargeEnoughInterface() throws {
        let items = [FakeInterface(size: 8, number: 1), FakeInterface(size: 91, number: 2)]
        #expect(try choose(items) == items[1])
    }

    @Test func noUsableInterfaceDescriptionIsSpecific() {
        let text = RazerError.noUsableInterface(interfaces: 3).description
        #expect(text.contains("3 HID interface"))
        #expect(text.contains("--transport usb"))
        #expect(!text.contains("plugged in"))
    }
}

@Suite struct LoggingTransportTests {
    let request = RazerCommand.brightness(1)

    @Test func keepsInnerNameAndLogsFramesAsHex() throws {
        var lines: [String] = []
        let inner = ScriptedTransport(name: "usb", responses: [reply(request, .success)])
        let t = LoggingTransport(inner, log: { lines.append($0) })
        #expect(t.name == "usb")
        try t.sendFeatureReport(request.bytes)
        _ = try t.receiveFeatureReport()
        #expect(lines == ["[usb] send: " + request.bytes.hexString,
                          "[usb] recv: " + reply(request, .success).hexString])
        #expect(inner.sent == [request.bytes])
    }

    @Test func logsAndRethrowsErrors() {
        var lines: [String] = []
        let inner = ScriptedTransport(name: "hid", sendError: .deviceNotFound, receiveError: .echoMismatch)
        let t = LoggingTransport(inner, log: { lines.append($0) })
        #expect(throws: RazerError.deviceNotFound) { try t.sendFeatureReport(request.bytes) }
        #expect(throws: RazerError.echoMismatch) { try t.receiveFeatureReport() }
        #expect(lines == ["[hid] send: " + request.bytes.hexString,
                          "[hid] error: \(RazerError.deviceNotFound)",
                          "[hid] error: \(RazerError.echoMismatch)"])
    }

    @Test func forwardsFailoverCallsThroughFallback() throws {
        var lines: [String] = []
        let log: (String) -> Void = { lines.append($0) }
        let a = LoggingTransport(ScriptedTransport(name: "usb", sendError: .deviceNotFound), log: log)
        let b = LoggingTransport(ScriptedTransport(name: "hid", responses: [reply(request, .success)]), log: log)
        let f = FallbackTransport([a, b], log: log)
        try RazerKeyboard(transport: f, sleep: { _ in }).send(request)
        #expect(lines.contains("[usb] error: \(RazerError.deviceNotFound)"))
        #expect(lines.contains("auto: usb failed (\(RazerError.deviceNotFound)), trying hid"))
        #expect(lines.contains("[hid] send: " + request.bytes.hexString))
        #expect(f.name == "auto(hid)")
    }
}
