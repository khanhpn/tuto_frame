import Foundation

public struct CaptureRegion: Hashable, Codable, Sendable {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x; self.y = y; self.width = width; self.height = height
    }
}
extension CaptureGeometry {
    /// Converts AppKit global bottom-left points to display-local top-left points.
    public static func region(selectionX: Double, selectionY: Double, width: Double, height: Double, displayX: Double, displayY: Double, displayWidth: Double, displayHeight: Double) throws -> CaptureRegion {
        let values = [selectionX, selectionY, width, height, displayX, displayY, displayWidth, displayHeight]
        guard values.allSatisfy(\.isFinite), width >= 2, height >= 2,
              selectionX >= displayX, selectionY >= displayY,
              selectionX + width <= displayX + displayWidth,
              selectionY + height <= displayY + displayHeight else { throw RecordingError.invalid("Select a region inside one display.") }
        return CaptureRegion(x: selectionX - displayX, y: displayHeight - (selectionY - displayY) - height, width: width, height: height)
    }
}
