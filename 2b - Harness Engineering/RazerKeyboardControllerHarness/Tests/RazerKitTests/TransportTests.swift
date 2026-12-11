import Testing
import RazerProtocol
@testable import RazerKit

@Suite struct FallbackTransportTests {
    let frame = RazerCommand.brightness(1).bytes

    @Test func usesFirstWorkingTransportAndSticksWithIt() throws {
        let a = ScriptedTransport(name: "a", sendError: .deviceNotFound)
        let b = ScriptedTransport(name: "b")
        let f = FallbackTransport([a, b])
        #expect(f.name == "auto")
        try f.sendFeatureReport(frame)
        try f.sendFeatureReport(frame)
        #expect(b.sent.count == 2)
        #expect(f.name == "auto(b)")
        #expect(f.active === b)
    }

    @Test func allNotFoundMeansNotFound() {
        let f = FallbackTransport([ScriptedTransport(sendError: .deviceNotFound),
                                   ScriptedTransport(sendError: .deviceNotFound)])
        #expect(throws: RazerError.deviceNotFound) { try f.sendFeatureReport(frame) }
    }

    @Test func emptyFallbackIsNotFound() {
        #expect(throws: RazerError.deviceNotFound) { try FallbackTransport([]).sendFeatureReport(frame) }
    }

    @Test func prefersInformativeError() {
        let f = FallbackTransport([ScriptedTransport(sendError: .permissionDenied),
                                   ScriptedTransport(sendError: .deviceNotFound)])
        #expect(throws: RazerError.permissionDenied) { try f.sendFeatureReport(frame) }
    }

    @Test func receiveBeforeSendIsNotFound() {
        #expect(throws: RazerError.deviceNotFound) { try FallbackTransport([ScriptedTransport()]).receiveFeatureReport() }
    }

    @Test func receiveGoesToActiveTransport() throws {
        let b = ScriptedTransport(name: "b", responses: [frame])
        let f = FallbackTransport([ScriptedTransport(sendError: .deviceNotFound), b])
        try f.sendFeatureReport(frame)
        #expect(try f.receiveFeatureReport() == frame)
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
