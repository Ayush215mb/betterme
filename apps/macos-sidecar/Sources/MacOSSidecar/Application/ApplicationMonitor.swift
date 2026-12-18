import AppKit
import Foundation

final class ApplicationMonitor: @unchecked Sendable {

    private let workspace = NSWorkspace.shared

    private var activationObserver: NSObjectProtocol?
    private var lastApplication: NSRunningApplication?

    func start() {

        // Listen for applications becoming active.
        activationObserver = workspace.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: workspace,
            queue: .main
        ) { [weak self] notification in

            guard
                let application = notification.userInfo?[
                    NSWorkspace.applicationUserInfoKey
                ] as? NSRunningApplication
            else {
                return
            }

            self?.handleApplicationChange(
                application,
                reason: "activated"
            )
        }

        // Capture the application already active when monitoring starts.
        if let currentApplication = workspace.frontmostApplication {

            handleApplicationChange(
                currentApplication,
                reason: "initial"
            )
        }
    }

    private func handleApplicationChange(
        _ application: NSRunningApplication,
        reason: String
    ) {

        // Ignore duplicate activation events.
        if let previous = lastApplication,
            previous.isEqual(application)
        {
            return
        }

        lastApplication = application

        var metadata: [String: Any] = [
            "pid": Int(application.processIdentifier),
            "reason": reason,
            "observed_at": ISO8601DateFormatter().string(from: Date()),
        ]

        if let name = application.localizedName {
            metadata["name"] = name
        }

        if let bundleID = application.bundleIdentifier {
            metadata["bundle_id"] = bundleID
        }

        JSONLWriter.shared.send([
            "type": "application_changed",
            "data": metadata,
        ])
    }

    func stop() {

        guard let observer = activationObserver else {
            return
        }

        workspace.notificationCenter.removeObserver(observer)

        activationObserver = nil
        lastApplication = nil
    }
}
