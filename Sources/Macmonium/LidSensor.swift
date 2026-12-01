import Foundation
import IOKit
import IOKit.hid

/// Reads how far the MacBook's lid is open, in degrees.
///
/// Read-only: it simply asks the lid sensor — the one macOS itself uses — for its
/// current value. It never switches a sensor on or off or changes any setting, so
/// there is nothing to put back when Macmonium stops.
final class LidSensor {
    private var manager: IOHIDManager?
    private var device: IOHIDDevice?
    private let report = UnsafeMutablePointer<UInt8>.allocate(capacity: 8)

    /// True if this Mac has a lid sensor (Apple silicon MacBooks). Only looks it up
    /// in the system's device list; doesn't open or touch it.
    static let isAvailable: Bool = {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("AppleSPUHIDDriver"), &iterator) == KERN_SUCCESS else {
            return false
        }
        defer { IOObjectRelease(iterator) }
        var found = false
        while case let service = IOIteratorNext(iterator), service != 0 {
            let page = IORegistryEntryCreateCFProperty(service, "PrimaryUsagePage" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Int
            let usage = IORegistryEntryCreateCFProperty(service, "PrimaryUsage" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Int
            if page == 0x20 && usage == 0x8A { found = true }
            IOObjectRelease(service)
        }
        return found
    }()

    /// Starts listening. Returns false if the sensor can't be read.
    @discardableResult
    func open() -> Bool {
        if device != nil { return true }
        let m = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerSetDeviceMatching(m, [kIOHIDPrimaryUsagePageKey: 0x20, kIOHIDPrimaryUsageKey: 0x8A] as CFDictionary)
        guard IOHIDManagerOpen(m, IOOptionBits(kIOHIDOptionsTypeNone)) == kIOReturnSuccess else { return false }
        manager = m
        let devices = (IOHIDManagerCopyDevices(m) as? Set<IOHIDDevice>) ?? []
        device = devices.first { read($0) != nil }
        if device == nil { close() }
        return device != nil
    }

    func close() {
        if let m = manager { IOHIDManagerClose(m, IOOptionBits(kIOHIDOptionsTypeNone)) }
        manager = nil
        device = nil
    }

    /// The lid angle in whole degrees, or nil if it can't be read.
    func angle() -> Int? { device.flatMap(read) }

    private func read(_ device: IOHIDDevice) -> Int? {
        var length = CFIndex(8)
        guard IOHIDDeviceGetReport(device, kIOHIDReportTypeFeature, 1, report, &length) == kIOReturnSuccess,
              length >= 3 else { return nil }
        return Int(report[1]) | Int(report[2]) << 8
    }

    deinit {
        close()
        report.deallocate()
    }
}
