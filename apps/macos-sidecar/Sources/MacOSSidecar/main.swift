import Foundation

func send(type: String) {
    let response = ["type": type]

    guard
        let data = try? JSONSerialization.data(
            withJSONObject: response
        )
    else {
        return
    }

    FileHandle.standardOutput.write(data)
    FileHandle.standardOutput.write(Data([0x0A]))
}

// Tell Rust that the Swift process has initialized.
send(type: "ready")

mainLoop: while let line = readLine() {
    guard
        let data = line.data(using: .utf8),
        let request = try? JSONSerialization.jsonObject(
            with: data
        ) as? [String: Any],
        let action = request["action"] as? String
    else {
        send(type: "invalid_request")
        continue
    }

    switch action {
    case "ping":
        send(type: "pong")

    case "shutdown":
        send(type: "shutdown_ack")
        break mainLoop

    default:
        send(type: "unknown_action")
    }
}
