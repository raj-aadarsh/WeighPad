import Foundation
import IOKit

/// Reads how hard things press on the built-in trackpad, through macOS's own multitouch
/// framework (the one behind every trackpad gesture).
///
/// Read-only: WeighPad only listens while it's weighing. It never changes a trackpad
/// setting, and when it stops listening — or quits — nothing is left behind.
final class TrackpadForce: @unchecked Sendable {
    struct Reading: Sendable {
        /// Fingers (or anything else the trackpad can feel as a touch) on the glass.
        var touches: Int
        /// Total force on the glass, in grams.
        var force: Double
        /// Average touch position, 0…1 from left to right and bottom to top.
        var x: Double
        var y: Double
    }

    static let shared = TrackpadForce()

    /// Called on the main thread with every trackpad frame while listening.
    var onReading: (@MainActor (Reading) -> Void)?

    /// True if this Mac's trackpad can sense force (every Force Touch trackpad can).
    /// Only looks this up in the system's device list.
    static let isAvailable: Bool = {
        guard shared.createDefault != nil, shared.register != nil, shared.startDevice != nil else { return false }
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("AppleMultitouchDevice"), &iterator) == KERN_SUCCESS else {
            return false
        }
        defer { IOObjectRelease(iterator) }
        var found = false
        while case let service = IOIteratorNext(iterator), service != 0 {
            let force = IORegistryEntryCreateCFProperty(service, "ForceSupported" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Bool
            if force == true { found = true }
            IOObjectRelease(service)
        }
        return found
    }()

    // The touch record the framework hands over, one per finger.
    private static let touchSize = 96
    private static let stateOffset = 20       // 3 = just touched, 4 = touching
    private static let positionOffset = 32    // x, y: 0…1
    private static let forceOffset = 52       // grams
    /// Converts the framework's force units to grams.
    private static let gramsPerUnit = 1.0

    fileprivate typealias ContactCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int32, Double, Int32) -> Int32
    private typealias CreateDefault = @convention(c) () -> UnsafeMutableRawPointer?
    private typealias Register = @convention(c) (UnsafeMutableRawPointer, ContactCallback) -> Void
    private typealias Start = @convention(c) (UnsafeMutableRawPointer, Int32) -> Int32
    private typealias DeviceCall = @convention(c) (UnsafeMutableRawPointer) -> Void

    private let createDefault: CreateDefault?
    private let register: Register?
    private let unregister: Register?
    private let startDevice: Start?
    private let stopDevice: DeviceCall?
    private let releaseDevice: DeviceCall?
    private var device: UnsafeMutableRawPointer?

    private init() {
        let framework = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW)
        func symbol<T>(_ name: String, as type: T.Type) -> T? {
            guard let framework, let pointer = dlsym(framework, name) else { return nil }
            return unsafeBitCast(pointer, to: type)
        }
        createDefault = symbol("MTDeviceCreateDefault", as: CreateDefault.self)
        register = symbol("MTRegisterContactFrameCallback", as: Register.self)
        unregister = symbol("MTUnregisterContactFrameCallback", as: Register.self)
        startDevice = symbol("MTDeviceStart", as: Start.self)
        stopDevice = symbol("MTDeviceStop", as: DeviceCall.self)
        releaseDevice = symbol("MTDeviceRelease", as: DeviceCall.self)
    }

    var isListening: Bool { device != nil }

    /// Starts listening to the trackpad. Returns false if it can't.
    @discardableResult
    func start() -> Bool {
        if device != nil { return true }
        guard let createDefault, let register, let startDevice, let d = createDefault() else { return false }
        register(d, contactCallback)
        _ = startDevice(d, 0)
        device = d
        return true
    }

    /// Stops listening and lets go of the trackpad completely.
    func stop() {
        guard let d = device else { return }
        unregister?(d, contactCallback)
        stopDevice?(d)
        releaseDevice?(d)
        device = nil
    }

    /// Runs on the framework's own thread for every frame: adds up the touches and hands
    /// the result to the main thread.
    fileprivate func receive(_ data: UnsafeMutableRawPointer?, _ count: Int) {
        var touches = 0
        var force = 0.0
        var x = 0.0
        var y = 0.0
        if let data, count > 0 {
            for i in 0..<count {
                let touch = data + i * Self.touchSize
                let state = touch.load(fromByteOffset: Self.stateOffset, as: Int32.self)
                guard state == 3 || state == 4 else { continue }
                touches += 1
                force += Double(touch.load(fromByteOffset: Self.forceOffset, as: Float.self))
                x += Double(touch.load(fromByteOffset: Self.positionOffset, as: Float.self))
                y += Double(touch.load(fromByteOffset: Self.positionOffset + 4, as: Float.self))
            }
        }
        if touches > 0 {
            x /= Double(touches)
            y /= Double(touches)
        }
        let reading = Reading(touches: touches, force: force * Self.gramsPerUnit, x: x, y: y)
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated { self?.onReading?(reading) }
        }
    }
}

private let contactCallback: TrackpadForce.ContactCallback = { _, touches, count, _, _ in
    TrackpadForce.shared.receive(touches, Int(count))
    return 0
}
