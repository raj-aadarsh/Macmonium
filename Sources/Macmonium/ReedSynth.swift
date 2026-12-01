import AVFoundation

/// The harmonium's sound, made entirely in code — no recordings.
///
/// Every note has three free reeds, like a real harmonium: the main reed, a twin
/// tuned a hair sharp (which gives that gentle, shimmering beat) and a softer reed an
/// octave below for body. The air in the bellows sets how loud and how bright it is.
final class ReedVoices: @unchecked Sendable {
    static let noteCount = KeyMap.noteCount
    private static let size = 2048
    private static let mask = size - 1
    private static let lowestTableNote = KeyMap.pitches.min()! - 12   // the bass reeds sound an octave lower
    private static let tableCount = KeyMap.pitches.max()! - lowestTableNote + 1

    let sampleRate: Double

    // Written on the main thread, read by the audio thread (single aligned floats).
    private let gates = UnsafeMutablePointer<Float>.allocate(capacity: noteCount)
    private let airTarget = UnsafeMutablePointer<Float>.allocate(capacity: 1)

    // Used only by the audio thread.
    private let soft: UnsafeMutablePointer<Float>
    private let bright: UnsafeMutablePointer<Float>
    private let env = UnsafeMutablePointer<Float>.allocate(capacity: noteCount)
    private let phase = UnsafeMutablePointer<Double>.allocate(capacity: noteCount * 3)
    private let step = UnsafeMutablePointer<Double>.allocate(capacity: noteCount * 3)
    private let attack = UnsafeMutablePointer<Float>.allocate(capacity: noteCount)
    private let panL = UnsafeMutablePointer<Float>.allocate(capacity: noteCount)
    private let panR = UnsafeMutablePointer<Float>.allocate(capacity: noteCount)
    private let active = UnsafeMutablePointer<Int>.allocate(capacity: noteCount)
    private let mainTable = UnsafeMutablePointer<Int>.allocate(capacity: noteCount)
    private let bassTable = UnsafeMutablePointer<Int>.allocate(capacity: noteCount)
    private let release: Float
    private let airGlide: Float
    private let breathLow: Float
    private let breathHigh: Float
    private var air: Float = 0
    private var seed: UInt32 = 0x2545_F491
    private var lowState: Float = 0
    private var highState: Float = 0

    init(sampleRate: Double) {
        self.sampleRate = sampleRate
        let total = Self.tableCount * Self.size
        soft = .allocate(capacity: total)
        soft.initialize(repeating: 0, count: total)
        bright = .allocate(capacity: total)
        bright.initialize(repeating: 0, count: total)
        gates.initialize(repeating: 0, count: Self.noteCount)
        airTarget.initialize(to: 0)
        env.initialize(repeating: 0, count: Self.noteCount)
        phase.initialize(repeating: 0, count: Self.noteCount * 3)
        step.initialize(repeating: 0, count: Self.noteCount * 3)
        active.initialize(repeating: 0, count: Self.noteCount)
        release = Float(1 - exp(-1 / (0.07 * sampleRate)))
        airGlide = Float(1 - exp(-1 / (0.04 * sampleRate)))
        breathLow = Float(1 - exp(-2 * Double.pi * 5000 / sampleRate))
        breathHigh = Float(1 - exp(-2 * Double.pi * 1200 / sampleRate))

        let sine = (0..<Self.size).map { Float(sin(2 * Double.pi * Double($0) / Double(Self.size))) }
        for t in 0..<Self.tableCount {
            let f0 = Self.frequency(Self.lowestTableNote + t)
            Self.fill(soft + t * Self.size, f0: f0, bright: false, sampleRate: sampleRate, sine: sine)
            Self.fill(bright + t * Self.size, f0: f0, bright: true, sampleRate: sampleRate, sine: sine)
        }

        let twinRatio = pow(2, 4.0 / 1200)   // the twin reed sits 4 cents sharp
        let perSample = Double(Self.size) / sampleRate
        for n in 0..<Self.noteCount {
            let midi = KeyMap.pitches[n]
            mainTable[n] = midi - Self.lowestTableNote
            bassTable[n] = midi - 12 - Self.lowestTableNote
            let f = Self.frequency(midi)
            step[n * 3] = f * perSample
            step[n * 3 + 1] = f * twinRatio * perSample
            step[n * 3 + 2] = f / 2 * perSample
            phase[n * 3 + 1] = Double(Self.size) * 0.37   // reeds start out of step with each other
            phase[n * 3 + 2] = Double(Self.size) * 0.71
            let position = Double(n) / Double(Self.noteCount - 1)
            attack[n] = Float(1 - exp(-1 / ((0.045 - 0.022 * position) * sampleRate)))   // low reeds speak a little slower
            let pan = (position - 0.5) * 0.5                                               // low notes slightly left, high slightly right
            panL[n] = Float(cos((pan + 1) * Double.pi / 4))
            panR[n] = Float(sin((pan + 1) * Double.pi / 4))
        }
    }

    deinit {
        [gates, airTarget, soft, bright, env, attack, panL, panR].forEach { $0.deallocate() }
        phase.deallocate()
        step.deallocate()
        active.deallocate()
        mainTable.deallocate()
        bassTable.deallocate()
    }

    private static func frequency(_ midi: Int) -> Double { 440 * pow(2, Double(midi - 69) / 12) }

    /// One cycle of a reed's tone. "Bright" is the full, buzzy reed of a well-pumped
    /// harmonium; "soft" is the mellow tone it has with little air.
    private static func fill(_ table: UnsafeMutablePointer<Float>, f0: Double, bright: Bool, sampleRate: Double, sine: [Float]) {
        let limit = min(16_000, sampleRate * 0.45)
        let count = max(1, min(64, Int(limit / f0)))
        func bump(_ f: Double, at centre: Double, width: Double) -> Double {
            let x = log2(f / centre)
            return exp(-x * x / (2 * width * width))
        }
        for h in 1...count {
            let f = Double(h) * f0
            var a: Double
            if bright {
                a = pow(Double(h), -0.85)
                a *= 1 + 1.4 * bump(f, at: 1250, width: 0.5) + 0.6 * bump(f, at: 2900, width: 0.35)   // the reed chamber's nasal ring
                a /= 1 + pow(f / 5500, 2)
                if h == 1 { a *= 0.8 }
            } else {
                a = pow(Double(h), -1.6)
                a *= 1 + 0.6 * bump(f, at: 1000, width: 0.5)
                a /= 1 + pow(f / 2200, 2)
            }
            let edge = f / limit
            if edge > 0.8 { a *= max(0, (1 - edge) / 0.2) }
            if a < 1e-5 { continue }
            let amp = Float(a)
            var index = (h &* 7919 &+ h &* h &* 104_729) & mask   // a fixed, irregular phase per harmonic
            for i in 0..<size {
                table[i] += amp * sine[index]
                index = (index + h) & mask
            }
        }
        var power: Float = 0
        for i in 0..<size { power += table[i] * table[i] }
        let rms = (power / Float(size)).squareRoot()
        if rms > 0 {
            let k = 0.3 / rms
            for i in 0..<size { table[i] *= k }
        }
    }

    // MARK: - Control (main thread)

    func setGate(_ note: Int, on: Bool) {
        guard note >= 0 && note < Self.noteCount else { return }
        gates[note] = on ? 1 : 0
    }

    func setAir(_ value: Double) { airTarget.pointee = Float(min(1, max(0, value))) }

    func silence() {
        for n in 0..<Self.noteCount { gates[n] = 0 }
        airTarget.pointee = 0
    }

    // MARK: - Audio thread

    func makeSourceNode(format: AVAudioFormat) -> AVAudioSourceNode {
        AVAudioSourceNode(format: format) { [self] _, _, frameCount, bufferList in
            let buffers = UnsafeMutableAudioBufferListPointer(bufferList)
            guard buffers.count >= 2,
                  let left = buffers[0].mData?.assumingMemoryBound(to: Float.self),
                  let right = buffers[1].mData?.assumingMemoryBound(to: Float.self) else { return noErr }
            render(frames: Int(frameCount), left: left, right: right)
            return noErr
        }
    }

    func render(frames: Int, left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>) {
        var count = 0
        for n in 0..<Self.noteCount where gates[n] > 0.5 || env[n] > 0 {
            active[count] = n
            count += 1
        }
        let target = airTarget.pointee
        let size = Double(Self.size)
        for frame in 0..<frames {
            air += (target - air) * airGlide
            let loud = air * (2 - air)
            var l: Float = 0
            var r: Float = 0
            var sounding: Float = 0
            for k in 0..<count {
                let n = active[k]
                var e = env[n]
                if gates[n] > 0.5 {
                    e += (1 - e) * attack[n]
                } else if e > 0 {
                    e -= e * release
                    if e < 0.0001 { e = 0 }
                }
                env[n] = e
                if e == 0 { continue }
                let p = n * 3
                let main = reed(mainTable[n], phase[p])
                let twin = reed(mainTable[n], phase[p + 1])
                let bass = reed(bassTable[n], phase[p + 2])
                for j in p..<(p + 3) {
                    phase[j] += step[j]
                    if phase[j] >= size { phase[j] -= size }
                }
                let v = (main + 0.7 * twin + 0.45 * bass) * e
                l += v * panL[n]
                r += v * panR[n]
                sounding += e
            }
            // A faint breath of air rushing through the reeds.
            seed = seed &* 1_664_525 &+ 1_013_904_223
            let white = Float(Int32(bitPattern: seed)) * (1 / 2_147_483_648)
            lowState += (white - lowState) * breathLow
            highState += (lowState - highState) * breathHigh
            let breath = (lowState - highState) * 0.05 * min(sounding, 3)
            left[frame] = tanhf((l + breath) * loud * 0.6)
            right[frame] = tanhf((r + breath) * loud * 0.6)
        }
    }

    /// Reads a reed's tone at a point in its cycle; more air makes it brighter.
    @inline(__always) private func reed(_ table: Int, _ position: Double) -> Float {
        let i = Int(position)
        let frac = Float(position - Double(i))
        let base = table * Self.size
        let a = base + i
        let b = base + ((i + 1) & Self.mask)
        let s = soft[a] + (soft[b] - soft[a]) * frac
        let br = bright[a] + (bright[b] - bright[a]) * frac
        return s + (br - s) * air
    }
}

/// Plays the reeds through the Mac's speakers with a touch of room echo.
/// It never touches the Mac's volume: it plays at whatever level the Mac is set to.
@MainActor
final class ReedSynth {
    private let engine = AVAudioEngine()
    private let room = AVAudioUnitReverb()
    private var voices: ReedVoices?
    private var wantsRunning = false
    private var pendingStop: DispatchWorkItem?
    private var observer: NSObjectProtocol?

    /// Builds the sound (the first time) and starts the audio. False if there's no audio output.
    func start() -> Bool {
        pendingStop?.cancel()
        pendingStop = nil
        if voices == nil { build() }
        wantsRunning = true
        if !engine.isRunning {
            do { try engine.start() } catch {
                wantsRunning = false
                return false
            }
        }
        return true
    }

    /// Lets the notes die away, then shuts the audio down.
    func stop() {
        voices?.silence()
        wantsRunning = false
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self, !self.wantsRunning else { return }
                self.engine.stop()
            }
        }
        pendingStop = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: work)
    }

    func setGate(_ note: Int, on: Bool) { voices?.setGate(note, on: on) }
    func setAir(_ air: Double) { voices?.setAir(air) }

    private func build() {
        let hardwareRate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        let rate = hardwareRate > 0 ? hardwareRate : 48_000
        let voices = ReedVoices(sampleRate: rate)
        self.voices = voices
        guard let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 2) else { return }
        let source = voices.makeSourceNode(format: format)
        room.loadFactoryPreset(.mediumRoom)
        room.wetDryMix = 18
        engine.attach(source)
        engine.attach(room)
        engine.connect(source, to: room, format: format)
        engine.connect(room, to: engine.mainMixerNode, format: format)
        engine.prepare()
        // Headphones plugged in or out: carry on playing through the new output.
        observer = NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.wantsRunning, !self.engine.isRunning else { return }
                try? self.engine.start()
            }
        }
    }
}
