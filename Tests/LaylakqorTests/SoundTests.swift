import AVFoundation
import XCTest
@testable import Laylakqor

final class SoundTests: XCTestCase {
    private func rms<S: Collection>(_ samples: S) -> Float where S.Element == Float {
        (samples.reduce(0) { $0 + $1 * $1 } / Float(samples.count)).squareRoot()
    }

    private func peak(_ samples: [Float]) -> Float { samples.map(abs).max() ?? 0 }

    func testAChimeRingsAndDiesAway() {
        let s = Synth.samples(.chime(frequency: 1046.5, loudness: 1))
        XCTAssert((Int(0.8 * Synth.sampleRate)...Int(2 * Synth.sampleRate)).contains(s.count), "\(s.count)")
        XCTAssertLessThanOrEqual(peak(s), Synth.peak + 1e-4)
        let tenth = s.count / 10
        XCTAssertGreaterThan(rms(s.prefix(tenth)), 0.02)
        XCTAssertLessThan(rms(s.suffix(tenth)), 0.05 * rms(s.prefix(tenth)))
    }

    func testAQuietChimeIsQuieter() {
        let loud = peak(Synth.samples(.chime(frequency: 1046.5, loudness: 1)))
        let quiet = peak(Synth.samples(.chime(frequency: 1046.5, loudness: 0.3)))
        XCTAssertLessThan(quiet, loud * 0.5)
    }

    func testEveryToneIsAudibleAndUnclipped() {
        for tone in [Tone.whoosh, .splat(big: true), .splat(big: false), .puff] {
            let s = Synth.samples(tone)
            XCTAssertFalse(s.isEmpty, "\(tone)")
            XCTAssertGreaterThan(peak(s), 0.01, "\(tone)")
            XCTAssertLessThanOrEqual(peak(s), Synth.peak + 1e-4, "\(tone)")
        }
    }

    /// Headphones plugged in or out reconfigure the engine and stop it: the next sound starts it again.
    func testTheEngineRecoversFromADeviceChange() throws {
        let saved = Preferences.sounds
        defer { Preferences.sounds = saved }
        Preferences.sounds = true
        let sounds = Sounds()
        sounds.play(.chime(frequency: 1046.5, loudness: 0.01))
        try XCTSkipUnless(sounds.isRunning, "no audio output here")
        let engine = try XCTUnwrap(Mirror(reflecting: sounds).children.first { $0.label == "engine" }?.value as? AVAudioEngine)
        NotificationCenter.default.post(name: .AVAudioEngineConfigurationChange, object: engine)
        RunLoop.main.run(until: Date() + 0.2)
        XCTAssertFalse(sounds.isRunning)
        sounds.play(.chime(frequency: 1046.5, loudness: 0.01))
        XCTAssertTrue(sounds.isRunning)
    }

    func testNothingPlaysWithSoundsOff() {
        let saved = Preferences.sounds
        defer { Preferences.sounds = saved }
        Preferences.sounds = false
        let sounds = Sounds()
        sounds.play(.puff)
        XCTAssertFalse(sounds.isRunning)
    }

    func testManyVoicesTogetherNeverClip() {
        XCTAssertEqual(Sounds.mixGains([1]), [1])
        let eight = Sounds.mixGains(Array(repeating: 1, count: 8))
        XCTAssertLessThanOrEqual(eight.reduce(0, +) * Synth.peak, 1)
        XCTAssertEqual(Set(eight).count, 1)
    }

    func testAStillRingingVoiceIsntCutOff() {
        // Free voices first; then the oldest, only once it has mostly rung out; otherwise none.
        XCTAssertEqual(Sounds.voice(starts: [0.9, nil, 0.95], now: 1), 1)
        XCTAssertEqual(Sounds.voice(starts: [0.2, 0.9, 0.95], now: 1), 0)
        XCTAssertNil(Sounds.voice(starts: [0.8, 0.9, 0.95], now: 1))
        XCTAssertEqual(Sounds.voice(starts: [-1, 0.9, 0.95], now: 1), 0)
    }
}
