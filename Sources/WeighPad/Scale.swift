import Foundation
import Observation

/// The weighing: rest one finger on the trackpad, WeighPad zeroes itself once the finger
/// is still, then put the object on the pad and read the weight. Your finger's own press
/// is subtracted, so only the object counts.
@Observable @MainActor
final class Scale {
    enum Phase: Equatable {
        case off        // not weighing
        case waiting    // waiting for a finger
        case settling   // finger down, zeroing as soon as it's still
        case ready      // zeroed, waiting for something to weigh
        case weighing   // something's on the pad
    }

    private(set) var phase: Phase = .off
    /// Weight on the pad in grams, with the finger subtracted.
    private(set) var grams: Double = 0
    /// True when the reading has stopped moving.
    private(set) var isStable = false
    /// The last steady weight, kept on screen after the finger lifts.
    private(set) var lastWeight: Int?
    /// Where the finger is (0…1), for the trackpad drawing.
    private(set) var touch: CGPoint?
    /// Total force on the pad, for the glow in the drawing.
    private(set) var force: Double = 0
    let isAvailable = TrackpadForce.isAvailable

    var isOn: Bool { phase != .off }
    /// A finger is resting and zeroed. The buttons ignore clicks meanwhile, so the
    /// weight of the object (which can click the trackpad) never presses one.
    var isHolding: Bool { phase == .ready || phase == .weighing }
    static let tooHeavy = 400.0

    @ObservationIgnored private var baseline = 0.0
    @ObservationIgnored private var smoothed = 0.0
    @ObservationIgnored private var samples: [(time: TimeInterval, force: Double)] = []
    @ObservationIgnored private var lightSince: TimeInterval?
    @ObservationIgnored private var liftSince: TimeInterval?

    private static let settleTime = 0.6    // seconds of stillness needed to zero, and to call a reading stable
    private static let steadyBand = 3.0    // grams of wobble allowed while still
    private static let deadband = 1.0      // anything lighter shows as 0 g

    // MARK: - On / off

    func toggle() { isOn ? stop() : start() }

    func start() {
        guard !isOn, isAvailable else { return }
        TrackpadForce.shared.onReading = { [weak self] reading in self?.handle(reading) }
        guard TrackpadForce.shared.start() else { return }
        lastWeight = nil
        clear()
        phase = .waiting
    }

    func stop() {
        guard isOn else { return }
        TrackpadForce.shared.stop()
        clear()
        phase = .off
    }

    /// Only listens while WeighPad is the front app.
    func setActive(_ active: Bool) {
        guard isOn else { return }
        if active {
            TrackpadForce.shared.start()
        } else {
            TrackpadForce.shared.stop()
            clear()
            phase = .waiting
        }
    }

    /// Zero again with whatever is on the pad right now.
    func zero() {
        guard isOn, touch != nil else { return }
        baseline = force
        smoothed = 0
        grams = 0
        isStable = false
        phase = .ready
    }

    private func clear() {
        baseline = 0
        smoothed = 0
        grams = 0
        isStable = false
        samples = []
        lightSince = nil
        liftSince = nil
        touch = nil
        force = 0
    }

    // MARK: - Readings

    private func handle(_ reading: TrackpadForce.Reading) {
        guard isOn, phase != .off else { return }
        let now = ProcessInfo.processInfo.systemUptime

        guard reading.touches > 0 else {
            // Only count the finger as lifted once it's been gone for a moment, so a
            // split-second flicker in the touch doesn't spoil a weighing.
            if liftSince == nil { liftSince = now }
            guard let since = liftSince, now - since >= 0.12 else { return }
            // Finger lifted: keep the last steady weight on screen.
            if phase == .weighing, grams >= 1 { lastWeight = Int(grams.rounded()) }
            if phase != .waiting {
                clear()
                phase = .waiting
            }
            return
        }

        liftSince = nil
        let point = CGPoint(x: reading.x, y: reading.y)
        if touch.map({ abs($0.x - point.x) + abs($0.y - point.y) > 0.003 }) ?? true { touch = point }
        if abs(force - reading.force) > 0.5 { force = reading.force }

        samples.append((now, reading.force))
        samples.removeAll { now - $0.time > Self.settleTime }
        let forces = samples.map(\.force)
        let spread = (forces.max() ?? 0) - (forces.min() ?? 0)
        let still = spread < Self.steadyBand && now - (samples.first?.time ?? now) >= Self.settleTime * 0.9

        switch phase {
        case .off:
            return
        case .waiting:
            phase = .settling
        case .settling:
            if still {
                baseline = forces.reduce(0, +) / Double(forces.count)
                smoothed = 0
                phase = .ready
            }
        case .ready, .weighing:
            let net = reading.force - baseline
            smoothed += (net - smoothed) * 0.2
            // The finger got lighter than when it was zeroed: zero again.
            if smoothed < -Self.steadyBand {
                if let since = lightSince, now - since > 1 {
                    baseline = reading.force
                    smoothed = 0
                    lightSince = nil
                } else if lightSince == nil {
                    lightSince = now
                }
            } else {
                lightSince = nil
            }
            let shown = smoothed < Self.deadband ? 0 : smoothed
            if abs(shown - grams) >= 0.05 || (shown == 0 && grams != 0) { grams = shown }
            if still != isStable { isStable = still }
            let next: Phase = shown >= 2 ? .weighing : .ready
            if next != phase { phase = next }
        }
    }
}

/// Everyday things to compare a weight with.
enum Comparison {
    private static let things: [(grams: Double, name: String)] = [
        (1, "a paperclip"),
        (4, "a teaspoon of sugar"),
        (5, "a credit card"),
        (23, "an AA battery"),
        (60, "an egg"),
        (100, "a bar of chocolate"),
        (160, "a cricket ball"),
        (200, "a smartphone"),
    ]

    /// "About as heavy as an egg", or nil if nothing's close.
    static func describe(_ grams: Double) -> String? {
        guard grams >= 0.7 else { return nil }
        let best = things.min { abs(log($0.grams / grams)) < abs(log($1.grams / grams)) }!
        guard abs(log(best.grams / grams)) < log(1.35) else { return nil }
        return "About as heavy as \(best.name)"
    }
}
