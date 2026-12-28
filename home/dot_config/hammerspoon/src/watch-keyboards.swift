import Foundation
import IOKit.hid

let manager = IOHIDManagerCreate(kCFAllocatorDefault, 0)
let keyboard = [kIOHIDDeviceUsagePageKey: 1, kIOHIDDeviceUsageKey: 6]
IOHIDManagerSetDeviceMatching(manager, keyboard as CFDictionary)

// Registry properties may already be unavailable in the removal callback.
var identities: [ObjectIdentifier: [String: Any]] = [:]

func identity(_ device: IOHIDDevice) -> [String: Any] {
    let name = IOHIDDeviceGetProperty(device, kIOHIDProductKey as CFString) as? String ?? "unknown"
    let transport = IOHIDDeviceGetProperty(device, kIOHIDTransportKey as CFString) as? String ?? "unknown"
    var id: UInt64 = 0
    let result = IORegistryEntryGetRegistryEntryID(IOHIDDeviceGetService(device), &id)
    let registryID = result == KERN_SUCCESS ? "0x" + String(id, radix: 16) : "unknown"
    let vendorID = IOHIDDeviceGetProperty(device, kIOHIDVendorIDKey as CFString) as? Int
    let productID = IOHIDDeviceGetProperty(device, kIOHIDProductIDKey as CFString) as? Int
    return ["productName": name, "transport": transport, "registryID": registryID,
            "vendorID": vendorID ?? -1, "productID": productID ?? -1]
}

func notify(_ event: String, _ details: [String: Any]) {
    var message = details
    message["event"] = event
    guard var data = try? JSONSerialization.data(withJSONObject: message) else { exit(1) }
    data.append(10)
    FileHandle.standardOutput.write(data)
}

IOHIDManagerRegisterDeviceMatchingCallback(manager, { _, _, _, device in
    let details = identity(device)
    identities[ObjectIdentifier(device)] = details
    notify("attached", details)
}, nil)
IOHIDManagerRegisterDeviceRemovalCallback(manager, { _, _, _, device in
    let details = identities.removeValue(forKey: ObjectIdentifier(device)) ?? identity(device)
    notify("removed", details)
}, nil)
IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)

// Exit when the parent closes its pipe. No keyboard input reports are opened.
FileHandle.standardInput.readabilityHandler = { input in
    if input.availableData.isEmpty { exit(0) }
}
CFRunLoopRun()
