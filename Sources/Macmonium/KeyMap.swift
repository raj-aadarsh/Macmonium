import Carbon.HIToolbox

/// The harmonium's keys: the bottom letter row, Z to "," — one octave, Sa to high Sa.
enum KeyMap {
    /// The Mac keys, left to right.
    private static let keys = [kVK_ANSI_Z, kVK_ANSI_X, kVK_ANSI_C, kVK_ANSI_V,
                               kVK_ANSI_B, kVK_ANSI_N, kVK_ANSI_M, kVK_ANSI_Comma]
    /// What's printed on each on-screen key.
    static let labels = ["Z", "X", "C", "V", "B", "N", "M", ","]
    /// The pitch of each key (MIDI): C4 D4 E4 F4 G4 A4 B4 C5.
    static let pitches = [60, 62, 64, 65, 67, 69, 71, 72]
    static let noteCount = pitches.count

    /// The note (0 = Sa … 7 = high Sa) each key code plays.
    static let notes: [UInt16: Int] = {
        var map: [UInt16: Int] = [:]
        for (i, key) in keys.enumerated() { map[UInt16(key)] = i }
        return map
    }()
}

/// Note names, in sargam and as Western letters.
enum Notes {
    private static let swaras = ["Sa", "Re", "Ga", "Ma", "Pa", "Dha", "Ni", "Sa"]
    private static let names = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]

    static func swara(_ note: Int) -> String { swaras[note] }
    static func name(_ note: Int) -> String { names[note] }
    static func isSa(_ note: Int) -> Bool { note == 0 || note == 7 }
    /// High Sa (taar saptak), written with a dot above.
    static func isHigh(_ note: Int) -> Bool { note == 7 }
}
