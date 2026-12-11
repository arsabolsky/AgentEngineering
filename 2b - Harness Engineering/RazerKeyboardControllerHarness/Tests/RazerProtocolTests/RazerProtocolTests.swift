import Testing
@testable import RazerProtocol

/// Builds a 90-byte frame that is zero except for the given offsets.
func frame(_ set: [Int: UInt8]) -> [UInt8] {
    var f = [UInt8](repeating: 0, count: 90)
    for (i, v) in set { f[i] = v }
    return f
}

let pinkStaticVector = frame([1: 0x3F, 5: 0x09, 6: 0x0F, 7: 0x02, 8: 0x01, 9: 0x05, 10: 0x01,
                              13: 0x01, 14: 0xFF, 15: 0x14, 16: 0x93, 88: 0x78])
let brightness255Vector = frame([1: 0x3F, 5: 0x03, 6: 0x0F, 7: 0x04, 8: 0x01, 9: 0x05, 10: 0xFF, 88: 0xF3])

@Suite struct RGBTests {
    @Test func pinkIsDeepPink() {
        #expect(RGB.pink == RGB(r: 255, g: 20, b: 147))
        #expect(RGB.pink.hexString == "#FF1493")
    }
    @Test(arguments: ["#FF1493", "FF1493", "ff1493", " #ff1493 "])
    func parsesHex(_ s: String) { #expect(RGB(hex: s) == RGB.pink) }
    @Test(arguments: ["", "#FFF", "FF14933", "GG1493", "+F1493", "#FF 493"])
    func rejectsBadHex(_ s: String) { #expect(RGB(hex: s) == nil) }
}

@Suite struct BrightnessTests {
    @Test func percentToByte() {
        #expect(Brightness.byte(fromPercent: 0) == 0)
        #expect(Brightness.byte(fromPercent: 50) == 128)
        #expect(Brightness.byte(fromPercent: 100) == 255)
        #expect(Brightness.byte(fromPercent: -1) == nil)
        #expect(Brightness.byte(fromPercent: 101) == nil)
    }
    @Test func byteToPercent() {
        #expect(Brightness.percent(fromByte: 255) == 100)
        #expect(Brightness.percent(fromByte: 0) == 0)
        #expect(Brightness.percent(fromByte: 128) == 50)
    }
}

@Suite struct ReportTests {
    @Test func staticPinkMatchesReferenceVector() {
        #expect(RazerCommand.staticColor(.pink).bytes == pinkStaticVector)
    }
    @Test func brightness255MatchesReferenceVector() {
        #expect(RazerCommand.brightness(255).bytes == brightness255Vector)
    }
    @Test func crcXorsBytes2Through87() {
        var f = frame([0: 0xAA, 1: 0xBB, 2: 0x01, 87: 0x10, 88: 0x99, 89: 0x77])
        #expect(RazerReport.crc(f) == 0x11)
        f[0] = 0x00; f[1] = 0x00
        #expect(RazerReport.crc(f) == 0x11)
    }
    @Test func argumentsArePaddedTo80() {
        #expect(RazerCommand.brightness(1).arguments.count == 80)
    }
    @Test func parsingRoundTrips() {
        let r = RazerCommand.staticColor(.pink)
        #expect(RazerReport(parsing: r.bytes) == r)
    }
    @Test func parsingRejectsWrongLength() {
        #expect(RazerReport(parsing: []) == nil)
        #expect(RazerReport(parsing: [UInt8](repeating: 0, count: 91)) == nil)
    }
    @Test func remainingPacketsIsBigEndian() {
        let r = RazerReport(transactionID: 0x3F, remainingPackets: 0x0102, dataSize: 0,
                            commandClass: 0, commandID: 0, arguments: [])
        #expect(r.bytes[2] == 0x01 && r.bytes[3] == 0x02)
        #expect(RazerReport(parsing: r.bytes)?.remainingPackets == 0x0102)
    }
    @Test func responseStatus() {
        var r = RazerCommand.brightness(10)
        r.status = 0x02; #expect(r.responseStatus == .success); #expect(r.responseStatus?.isOK == true)
        r.status = 0x01; #expect(r.responseStatus?.isOK == true)
        r.status = 0x03; #expect(r.responseStatus == .failure); #expect(r.responseStatus?.isOK == false)
        r.status = 0x05; #expect(r.responseStatus == .notSupported)
        r.status = 0x99; #expect(r.responseStatus == nil)
    }
    @Test func hexString() {
        #expect([0x00, 0x3F, 0xFF].hexString == "00 3F FF")
    }
    @Test func productNames() {
        #expect(RazerConstants.productName(0x022A) == "Razer Cynosa Chroma")
        #expect(RazerConstants.productName(0x1234) == "Razer device 0x1234")
    }
}
