import Foundation

// swiftc -O touchpad.swift -o touchpad

// 1. Store config globally so the C-callback doesn't capture local context
struct Config {
    static let isStreaming = CommandLine.arguments.contains("--stream")
}

// 2. Load the private MultitouchSupport framework dynamically
let frameworkPath = "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport"
guard let handle = dlopen(frameworkPath, RTLD_NOW) else {
    print("Error: Failed to load MultitouchSupport framework.")
    exit(1)
}

// 3. Define the C-structs for touch data mapping
struct MTPoint {
    var x: Float
    var y: Float
}

struct MTReadout {
    var pos: MTPoint
    var vel: MTPoint
}

struct Finger {
    var frame: Int32
    var timestamp: Double
    var identifier: Int32
    var state: Int32
    var foo3: Int32
    var foo4: Int32
    var normalized: MTReadout
    var size: Float
    var zero1: Int32
    var angle: Float
    var majorAxis: Float
    var minorAxis: Float
    var mm: MTReadout
    var zero2_0: Int32
    var zero2_1: Int32
    var unk2: Float
}

// 4. Define function types
typealias MTDeviceRef = UnsafeMutableRawPointer

typealias MTContactCallbackFunction = @convention(c) (
    MTDeviceRef?,
    UnsafeMutableRawPointer?, // Pointer to the array of Finger structs
    Int32,
    Double,
    Int32
) -> Int32

typealias MTDeviceCreateDefaultType = @convention(c) () -> MTDeviceRef?
typealias MTRegisterContactFrameCallbackType = @convention(c) (MTDeviceRef, MTContactCallbackFunction) -> Void
typealias MTDeviceStartType = @convention(c) (MTDeviceRef, Int32) -> Void

// 5. Resolve functions from the loaded framework
guard let symCreate = dlsym(handle, "MTDeviceCreateDefault"),
      let symRegister = dlsym(handle, "MTRegisterContactFrameCallback"),
      let symStart = dlsym(handle, "MTDeviceStart") else {
    print("Error: Failed to resolve MultitouchSupport symbols.")
    exit(1)
}

let MTDeviceCreateDefault = unsafeBitCast(symCreate, to: MTDeviceCreateDefaultType.self)
let MTRegisterContactFrameCallback = unsafeBitCast(symRegister, to: MTRegisterContactFrameCallbackType.self)
let MTDeviceStart = unsafeBitCast(symStart, to: MTDeviceStartType.self)

// 6. Create the callback
let callback: MTContactCallbackFunction = { device, dataPtr, nFingers, timestamp, frame in
    // An empty frame fires when the last finger lifts — emit a blank line
    // so the consumer can release all notes.
    if nFingers == 0 {
        print("")
        fflush(stdout)
        return 0
    }

    if let dataPtr = dataPtr {
        let fingers = dataPtr.assumingMemoryBound(to: Finger.self)

        var fingerData: [String] = []

        // Loop through all detected fingers
        for i in 0..<Int(nFingers) {
            let finger = fingers[i]

            let id = finger.identifier
            // Normalized 0.0–1.0 coordinates, origin bottom-left
            let x = finger.normalized.pos.x
            let y = finger.normalized.pos.y
            // Contact size — per-finger pressure proxy, ~0.0–2.0
            let size = finger.size
            // State: 1/2 hover, 3 touch start, 4 touching, 5 touch break, 6/7 leaving
            let state = finger.state

            // Format: ID:X;Y;SIZE;STATE
            fingerData.append(String(format: "%d:%.4f;%.4f;%.2f;%d", id, x, y, size, state))
        }

        // Print all fingers separated by a pipe "|"
        print(fingerData.joined(separator: "|"))
        fflush(stdout)

        // Exit if we are not in streaming mode
        if !Config.isStreaming {
            exit(0)
        }
    }
    return 0
}

// 7. Start listening to the trackpad
guard let device = MTDeviceCreateDefault() else {
    print("Error: No trackpad detected.")
    exit(1)
}

MTRegisterContactFrameCallback(device, callback)
MTDeviceStart(device, 0)

// 8. Keep the script alive to receive events
RunLoop.current.run()
