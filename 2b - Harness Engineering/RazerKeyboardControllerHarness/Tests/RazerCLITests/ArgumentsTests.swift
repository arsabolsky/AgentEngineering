import Testing
import RazerProtocol
@testable import RazerCLI

@Suite struct ArgumentsTests {
    @Test func pinkDefaultsToFullBrightness() throws {
        let o = try parseArguments(["pink"])
        #expect(o == CLIOptions(command: .apply(color: .pink, brightness: 255), dryRun: false, transport: .auto))
    }
    @Test func pinkWithBrightnessPercent() throws {
        #expect(try parseArguments(["pink", "--brightness", "50"]).command == .apply(color: .pink, brightness: 128))
    }
    @Test func colorWithoutBrightnessLeavesBrightnessAlone() throws {
        #expect(try parseArguments(["color", "00FF00"]).command
                == .apply(color: RGB(r: 0, g: 255, b: 0), brightness: nil))
    }
    @Test func colorWithBrightness() throws {
        #expect(try parseArguments(["color", "#0000ff", "--brightness", "0"]).command
                == .apply(color: RGB(r: 0, g: 0, b: 255), brightness: 0))
    }
    @Test func brightnessOnly() throws {
        #expect(try parseArguments(["brightness", "100"]).command == .apply(color: nil, brightness: 255))
    }
    @Test func flags() throws {
        let o = try parseArguments(["--dry-run", "pink", "--transport", "hid"])
        #expect(o.dryRun)
        #expect(o.transport == .hid)
    }
    @Test func verboseFlag() throws {
        #expect(try parseArguments(["pink"]).verbose == false)
        #expect(try parseArguments(["pink", "--verbose"]).verbose)
        #expect(try parseArguments(["-v", "brightness", "10"]).verbose)
        #expect(try parseArguments(["color", "FF0000", "--dry-run", "-v"]).verbose)
    }
    @Test func listAndHelp() throws {
        #expect(try parseArguments(["list"]).command == .list)
        #expect(try parseArguments([]).command == .help)
        #expect(try parseArguments(["help"]).command == .help)
        #expect(try parseArguments(["pink", "--help"]).command == .help)
        #expect(try parseArguments(["-h"]).command == .help)
    }
    @Test(arguments: [
        ["rainbow"], ["color"], ["color", "nothex"], ["color", "FF0000", "extra"],
        ["brightness"], ["brightness", "101"], ["brightness", "-5"], ["brightness", "abc"],
        ["pink", "--brightness"], ["pink", "--brightness", "200"], ["pink", "--transport", "bluetooth"],
        ["pink", "--bogus"], ["pink", "extra"], ["list", "extra"],
        ["brightness", "40", "--brightness", "90"], ["list", "--brightness", "50"],
        ["list", "--transport", "usb"], ["list", "--dry-run"], ["list", "--verbose"],
    ])
    func rejectsBadInput(_ args: [String]) {
        #expect(throws: CLIParseError.self) { try parseArguments(args) }
    }
}
