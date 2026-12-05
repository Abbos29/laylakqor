import AVFoundation
import QuartzCore

/// The few sounds the app makes, all in answer to something the user touched.
enum Tone: Hashable {
    /// A glass bulb of the garland tapped; `loudness` from 0 to 1 follows how hard.
    case chime(frequency: Double, loudness: Float)
    /// A snowball flying past.
    case whoosh
    /// A snowball bursting against the glass: the snowman's, coming at the viewer, is big.
    case splat(big: Bool)
    /// A snowball striking the snowman.
    case puff
}

/// Every sound is made here from sine waves and noise, so no recording of anyone else's is needed.
enum Synth {
    static let sampleRate: Double = 44_100
    /// The loudest any sound gets: about as loud as the system's alert played at 0.4.
    static let peak: Float = 0.3

    static func samples(_ tone: Tone) -> [Float] {
        switch tone {
        case .chime(let frequency, let loudness): chime(frequency, loudness: max(0, min(1, loudness)))
        case .whoosh: whoosh()
        case .splat(let big): splat(big: big)
        case .puff: puff()
        }
    }

    /// Struck glass: a few partials that aren't whole multiples of the note, the higher ones dying sooner, after a tick.
    private static func chime(_ frequency: Double, loudness: Float) -> [Float] {
        let partials: [(ratio: Double, level: Double, decay: Double)] = [(1, 1, 0.38), (2.32, 0.5, 0.22), (4.25, 0.28, 0.12), (6.63, 0.15, 0.07)]
        var noise = Noise(seed: UInt64(frequency * 1000))
        let samples = (0..<count(1.4)).map { n -> Float in
            let t = Double(n) / sampleRate
            var value: Double = 0
            for partial in partials {
                let phase: Double = 2 * .pi * frequency * partial.ratio * t
                value += partial.level * exp(-t / partial.decay) * sin(phase)
            }
            if t < 0.005 { value += 0.3 * Double(noise.next()) * (1 - t / 0.005) }
            return Float(value)
        }
        return normalized(faded(samples), to: peak * loudness)
    }

    /// Air rushing past: noise through a band that rises and falls away.
    private static func whoosh() -> [Float] {
        let length = count(0.25)
        var noise = Noise(seed: 7)
        var band = Resonator()
        let samples = (0..<length).map { n -> Float in
            let share = Double(n) / Double(length)
            band.tune(to: 600 + 1400 * share, sharpness: 4)
            return band.filter(noise.next()) * Float(pow(sin(.pi * share), 2))
        }
        return normalized(samples, to: peak * 0.6)
    }

    /// A dull thump with a crunch of grains in it; a big one lasts longer and hits harder.
    private static func splat(big: Bool) -> [Float] {
        let length = count(big ? 0.45 : 0.25)
        let decay = big ? 0.12 : 0.06
        var noise = Noise(seed: big ? 11 : 13)
        var low: Double = 0
        var crunch: Double = 0
        let samples = (0..<length).map { n -> Float in
            let t = Double(n) / sampleRate
            low += (Double(noise.next()) - low) * 0.06
            if noise.next() > 0.995 { crunch = Double(noise.next()) }
            crunch *= 0.93
            let body = low * min(1, t / 0.003) * exp(-t / decay) * 6
            return Float(body + crunch * 0.4 * exp(-t / (decay * 2)))
        }
        return normalized(faded(samples), to: big ? peak : peak * 0.7)
    }

    /// A soft burst of powder.
    private static func puff() -> [Float] {
        let length = count(0.15)
        var noise = Noise(seed: 17)
        var low: Double = 0
        let samples = (0..<length).map { n -> Float in
            let share = Double(n) / Double(length)
            low += (Double(noise.next()) - low) * 0.2
            return Float(low * sin(.pi * share))
        }
        return normalized(samples, to: peak * 0.5)
    }

    private static func count(_ seconds: Double) -> Int { Int(seconds * sampleRate) }

    /// The last 50 ms taper to silence, so nothing ends in a click.
    private static func faded(_ samples: [Float]) -> [Float] {
        let tail = min(samples.count, count(0.05))
        var samples = samples
        for k in 0..<tail { samples[samples.count - 1 - k] *= Float(k) / Float(tail) }
        return samples
    }

    private static func normalized(_ samples: [Float], to level: Float) -> [Float] {
        let top = samples.map(abs).max() ?? 0
        guard top > 0 else { return samples }
        return samples.map { $0 / top * level }
    }
}

/// The same noise for a sound every time it is made.
private struct Noise {
    private var state: UInt64

    init(seed: UInt64) { state = seed | 1 }

    /// From -1 to 1.
    mutating func next() -> Float {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return Float(state >> 40) / Float(1 << 23) - 1
    }
}

/// A two-pole band-pass filter.
private struct Resonator {
    private var a1 = 0.0, a2 = 0.0, gain = 0.0
    private var y1 = 0.0, y2 = 0.0

    mutating func tune(to frequency: Double, sharpness: Double) {
        let r = exp(-.pi * frequency / sharpness / Synth.sampleRate)
        a1 = 2 * r * cos(2 * .pi * frequency / Synth.sampleRate)
        a2 = -r * r
        gain = 1 - r
    }

    mutating func filter(_ x: Float) -> Float {
        let y = gain * Double(x) + a1 * y1 + a2 * y2
        y2 = y1
        y1 = y
        return Float(y)
    }
}

/// Plays tones through a few voices of its own; the engine runs only while there is something to hear.
final class Sounds {
    static let shared = Sounds()
    private static let voices = 12
    private static let quietAfter: TimeInterval = 10
    /// How long a chime rings, the longest sound.
    private static let ringing: TimeInterval = 1.4
    /// A voice still ringing is given to a new sound only after this long, so it is not cut off loud.
    private static let stealAfter: TimeInterval = 0.4
    /// All the voices together are kept at most this many times as loud as one at full strength, so they never clip.
    private static let headroom: Float = 3

    /// How loud to play voices of these strengths together: as they are, unless all of them would add up past the
    /// headroom, when all are turned down alike.
    static func mixGains(_ levels: [Float]) -> [Float] {
        let total = levels.reduce(0, +)
        let scale = total > headroom ? headroom / total : 1
        return levels.map { $0 * scale }
    }

    /// The voice for a new sound, by when each started: a free one, else the oldest once it has mostly rung out, else
    /// none, and the sound is let go.
    static func voice(starts: [TimeInterval?], now: TimeInterval) -> Int? {
        if let free = starts.firstIndex(where: { $0.map { now - $0 >= ringing } ?? true }) { return free }
        guard let oldest = starts.indices.min(by: { starts[$0]! < starts[$1]! }), now - starts[oldest]! >= stealAfter else { return nil }
        return oldest
    }

    private let engine = AVAudioEngine()
    private let format = AVAudioFormat(standardFormatWithSampleRate: Synth.sampleRate, channels: 1)!
    private var players: [AVAudioPlayerNode] = []
    private var starts: [TimeInterval?] = Array(repeating: nil, count: Sounds.voices)
    private var levels: [Float] = Array(repeating: 0, count: Sounds.voices)
    private var buffers: [Tone: AVAudioPCMBuffer] = [:]
    private var quiet: Timer?
    private var observer: NSObjectProtocol?

    var isRunning: Bool { engine.isRunning }

    init() {
        // Headphones plugged in or out stop the engine; the next sound starts it again on the new device.
        observer = NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            self?.stop()
        }
    }

    deinit {
        observer.map(NotificationCenter.default.removeObserver)
    }

    func play(_ tone: Tone) {
        guard Preferences.sounds else { return }
        // Chimes are made once per note at full strength, and played softer.
        var volume: Float = 1
        var key = tone
        if case .chime(let frequency, let loudness) = tone {
            volume = max(0, min(1, loudness))
            key = .chime(frequency: frequency, loudness: 1)
        }
        guard let buffer = buffer(for: key) else { return }
        if players.isEmpty {
            for _ in 0..<Self.voices {
                let player = AVAudioPlayerNode()
                engine.attach(player)
                engine.connect(player, to: engine.mainMixerNode, format: format)
                players.append(player)
            }
        }
        if !engine.isRunning {
            do { try engine.start() } catch { return }
        }
        let now = CACurrentMediaTime()
        guard let voice = Self.voice(starts: starts, now: now) else { return }
        starts[voice] = now
        levels[voice] = volume
        let player = players[voice]
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !player.isPlaying { player.play() }
        // Louder together than the headroom, every voice still ringing is turned down alike.
        let ringing = starts.indices.filter { starts[$0].map { now - $0 < Self.ringing } ?? false }
        for (k, gain) in zip(ringing, Self.mixGains(ringing.map { levels[$0] })) { players[k].volume = gain }
        quiet?.invalidate()
        let timer = Timer(timeInterval: Self.quietAfter, repeats: false) { [weak self] _ in self?.stop() }
        RunLoop.main.add(timer, forMode: .common)
        quiet = timer
    }

    private func stop() {
        quiet?.invalidate()
        quiet = nil
        players.forEach { $0.stop() }
        starts = Array(repeating: nil, count: Self.voices)
        engine.stop()
    }

    private func buffer(for tone: Tone) -> AVAudioPCMBuffer? {
        if let buffer = buffers[tone] { return buffer }
        let samples = Synth.samples(tone)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0] else { return nil }
        samples.withUnsafeBufferPointer { channel.update(from: $0.baseAddress!, count: samples.count) }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        buffers[tone] = buffer
        return buffer
    }
}
