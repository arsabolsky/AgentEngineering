import XCTest
@testable import RazerPink

final class RazerProtocolTests: XCTestCase {
    func testBrightnessReportClampsAndEncodesPercent() {
        let report = RazerProtocol.setBrightness(75)
        XCTAssertEqual(report.count, 90)
        XCTAssertEqual(Array(report[1...8]), [0x3F, 0, 0, 0, 3, 0x0F, 0x04, 0x01])
        XCTAssertEqual(report[10], 0xBF)
        XCTAssertEqual(report[88], report[2..<88].reduce(0, ^))
        XCTAssertEqual(RazerProtocol.setBrightness(150)[10], 255)
        XCTAssertEqual(RazerProtocol.setBrightness(-1)[10], 0)
    }

    func testStaticPinkReportEncodesExtendedStaticEffect() {
        let report = RazerProtocol.setStaticColor(red: 0xFF, green: 0x69, blue: 0xB4)
        XCTAssertEqual(report[5], 6)
        XCTAssertEqual(Array(report[6...13]), [0x0F, 0x02, 0x01, 0x00, 0x01, 0xFF, 0x69, 0xB4])
        XCTAssertEqual(report[88], report[2..<88].reduce(0, ^))
    }

    func testControllerSendsSoftwareModeThenBrightnessThenPink() throws {
        let transport = RecordingTransport()
        try RazerController(transport: transport).applyPink(brightness: 75)
        XCTAssertEqual(transport.reports.count, 3)
        XCTAssertEqual(transport.reports[0][6...7], [0x00, 0x04])
        XCTAssertEqual(transport.reports[1][6...7], [0x0F, 0x04])
        XCTAssertEqual(transport.reports[2][6...7], [0x0F, 0x02])
    }
}

private final class RecordingTransport: FeatureReportTransport {
    private(set) var reports: [[UInt8]] = []
    func send(_ report: [UInt8]) throws { reports.append(report) }
}
