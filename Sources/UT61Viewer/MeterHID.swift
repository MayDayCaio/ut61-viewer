import Foundation
import IOKit
import IOKit.hid

enum LinkState: Equatable {
    case searching   // cable not plugged in
    case busy        // another program has the cable open
    case waiting     // cable open, meter not answering
    case live        // receiving readings
    case stuck       // cable does not accept commands (replug it)
}

/// Talks to the UT61 USB cable (WCH CH9329, 1a86:e429) through IOKit HID.
/// All callbacks are delivered on the main run loop.
final class MeterHID {
    static let vendorID = 0x1A86
    static let productID = 0xE429
    static let request: [UInt8] = [0xAB, 0xCD, 0x03, 0x5E, 0x01, 0xD9]
    private static let reportSize = 64

    var onReport: (([UInt8]) -> Void)?
    var onState: ((LinkState) -> Void)?

    private let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
    private var device: IOHIDDevice?
    private var pendingDevice: IOHIDDevice?
    private let inputBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: reportSize)
    private let writeQueue = DispatchQueue(label: "ut61.hid.write")
    private var pollTimer: Timer?

    /// Seconds between measurement requests.
    var pollInterval: TimeInterval = 0.25 {
        didSet { if pollTimer != nil { schedulePoll() } }
    }
    private var writeInFlight = false
    private var failedWrites = 0
    private var lastReport = Date.distantPast
    /// Keeps App Nap from throttling the poll timer when the window is hidden.
    private var activity: NSObjectProtocol?

    private(set) var state: LinkState = .searching {
        didSet { if state != oldValue { onState?(state) } }
    }

    private var context: UnsafeMutableRawPointer { Unmanaged.passUnretained(self).toOpaque() }

    func start() {
        activity = ProcessInfo.processInfo.beginActivity(
            options: [.userInitiated, .latencyCritical], reason: "Live multimeter readings")
        let match: [String: Any] = [kIOHIDVendorIDKey: Self.vendorID, kIOHIDProductIDKey: Self.productID]
        IOHIDManagerSetDeviceMatching(manager, match as CFDictionary)
        IOHIDManagerRegisterDeviceMatchingCallback(manager, { ctx, _, _, dev in
            guard let ctx else { return }
            Unmanaged<MeterHID>.fromOpaque(ctx).takeUnretainedValue().attach(dev)
        }, context)
        IOHIDManagerRegisterDeviceRemovalCallback(manager, { ctx, _, _, dev in
            guard let ctx else { return }
            Unmanaged<MeterHID>.fromOpaque(ctx).takeUnretainedValue().detach(dev)
        }, context)
        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)

        schedulePoll()
    }

    private func schedulePoll() {
        pollTimer?.invalidate()
        let timer = Timer(timeInterval: pollInterval, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
        pollTimer = timer
    }

    private func attach(_ dev: IOHIDDevice) {
        guard IOHIDDeviceOpen(dev, IOOptionBits(kIOHIDOptionsTypeNone)) == kIOReturnSuccess else {
            pendingDevice = dev
            state = .busy
            return
        }
        pendingDevice = nil
        device = dev
        IOHIDDeviceRegisterInputReportCallback(dev, inputBuffer, Self.reportSize, { ctx, result, _, _, _, report, length in
            guard let ctx, result == kIOReturnSuccess else { return }
            let bytes = Array(UnsafeBufferPointer(start: report, count: length))
            Unmanaged<MeterHID>.fromOpaque(ctx).takeUnretainedValue().received(bytes)
        }, context)
        IOHIDDeviceScheduleWithRunLoop(dev, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        failedWrites = 0
        lastReport = .distantPast
        state = .waiting
    }

    private func detach(_ dev: IOHIDDevice) {
        if let pending = pendingDevice, CFEqual(pending, dev) { pendingDevice = nil }
        guard let current = device, CFEqual(current, dev) else {
            if device == nil { state = .searching }
            return
        }
        IOHIDDeviceUnscheduleFromRunLoop(current, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        IOHIDDeviceClose(current, IOOptionBits(kIOHIDOptionsTypeNone))
        device = nil
        state = .searching
    }

    private func received(_ bytes: [UInt8]) {
        lastReport = Date()
        state = .live
        onReport?(bytes)
    }

    private func tick() {
        if device == nil, let pending = pendingDevice {
            attach(pending)
            return
        }
        guard let dev = device else { return }
        if state == .live, Date().timeIntervalSince(lastReport) > max(1.5, pollInterval * 3) { state = .waiting }
        guard !writeInFlight else { return }

        writeInFlight = true
        var packet = [UInt8](repeating: 0, count: Self.reportSize)
        packet[0] = UInt8(Self.request.count)
        packet.replaceSubrange(1...Self.request.count, with: Self.request)
        writeQueue.async { [weak self] in
            let result = packet.withUnsafeBufferPointer {
                IOHIDDeviceSetReport(dev, kIOHIDReportTypeOutput, 0, $0.baseAddress!, $0.count)
            }
            DispatchQueue.main.async { self?.writeFinished(result) }
        }
    }

    private func writeFinished(_ result: IOReturn) {
        writeInFlight = false
        guard device != nil else { return }
        if result == kIOReturnSuccess {
            failedWrites = 0
            if state == .stuck { state = .waiting }
        } else {
            failedWrites += 1
            if failedWrites >= 2 { state = .stuck }
        }
    }
}
