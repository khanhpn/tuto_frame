import Foundation

public enum CaptureMode: String, CaseIterable, Sendable {
    case fullScreen = "Full Screen"
    case window = "Window"
    case selection = "Selection"

    public func accepts(_ source: CaptureSource) -> Bool {
        switch (self, source) {
        case (.fullScreen, .display), (.selection, .display), (.window, .window): true
        default: false
        }
    }
    public func target(source: CaptureSource, region: CaptureRegion?) throws -> CaptureSource {
        guard accepts(source) else { throw RecordingError.invalid("Choose a source matching the recording mode.") }
        if self == .selection {
            guard case .display(let id) = source, let region else { throw RecordingError.invalid("Select a region before starting a selection recording.") }
            return .region(displayID: id, rect: region)
        }
        return source
    }
}
