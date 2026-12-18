import AppKit
import CoreFoundation
import Dispatch
import Foundation

let monitor = ApplicationMonitor()

// Notify Rust that the sidecar is ready.
JSONLWriter.shared.send([
    "type": "ready"
])

// Begin monitoring macOS applications.
monitor.start()

// Read Rust commands on a background queue.
let inputQueue = DispatchQueue(
    label: "com.betterme.sidecar.stdin",
    qos: .utility
)

inputQueue.async {

    inputLoop: while let line = readLine() {

        guard
            let data = line.data(using: .utf8),
            let request = try? JSONSerialization.jsonObject(
                with: data
            ) as? [String: Any],
            let action = request["action"] as? String
        else {
            JSONLWriter.shared.send([
                "type": "invalid_request"
            ])

            continue
        }

        switch action {

        case "ping":

            JSONLWriter.shared.send([
                "type": "pong"
            ])

        case "shutdown":

            JSONLWriter.shared.send([
                "type": "shutdown_ack"
            ])

            break inputLoop

        default:

            JSONLWriter.shared.send([
                "type": "unknown_action"
            ])
        }
    }

    // Clean up on the main thread.
    DispatchQueue.main.async {

        monitor.stop()

        CFRunLoopStop(CFRunLoopGetMain())
    }
}

// Keep the main thread available for NSWorkspace notifications.
RunLoop.main.run()
