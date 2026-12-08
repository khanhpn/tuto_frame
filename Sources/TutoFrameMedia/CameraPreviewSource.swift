import AVFoundation
import QuartzCore

/// Narrow SDK boundary: the immutable handle transports an unattached native preview layer.
/// CameraRecorder alone configures/stops its session and connections. Once published, only
/// MainActor may host/layout this layer; no session or sample-buffer access is exposed.
public final class CameraPreviewSource: @unchecked Sendable {
    private let previewLayer: AVCaptureVideoPreviewLayer
    private let mirrored: Bool
    public let sourceSize: CGSize
    init(layer: AVCaptureVideoPreviewLayer, sourceSize: CGSize, mirrored: Bool) {
        previewLayer = layer; self.sourceSize = sourceSize; self.mirrored = mirrored
    }
    @MainActor public func attach(to host: CALayer, bounds: CGRect) {
        previewLayer.removeFromSuperlayer()
        host.addSublayer(previewLayer)
        layout(in: bounds)
    }
    @MainActor public func layout(in bounds: CGRect) {
        CATransaction.begin(); CATransaction.setDisableActions(true)
        previewLayer.setAffineTransform(.identity)
        previewLayer.frame = bounds
        if mirrored { previewLayer.setAffineTransform(CGAffineTransform(scaleX: -1, y: 1)) }
        CATransaction.commit()
    }
    @MainActor public func detach() { previewLayer.removeFromSuperlayer() }
}
