import AppKit
import CoreGraphics

@main struct Smoke {
    @MainActor static func main() async throws {
        guard CommandLine.arguments.count == 2 else { throw SmokeFailure(message: "Pass a bundle path") }
        let url = URL(fileURLWithPath: CommandLine.arguments[1])
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        let app = try await NSWorkspace.shared.openApplication(at: url, configuration: configuration)
        try await Task.sleep(for: .seconds(3))
        guard !app.isTerminated, app.isFinishedLaunching else { throw SmokeFailure(message: "Application failed to remain running after launch") }
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        let own = windows.filter { ($0[kCGWindowOwnerPID as String] as? Int32) == app.processIdentifier }
        guard !own.isEmpty else { throw SmokeFailure(message: "No on-screen application window was detected; manual UI validation required") }
        print("Native launch: PASS; finishedLaunching=true; on-screen windows=\(own.count)")
        print("This check does not inspect layout or grant recording permission.")
        guard app.terminate() else { throw SmokeFailure(message: "Normal quit request was refused") }
        for _ in 0..<20 where !app.isTerminated { try await Task.sleep(for: .milliseconds(100)) }
    }
}
private struct SmokeFailure: Error { let message: String }
