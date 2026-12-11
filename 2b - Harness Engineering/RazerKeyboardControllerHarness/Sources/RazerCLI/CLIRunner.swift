import Foundation
import RazerKit
import RazerProtocol

public struct CLIRunner {
    /// Builds the transport for a choice; the closure, when non-nil, receives verbose log lines.
    public var makeTransport: (TransportChoice, ((String) -> Void)?) -> Transport
    public var listDevices: () -> [DeviceInfo]
    public var sleep: (UInt32) -> Void
    public var out: (String) -> Void
    public var err: (String) -> Void

    public init(makeTransport: @escaping (TransportChoice, ((String) -> Void)?) -> Transport = CLIRunner.defaultTransport,
                listDevices: @escaping () -> [DeviceInfo] = DeviceDiscovery.listRazerDevices,
                sleep: @escaping (UInt32) -> Void = { _ = usleep($0) },
                out: @escaping (String) -> Void = { print($0) },
                err: @escaping (String) -> Void = { FileHandle.standardError.write(Data(($0 + "\n").utf8)) }) {
        self.makeTransport = makeTransport
        self.listDevices = listDevices
        self.sleep = sleep
        self.out = out
        self.err = err
    }

    public static func defaultTransport(_ choice: TransportChoice, log: ((String) -> Void)?) -> Transport {
        func wrap(_ t: Transport) -> Transport { log.map { LoggingTransport(t, log: $0) } ?? t }
        switch choice {
        case .usb: return wrap(USBTransport())
        case .hid: return wrap(HIDTransport())
        case .auto: return FallbackTransport([wrap(USBTransport()), wrap(HIDTransport())], log: log)
        }
    }

    public func run(_ args: [String]) -> Int32 {
        let options: CLIOptions
        do {
            options = try parseArguments(args)
        } catch {
            err("error: \(error)")
            err(usageText)
            return 1
        }

        switch options.command {
        case .help:
            out(usageText)
            return 0
        case .list:
            let devices = listDevices()
            if devices.isEmpty {
                out("No Razer USB devices found.")
            }
            for d in devices {
                out("\(hex4(d.vendorID)):\(hex4(d.productID))  \(d.name)\(d.isSupported ? " (supported)" : "")")
            }
            return 0
        case .apply(let color, let brightness):
            return apply(color: color, brightness: brightness, options: options)
        }
    }

    private func apply(color: RGB?, brightness: UInt8?, options: CLIOptions) -> Int32 {
        let dryRun = DryRunTransport()
        let log: ((String) -> Void)? = options.verbose ? err : nil
        let transport: Transport
        if options.dryRun {
            transport = log.map { LoggingTransport(dryRun, log: $0) } ?? dryRun
        } else {
            transport = makeTransport(options.transport, log)
        }
        let keyboard = RazerKeyboard(transport: transport, sleep: options.dryRun ? { _ in } : sleep)
        do {
            if let brightness { try keyboard.setBrightness(brightness) }
            if let color { try keyboard.setStaticColor(color) }
        } catch let error as RazerError {
            err("error: \(error.description)")
            return error == .deviceNotFound ? 2 : 3
        } catch {
            err("error: \(error)")
            return 3
        }

        if options.dryRun {
            for (i, frame) in dryRun.sentFrames.enumerated() {
                out("frame \(i + 1): \(frame.hexString)")
            }
            return 0
        }
        var parts: [String] = []
        if let color { parts.append("color \(color.hexString)") }
        if let brightness { parts.append("brightness \(Brightness.percent(fromByte: brightness))%") }
        out("Set Razer Cynosa Chroma \(parts.joined(separator: ", ")) via \(transport.name).")
        return 0
    }
}

func hex4(_ v: Int) -> String {
    let s = String(v, radix: 16, uppercase: true)
    return String(repeating: "0", count: max(0, 4 - s.count)) + s
}
