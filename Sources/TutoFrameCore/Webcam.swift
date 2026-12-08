import Foundation

public enum OverlayCorner: String, Codable, CaseIterable, Sendable {
    case topLeft = "Top Left", topRight = "Top Right", bottomLeft = "Bottom Left", bottomRight = "Bottom Right"
}
public enum WebcamShape: String, Codable, CaseIterable, Sendable { case circle = "Circle", rounded = "Rounded", rectangle = "Rectangle" }
public struct WebcamSettings: Codable, Equatable, Sendable {
    public var deviceID = ""
    public var corner: OverlayCorner = .bottomRight
    public var widthFraction = 0.25
    public var mirrored = false
    public var shape: WebcamShape? = .circle
    public var effectiveShape: WebcamShape { shape ?? .rectangle }
    public init() {}
    public func validate() throws {
        guard !deviceID.isEmpty else { throw RecordingError.invalid("Choose a camera before recording.") }
        guard widthFraction.isFinite, (0.15...0.4).contains(widthFraction) else { throw RecordingError.invalid("Camera size must be between 15% and 40%.") }
    }
}
public struct OverlayRect: Equatable, Sendable { public let x: Double; public let y: Double; public let width: Double; public let height: Double }
public enum WebcamLayout {
    /// Pixel coordinates use a top-left origin, matching the native video composition canvas.
    public static func rect(canvasWidth: Double, canvasHeight: Double, cameraWidth: Double, cameraHeight: Double, widthFraction: Double, corner: OverlayCorner, shape: WebcamShape = .rectangle) throws -> OverlayRect {
        guard [canvasWidth, canvasHeight, cameraWidth, cameraHeight, widthFraction].allSatisfy(\.isFinite),
              canvasWidth >= 2, canvasHeight >= 2, cameraWidth >= 2, cameraHeight >= 2, (0.15...0.4).contains(widthFraction) else { throw RecordingError.invalid("Invalid webcam or canvas dimensions.") }
        let marginX = (canvasWidth * 0.02).rounded(), marginY = (canvasHeight * 0.02).rounded()
        let ratio = shape == .circle ? 1 : cameraWidth / cameraHeight
        let width = min(canvasWidth * widthFraction, (canvasHeight - 2 * marginY) * ratio)
        let height = width / ratio
        let left = corner == .topLeft || corner == .bottomLeft
        let top = corner == .topLeft || corner == .topRight
        return OverlayRect(x: left ? marginX : canvasWidth - marginX - width, y: top ? marginY : canvasHeight - marginY - height, width: width, height: height)
    }
}
public struct CameraAlignment: Equatable, Sendable {
    public let sourceStart: Double
    public let timelineStart: Double
    public let duration: Double
    public static func make(screenStart: Double, cameraStart: Double, screenDuration: Double, cameraDuration: Double) throws -> CameraAlignment {
        guard [screenStart, cameraStart, screenDuration, cameraDuration].allSatisfy(\.isFinite), screenDuration > 0, cameraDuration > 0 else { throw RecordingError.invalid("Media synchronization timestamps are invalid.") }
        let offset = cameraStart - screenStart
        let sourceStart = max(0, -offset), timelineStart = max(0, offset)
        let duration = min(cameraDuration - sourceStart, screenDuration - timelineStart)
        guard duration > 0 else { throw RecordingError.invalid("Screen and camera recordings do not overlap in time. Original tracks were preserved.") }
        return CameraAlignment(sourceStart: sourceStart, timelineStart: timelineStart, duration: duration)
    }
}
