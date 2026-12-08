import Foundation

public enum RecordingSetupIssue: Equatable, Sendable {
    case screenPermission, loading, selectingRegion, sources, source(CaptureMode), region, codec
    case microphonePermission, webcamUnsupported, cameraPermission, cameraSelection
    public var message: String {
        switch self {
        case .screenPermission: "Allow Screen Recording, then refresh sources."
        case .loading: "Loading displays and windows…"
        case .selectingRegion: "Finish selecting the region, or press Esc to cancel."
        case .sources: "No sources loaded for this mode. Click Refresh Sources in Capture Mode."
        case .source(let mode): mode == .window ? "Choose a window in Capture Mode before recording." : "Choose a display in Capture Mode before recording."
        case .region: "Click Select Region, drag an area, then press Return to confirm."
        case .codec: "Choose a supported codec."
        case .microphonePermission: "Allow Microphone access in System Settings, or turn Microphone off."
        case .webcamUnsupported: "Screen + webcam requires macOS 15.2 or later."
        case .cameraPermission: "Allow Camera access in System Settings, or turn Webcam off."
        case .cameraSelection: "Choose a camera in the Webcam section. Permission alone does not select a camera."
        }
    }
}
/// A pure preflight policy shared by the persistent footer and the Start action.
public struct RecordingSetup: Sendable {
    public var screenAllowed = false
    public var loading = false
    public var selectingRegion = false
    public var hasSources = false
    public var mode: CaptureMode = .fullScreen
    public var source: CaptureSource?
    public var regionSelected = false
    public var codecSupported = true
    public var microphoneEnabled = false
    public var microphoneAllowed = false
    public var webcamEnabled = false
    public var webcamSupported = true
    public var cameraAllowed = false
    public var cameraSelected = false
    public init() {}
    public var issue: RecordingSetupIssue? {
        if !screenAllowed { return .screenPermission }
        if loading { return .loading }
        if selectingRegion { return .selectingRegion }
        if !hasSources { return .sources }
        guard let source, mode.accepts(source) else { return .source(mode) }
        if mode == .selection, !regionSelected { return .region }
        if !codecSupported { return .codec }
        if microphoneEnabled, !microphoneAllowed { return .microphonePermission }
        if webcamEnabled {
            if !webcamSupported { return .webcamUnsupported }
            if !cameraAllowed { return .cameraPermission }
            if !cameraSelected { return .cameraSelection }
        }
        return nil
    }
}
