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
    CLIRunner(makeTransport: { _ in transport() },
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
