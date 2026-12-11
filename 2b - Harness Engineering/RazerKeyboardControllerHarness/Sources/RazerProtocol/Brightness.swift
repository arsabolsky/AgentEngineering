public enum Brightness {
    /// 0–100 % → 0–255, rounded half away from zero. Returns nil outside 0...100.
    public static func byte(fromPercent percent: Int) -> UInt8? {
        guard (0...100).contains(percent) else { return nil }
        return UInt8((Double(percent) * 255.0 / 100.0).rounded())
    }

    public static func percent(fromByte byte: UInt8) -> Int {
        Int((Double(byte) * 100.0 / 255.0).rounded())
    }
}
