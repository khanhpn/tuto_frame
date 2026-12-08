import AppKit
import QuartzCore
import TutoFrameCore
import TutoFrameMedia

@MainActor final class CameraPreviewController {
    private var panel: NSPanel?
    private var hostedSource: CameraPreviewSource?
    func show(_ source: CameraPreviewSource, settings: WebcamSettings, displayID: UInt32?, language: AppLocalization? = nil) throws -> Bool {
        if hostedSource === source {
            (panel?.contentView as? CameraBubbleView)?.localize(language)
            return true
        }
        hide()
        let screen = NSScreen.screens.first(where: { ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == displayID }) ?? NSScreen.main ?? NSScreen.screens.first
        guard let screen else { return false }
        let area = screen.visibleFrame
        do {
            let rect = try WebcamLayout.rect(canvasWidth: area.width, canvasHeight: area.height, cameraWidth: source.sourceSize.width, cameraHeight: source.sourceSize.height, widthFraction: settings.widthFraction, corner: settings.corner, shape: settings.effectiveShape)
            let badgeHeight = 24.0
            let frame = CGRect(x: area.minX + rect.x, y: max(area.minY, area.maxY - rect.y - rect.height - badgeHeight), width: rect.width, height: rect.height + badgeHeight)
            let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.title = language?.text("TutoFrame Live Camera") ?? "TutoFrame Live Camera"
            panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = true
            panel.level = .floating; panel.hidesOnDeactivate = false
            panel.isMovableByWindowBackground = true; panel.isReleasedWhenClosed = false
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            // The recording filter excludes TutoFrame; this is an additional legacy window hint.
            panel.sharingType = .none
            let content = CameraBubbleView(frame: CGRect(origin: .zero, size: frame.size), source: source, shape: settings.effectiveShape)
            content.localize(language)
            panel.contentView = content
            content.needsLayout = true; content.layoutSubtreeIfNeeded()
            self.panel = panel; hostedSource = source
            panel.orderFrontRegardless()
            panel.invalidateShadow()
            return true
        } catch {
            throw error
        }
    }
    func hide() {
        hostedSource?.detach(); hostedSource = nil
        panel?.orderOut(nil); panel?.contentView = nil; panel = nil
    }
}

@MainActor final class CameraBubbleView: NSView {
    private let source: CameraPreviewSource
    private let shape: WebcamShape
    private let imageHost = CALayer()
    private let badge = CATextLayer()
    init(frame: CGRect, source: CameraPreviewSource, shape: WebcamShape) {
        self.source = source; self.shape = shape
        super.init(frame: frame)
        wantsLayer = true
        layer?.addSublayer(imageHost)
        imageHost.masksToBounds = true
        imageHost.borderColor = NSColor.white.withAlphaComponent(0.85).cgColor; imageHost.borderWidth = 2
        source.attach(to: imageHost, bounds: CGRect(x: 0, y: 0, width: frame.width, height: max(1, frame.height - 24)))
        badge.string = "● LIVE CAMERA"; badge.fontSize = 10; badge.alignmentMode = .center
        badge.foregroundColor = NSColor.white.cgColor; badge.backgroundColor = NSColor.black.withAlphaComponent(0.8).cgColor
        badge.cornerRadius = 8; badge.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        layer?.addSublayer(badge)
        toolTip = "Live camera preview. Drag to move this preview; the exported video uses the selected face position."
        setAccessibilityElement(true); setAccessibilityLabel("Live webcam preview. Drag to move preview.")
        needsLayout = true
    }
    required init?(coder: NSCoder) { nil }
    func localize(_ language: AppLocalization?) {
        let caption = language?.text("● LIVE CAMERA") ?? "● LIVE CAMERA"
        if badge.string as? String != caption { badge.string = caption }
        toolTip = language?.text("Live camera preview. Drag to move this preview; the exported video uses the selected face position.") ?? toolTip
        setAccessibilityLabel(language?.text("Live webcam preview. Drag to move preview.") ?? "Live webcam preview. Drag to move preview.")
    }
    override var mouseDownCanMoveWindow: Bool { true }
    override func layout() {
        super.layout()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        imageHost.frame = CGRect(x: 0, y: 24, width: bounds.width, height: max(1, bounds.height - 24))
        switch shape {
        case .circle: imageHost.cornerRadius = imageHost.bounds.width / 2
        case .rounded: imageHost.cornerRadius = min(imageHost.bounds.width, imageHost.bounds.height) * 0.18
        case .rectangle: imageHost.cornerRadius = 0
        }
        source.layout(in: imageHost.bounds)
        badge.frame = CGRect(x: 0, y: 2, width: bounds.width, height: 18)
        CATransaction.commit()
    }
}
