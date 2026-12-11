import Testing
import RazerProtocol
import RazerKit
@testable import RazerCLI

final class Capture { var out: [String] = []; var err: [String] = [] }

final class FailingTransport: Transport {
    let name = "failing"
    let error: RazerError
    init(_ error: RazerError) { self.error = error }
    func sendFeatureReport(_ bytes: [UInt8]) throws { throw error }
    func receiveFeatureReport() throws -> [UInt8] { throw error }
}

func makeRunner(transport: @escaping () -> Transport, devices: [DeviceInfo] = [], capture: Capture) -> CLIRunner {
    CLIRunner(makeTransport: { _, _ in transport() },
              listDevices: { devices },
              sleep: { _ in },
              out: { capture.out.append($0) },
              err: { capture.err.append($0) })
}

@Suite struct CLIRunnerTests {
    @Test func pinkSendsBrightnessThenColor() {
        let c = Capture()
        let t = DryRunTransport()
        let code = makeRunner(transport: { t }, capture: c).run(["pink"])
        #expect(code == 0)
        #expect(t.sentFrames == [RazerCommand.brightness(255).bytes, RazerCommand.staticColor(.pink).bytes])
        #expect(c.out.joined().contains("#FF1493"))
        #expect(c.out.joined().contains("100%"))
    }

    @Test func dryRunPrintsFramesAndNeverBuildsTransport() {
        let c = Capture()
        var built = false
        let code = makeRunner(transport: { built = true; return DryRunTransport() }, capture: c)
            .run(["pink", "--dry-run"])
        #expect(code == 0)
        #expect(!built)
        #expect(c.out.contains("frame 1: " + RazerCommand.brightness(255).bytes.hexString))
        #expect(c.out.contains("frame 2: " + RazerCommand.staticColor(.pink).bytes.hexString))
    }

    @Test func notFoundExitsTwo() {
        let c = Capture()
        let code = makeRunner(transport: { FailingTransport(.deviceNotFound) }, capture: c).run(["pink"])
        #expect(code == 2)
        #expect(c.err.joined().contains("not found"))
    }

    @Test func ioErrorExitsThree() {
        let c = Capture()
        let code = makeRunner(transport: { FailingTransport(.permissionDenied) }, capture: c).run(["brightness", "10"])
        #expect(code == 3)
        #expect(c.err.joined().contains("Input Monitoring"))
    }

    @Test func usageErrorExitsOne() {
        let c = Capture()
        let code = makeRunner(transport: { DryRunTransport() }, capture: c).run(["rainbow"])
        #expect(code == 1)
        #expect(c.err.joined().contains("Usage"))
    }

    @Test func helpExitsZero() {
        let c = Capture()
        #expect(makeRunner(transport: { DryRunTransport() }, capture: c).run(["--help"]) == 0)
        #expect(c.out.joined().contains("razerctl pink"))
    }

    @Test func listShowsDevices() {
        let c = Capture()
        let code = makeRunner(transport: { DryRunTransport() },
                              devices: [DeviceInfo(vendorID: 0x1532, productID: 0x022A)],
                              capture: c).run(["list"])
        #expect(code == 0)
        #expect(c.out.contains("1532:022A  Razer Cynosa Chroma (supported)"))
    }

    @Test func listWithNoDevices() {
        let c = Capture()
        #expect(makeRunner(transport: { DryRunTransport() }, capture: c).run(["list"]) == 0)
        #expect(c.out == ["No Razer USB devices found."])
    }
}

@Suite struct VerboseAndTransportChoiceTests {
    let request = RazerCommand.brightness(255)

    func scripted() -> ScriptedTransportForCLI {
        ScriptedTransportForCLI(name: "usb", response: reply(RazerCommand.brightness(255), .success))
    }

    func runner(_ choiceSink: ChoiceSink, _ t: Transport, capture: Capture) -> CLIRunner {
        CLIRunner(makeTransport: { choice, log in
                      choiceSink.choices.append(choice)
                      choiceSink.logs.append(log != nil)
                      return log.map { LoggingTransport(t, log: $0) } ?? t
                  },
                  listDevices: { [] }, sleep: { _ in },
                  out: { capture.out.append($0) }, err: { capture.err.append($0) })
    }

    @Test func verboseLogsSendAndRecvToErr() {
        let c = Capture(); let sink = ChoiceSink()
        let code = runner(sink, scripted(), capture: c).run(["brightness", "100", "--verbose"])
        #expect(code == 0)
        #expect(sink.logs == [true])
        #expect(c.err.contains("[usb] send: " + RazerCommand.brightness(255).bytes.hexString))
        #expect(c.err.contains("[usb] recv: " + reply(RazerCommand.brightness(255), .success).hexString))
    }

    @Test func nonVerboseLogsNothing() {
        let c = Capture(); let sink = ChoiceSink()
        let code = runner(sink, scripted(), capture: c).run(["brightness", "100"])
        #expect(code == 0)
        #expect(sink.logs == [false])
        #expect(c.err.isEmpty)
    }

    @Test func verboseLogsTransportErrors() {
        let c = Capture(); let sink = ChoiceSink()
        let code = runner(sink, FailingTransport(.permissionDenied), capture: c).run(["brightness", "10", "-v"])
        #expect(code == 3)
        #expect(c.err.contains { $0.hasPrefix("[failing] error: ") && $0.contains("Input Monitoring") })
    }

    @Test func verboseDryRunLogsFrames() {
        let c = Capture(); let sink = ChoiceSink()
        let code = runner(sink, DryRunTransport(), capture: c).run(["brightness", "100", "--dry-run", "--verbose"])
        #expect(code == 0)
        #expect(sink.choices.isEmpty)
        #expect(c.err.contains("[dry-run] send: " + RazerCommand.brightness(255).bytes.hexString))
    }

    @Test func transportChoiceReachesMakeTransport() {
        let c = Capture(); let sink = ChoiceSink()
        _ = runner(sink, scripted(), capture: c).run(["brightness", "100", "--transport", "hid"])
        #expect(sink.choices == [.hid])
    }

    @Test func defaultTransportChoiceIsAuto() {
        let c = Capture(); let sink = ChoiceSink()
        _ = runner(sink, scripted(), capture: c).run(["brightness", "100"])
        #expect(sink.choices == [.auto])
    }
}

final class ChoiceSink { var choices: [TransportChoice] = []; var logs: [Bool] = [] }

func reply(_ request: RazerReport, _ status: ResponseStatus) -> [UInt8] {
    var r = request
    r.status = status.rawValue
    return r.bytes
}

final class ScriptedTransportForCLI: Transport {
    let name: String
    let response: [UInt8]
    init(name: String, response: [UInt8]) { self.name = name; self.response = response }
    func sendFeatureReport(_ bytes: [UInt8]) throws {}
    func receiveFeatureReport() throws -> [UInt8] { response }
}
