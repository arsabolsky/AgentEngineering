import RazerProtocol

public enum TransportChoice: String, Equatable, Sendable {
    case auto, usb, hid
}

public enum CLICommand: Equatable, Sendable {
    /// Apply brightness first (if any), then the static color (if any).
    case apply(color: RGB?, brightness: UInt8?)
    case list
    case help
}

public struct CLIOptions: Equatable, Sendable {
    public var command: CLICommand
    public var dryRun: Bool
    public var transport: TransportChoice
    public var verbose: Bool

    public init(command: CLICommand, dryRun: Bool = false, transport: TransportChoice = .auto,
                verbose: Bool = false) {
        self.command = command
        self.dryRun = dryRun
        self.transport = transport
        self.verbose = verbose
    }
}

public struct CLIParseError: Error, Equatable, CustomStringConvertible {
    public let message: String
    public init(_ message: String) { self.message = message }
    public var description: String { message }
}

public let usageText = """
Usage: razerctl <command> [options]
Example: razerctl pink --brightness 60

Commands:
  pink                      Static hot pink #FF1493 (default brightness 100%)
  color <RRGGBB>            Static color, e.g. FF1493 (quote "#FF1493" in the shell)
  brightness <0-100>        Set backlight brightness in percent
  list                      List attached Razer USB devices
  help                      Show this help

Options:
  --brightness <0-100>      Brightness for pink/color
  --transport auto|usb|hid  How to reach the keyboard (default auto: usb, then hid)
  --dry-run                 Print the USB frames instead of sending them
  -v, --verbose             Log every frame, reply, error and fallback decision to stderr
  -h, --help                Show this help
"""

public func parseArguments(_ args: [String]) throws -> CLIOptions {
    var dryRun = false
    var verbose = false
    var transportGiven = false
    var transport = TransportChoice.auto
    var brightnessPercent: Int?
    var positionals: [String] = []

    var i = 0
    while i < args.count {
        let arg = args[i]
        switch arg {
        case "-h", "--help":
            return CLIOptions(command: .help)
        case "--dry-run":
            dryRun = true
        case "-v", "--verbose":
            verbose = true
        case "--brightness", "--transport":
            guard i + 1 < args.count else { throw CLIParseError("\(arg) needs a value") }
            i += 1
            let value = args[i]
            if arg == "--brightness" {
                guard let p = Int(value), (0...100).contains(p) else {
                    throw CLIParseError("brightness must be 0-100, got '\(value)'")
                }
                brightnessPercent = p
            } else {
                guard let t = TransportChoice(rawValue: value) else {
                    throw CLIParseError("transport must be auto, usb or hid, got '\(value)'")
                }
                transport = t
                transportGiven = true
            }
        default:
            if arg.hasPrefix("--") { throw CLIParseError("unknown option '\(arg)'") }
            positionals.append(arg)
        }
        i += 1
    }

    func reject(_ flag: String, for command: String) -> CLIParseError {
        CLIParseError("\(flag) has no effect on '\(command)'")
    }
    let commandName = positionals.first ?? "help"
    if brightnessPercent != nil, commandName == "brightness" || commandName == "list" {
        throw reject("--brightness", for: commandName)
    }
    if commandName == "list" {
        if transportGiven { throw reject("--transport", for: commandName) }
        if dryRun { throw reject("--dry-run", for: commandName) }
        if verbose { throw reject("--verbose", for: commandName) }
    }

    let flagBrightness = brightnessPercent.flatMap(Brightness.byte(fromPercent:))
    let command: CLICommand
    switch positionals.first {
    case nil, "help":
        command = .help
    case "pink":
        guard positionals.count == 1 else { throw CLIParseError("pink takes no arguments") }
        command = .apply(color: .pink, brightness: flagBrightness ?? 255)
    case "color":
        guard positionals.count == 2, let rgb = RGB(hex: positionals[1]) else {
            throw CLIParseError("color needs one hex value like FF1493")
        }
        command = .apply(color: rgb, brightness: flagBrightness)
    case "brightness":
        guard positionals.count == 2, let p = Int(positionals[1]),
              let byte = Brightness.byte(fromPercent: p) else {
            throw CLIParseError("brightness needs one value from 0 to 100")
        }
        command = .apply(color: nil, brightness: byte)
    case "list":
        guard positionals.count == 1 else { throw CLIParseError("list takes no arguments") }
        command = .list
    case let other?:
        throw CLIParseError("unknown command '\(other)'")
    }
    return CLIOptions(command: command, dryRun: dryRun, transport: transport, verbose: verbose)
}
