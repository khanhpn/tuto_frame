import Foundation
import AVFoundation
import CoreImage
import CoreVideo
import Metal
import Synchronization
import TutoFrameCore

final class WebcamVideoInstruction: NSObject, AVVideoCompositionInstructionProtocol {
    let timeRange: CMTimeRange
    let enablePostProcessing = false
    let containsTweening = true
    let passthroughTrackID = kCMPersistentTrackID_Invalid
    var requiredSourceTrackIDs: [NSValue]? { [NSNumber(value: screenID), NSNumber(value: cameraID)] }
    let screenID: CMPersistentTrackID
    let cameraID: CMPersistentTrackID
    let screenTransform: CGAffineTransform
    let cameraTransform: CGAffineTransform
    let canvas: CGSize
    let rect: OverlayRect
    let cameraRange: CMTimeRange
    let shape: WebcamShape
    let mirrored: Bool
    init(timeRange: CMTimeRange, screenID: CMPersistentTrackID, cameraID: CMPersistentTrackID, screenTransform: CGAffineTransform, cameraTransform: CGAffineTransform, canvas: CGSize, rect: OverlayRect, cameraRange: CMTimeRange, shape: WebcamShape, mirrored: Bool) {
        self.timeRange = timeRange; self.screenID = screenID; self.cameraID = cameraID
        self.screenTransform = screenTransform; self.cameraTransform = cameraTransform; self.canvas = canvas
        self.rect = rect; self.cameraRange = cameraRange; self.shape = shape; self.mirrored = mirrored
    }
}

/// Native GPU composition. Requests and their pixel buffers remain inside the SDK callback.
/// No app-owned frame queue, CPU readback, or sample-buffer actor transfer is introduced.
public final class WebcamVideoCompositor: NSObject, AVVideoCompositing {
    private let context: CIContext
    private let renderContext = Mutex<AVVideoCompositionRenderContext?>(nil)
    public override init() {
        if let device = MTLCreateSystemDefaultDevice() { context = CIContext(mtlDevice: device, options: [.cacheIntermediates: false]) }
        else { context = CIContext(options: [.cacheIntermediates: false]) }
        super.init()
    }
    public var sourcePixelBufferAttributes: [String: any Sendable]? { [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA] }
    public var requiredPixelBufferAttributesForRenderContext: [String: any Sendable] {
        [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferMetalCompatibilityKey as String: true]
    }
    public func renderContextChanged(_ newRenderContext: AVVideoCompositionRenderContext) { renderContext.withLock { $0 = newRenderContext } }
    public func startRequest(_ request: AVAsynchronousVideoCompositionRequest) {
        guard let instruction = request.videoCompositionInstruction as? WebcamVideoInstruction,
              let backgroundBuffer = request.sourceFrame(byTrackID: instruction.screenID),
              let destination = renderContext.withLock({ $0?.newPixelBuffer() }) else {
            request.finish(with: RecordingError.invalid("Native video composition could not obtain a source or output frame.")); return
        }
        let canvas = CGRect(origin: .zero, size: instruction.canvas)
        var result = normalized(CIImage(cvPixelBuffer: backgroundBuffer).transformed(by: instruction.screenTransform)).cropped(to: canvas)
        let time = request.compositionTime
        if time >= instruction.cameraRange.start, time < CMTimeRangeGetEnd(instruction.cameraRange) {
            guard let cameraBuffer = request.sourceFrame(byTrackID: instruction.cameraID) else {
                request.finish(with: RecordingError.invalid("Camera frame is missing inside its active time range.")); return
            }
            var image = normalized(CIImage(cvPixelBuffer: cameraBuffer).transformed(by: instruction.cameraTransform))
            if instruction.mirrored {
                image = image.transformed(by: CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: image.extent.width, ty: 0))
            }
            let r = instruction.rect
            // Core Image uses a bottom-left origin; the shared layout is top-left based.
            let rect = CGRect(x: r.x, y: canvas.height - r.y - r.height, width: r.width, height: r.height)
            let scale = max(rect.width / image.extent.width, rect.height / image.extent.height)
            image = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
            let crop = CGRect(x: image.extent.midX - rect.width / 2, y: image.extent.midY - rect.height / 2, width: rect.width, height: rect.height)
            image = image.cropped(to: crop).transformed(by: CGAffineTransform(translationX: rect.minX - crop.minX, y: rect.minY - crop.minY))
            let radius: Double
            switch instruction.shape {
            case .circle: radius = rect.width / 2
            case .rounded: radius = min(rect.width, rect.height) * 0.18
            case .rectangle: radius = 0
            }
            guard let generator = CIFilter(name: "CIRoundedRectangleGenerator", parameters: ["inputExtent": CIVector(cgRect: rect), "inputRadius": radius, "inputColor": CIColor.white]), let rounded = generator.outputImage else {
                request.finish(with: RecordingError.invalid("Native webcam mask filter is unavailable.")); return
            }
            let mask = rounded.composited(over: CIImage(color: .black).cropped(to: canvas)).cropped(to: canvas)
            result = image.applyingFilter("CIBlendWithMask", parameters: [kCIInputBackgroundImageKey: result, kCIInputMaskImageKey: mask]).cropped(to: canvas)
        }
        context.render(result, to: destination, bounds: canvas, colorSpace: CGColorSpaceCreateDeviceRGB())
        request.finish(withComposedVideoFrame: destination)
    }
    public func cancelAllPendingVideoCompositionRequests() {
        // Requests are processed synchronously; there is no application-owned pending queue.
    }
    private func normalized(_ image: CIImage) -> CIImage {
        image.transformed(by: CGAffineTransform(translationX: -image.extent.minX, y: -image.extent.minY))
    }
}
