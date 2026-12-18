import Foundation

final class JSONLWriter: @unchecked Sendable {

    static let shared = JSONLWriter()

    private let lock = NSLock()

    private init() {}

    func send(_ message: [String: Any]) {
        do {
            let data = try JSONSerialization.data(
                withJSONObject: message,
                options: [.sortedKeys]
            )

            var line = data
            line.append(0x0A)

            lock.lock()
            defer { lock.unlock() }

            FileHandle.standardOutput.write(line)

        } catch {
            let log = "JSONL serialization error: \(error)\n"
            FileHandle.standardError.write(Data(log.utf8))
        }
    }
}
