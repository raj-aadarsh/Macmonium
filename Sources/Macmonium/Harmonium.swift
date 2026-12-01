import Foundation
import Observation

/// Turns the MacBook into a harmonium: the lid is the bellows, the keyboard is the keys.
///
/// Rocking the lid pumps air into the bellows. Air slowly leaks away, and every note
/// you hold uses some up — so, like a real harmonium, you keep pumping while you play.
/// The more air, the louder and brighter the reeds.
@Observable @MainActor
final class Harmonium {
    /// On between Start and Stop.
    private(set) var isPlaying = false
    /// Notes being held right now (0 = C3 … 31 = G5).
    private(set) var pressed: Set<Int> = []
    /// Air in the bellows, 0…1.
    private(set) var air: Double = 0
    /// How far the lid is open, in degrees (read only while playing).
    private(set) var lidAngle: Int?
    /// True while the lid is being rocked.
    private(set) var pumping = false
    /// Goes up when a key is pressed before Start, so the Start button can give a little nudge.
    private(set) var startNudges = 0
    /// Whether the Macmonium window has the keyboard.
    private(set) var isFocused = true
    /// Whether this Mac has a lid sensor to pump with. Without one the bellows simply stay full.
    private(set) var hasLidSensor = LidSensor.isAvailable

    @ObservationIgnored private let synth = ReedSynth()
    @ObservationIgnored private let lid = LidSensor()
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var holds: [Int: Int] = [:]          // note → how many keys hold it
    @ObservationIgnored private var keysDown: [UInt16: Int] = [:]    // key code → note
    @ObservationIgnored private var mouseNotes: Set<Int> = []
    @ObservationIgnored private var level: Double = 0                // exact air level
    @ObservationIgnored private var anchor: Int?
    @ObservationIgnored private var strokes: [(time: TimeInterval, degrees: Double)] = []
    @ObservationIgnored private var pumpSpeed: Double = 0            // degrees per second
    @ObservationIgnored private var lastTick: TimeInterval = 0

    // How the bellows feel.
    private static let fillPerDegree = 0.015   // air added for each degree the lid moves
    private static let leak = 0.05             // air lost per second, even in silence
    private static let usePerNote = 0.22       // air used per second by each held note
    private static let strokeWindow = 0.35     // seconds of lid movement used to judge pumping
    private static let startingAir = 0.6       // a little air to begin with

    // MARK: - Start / Stop

    func toggle() { isPlaying ? stop() : start() }

    func start() {
        guard !isPlaying, synth.start() else { return }
        if hasLidSensor && !lid.open() { hasLidSensor = false }
        anchor = lid.angle()
        lidAngle = anchor
        strokes = []
        pumpSpeed = 0
        level = hasLidSensor ? Self.startingAir : 1
        air = level
        synth.setAir(level)
        lastTick = ProcessInfo.processInfo.systemUptime
        let t = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        isPlaying = true
    }

    func stop() {
        guard isPlaying else { return }
        timer?.invalidate()
        timer = nil
        releaseAll()
        synth.stop()
        lid.close()
        isPlaying = false
        level = 0
        air = 0
        pumping = false
        lidAngle = nil
    }

    func setFocused(_ focused: Bool) {
        isFocused = focused
        if !focused { releaseAll() }
    }

    // MARK: - Keys

    /// A Mac key went down. Returns true if it's one of the harmonium's keys.
    func keyDown(_ code: UInt16) -> Bool {
        guard let note = KeyMap.notes[code] else { return false }
        guard isPlaying else {
            startNudges += 1
            return true
        }
        if keysDown[code] == nil {
            keysDown[code] = note
            hold(note)
        }
        return true
    }

    /// A Mac key came up. Returns true if it's one of the harmonium's keys.
    func keyUp(_ code: UInt16) -> Bool {
        guard let note = keysDown.removeValue(forKey: code) else { return KeyMap.notes[code] != nil }
        letGo(note)
        return true
    }

    /// Playing the on-screen keys with the mouse or trackpad.
    func mouseDown(_ note: Int) {
        guard mouseNotes.insert(note).inserted else { return }
        if isPlaying { hold(note) } else { startNudges += 1 }
    }

    func mouseUp(_ note: Int) {
        guard mouseNotes.remove(note) != nil else { return }
        letGo(note)
    }

    func releaseAll() {
        for note in holds.keys { synth.setGate(note, on: false) }
        holds = [:]
        keysDown = [:]
        mouseNotes = []
        if !pressed.isEmpty { pressed = [] }
    }

    private func hold(_ note: Int) {
        holds[note, default: 0] += 1
        if holds[note] == 1 {
            synth.setGate(note, on: true)
            pressed.insert(note)
        }
    }

    private func letGo(_ note: Int) {
        guard let count = holds[note] else { return }
        if count > 1 {
            holds[note] = count - 1
            return
        }
        holds[note] = nil
        synth.setGate(note, on: false)
        pressed.remove(note)
    }

    // MARK: - Bellows

    /// 60 times a second: read the lid, work out how hard it's being pumped, update the air.
    private func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = min(0.1, max(0, now - lastTick))
        lastTick = now

        if hasLidSensor, let angle = lid.angle() {
            if angle != lidAngle { lidAngle = angle }
            if let last = anchor {
                let moved = abs(angle - last)
                if moved >= 2 {   // ignore the sensor's 1° wobble
                    strokes.append((now, Double(moved)))
                    anchor = angle
                }
            } else {
                anchor = angle
            }
        }
        strokes.removeAll { now - $0.time > Self.strokeWindow }
        let speed = strokes.reduce(0) { $0 + $1.degrees } / Self.strokeWindow
        pumpSpeed += (speed - pumpSpeed) * min(1, dt * 10)

        if hasLidSensor {
            let use = Self.leak + Self.usePerNote * Double(holds.count)
            level += dt * (pumpSpeed * Self.fillPerDegree - level * use)
            level = min(1, max(0, level))
        } else {
            level = 1
        }
        synth.setAir(level)

        if abs(level - air) > 0.003 || (level == 0 && air != 0) || (level == 1 && air != 1) { air = level }
        let isPumping = pumpSpeed > 6
        if isPumping != pumping { pumping = isPumping }
    }
}
