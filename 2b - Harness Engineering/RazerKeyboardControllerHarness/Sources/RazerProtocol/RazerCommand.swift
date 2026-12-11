/// Extended-matrix commands used by openrazer for the Cynosa Chroma (transaction id 0x3F).
public enum RazerCommand {
    public static func staticColor(_ color: RGB) -> RazerReport {
        RazerReport(transactionID: RazerConstants.transactionID, dataSize: 0x09,
                    commandClass: 0x0F, commandID: 0x02,
                    arguments: [RazerConstants.varStore, RazerConstants.backlightLED,
                                0x01, 0x00, 0x00, 0x01, color.r, color.g, color.b])
    }

    public static func brightness(_ level: UInt8) -> RazerReport {
        RazerReport(transactionID: RazerConstants.transactionID, dataSize: 0x03,
                    commandClass: 0x0F, commandID: 0x04,
                    arguments: [RazerConstants.varStore, RazerConstants.backlightLED, level])
    }
}
