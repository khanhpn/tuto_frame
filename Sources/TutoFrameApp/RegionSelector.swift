import AppKit
import TutoFrameCore

@MainActor final class RegionSelector {
    private var panel: SelectionPanel?
    func select(displayID: UInt32, prompt: String = "Drag a region · Return to confirm · Esc to cancel") async throws -> CaptureRegion? {
        guard let screen = NSScreen.screens.first(where: { ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == displayID }) else { throw RecordingError.invalid("The selected display is unavailable.") }
        return try await withCheckedThrowingContinuation { continuation in
            let panel = SelectionPanel(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
            panel.isOpaque = false; panel.backgroundColor = .clear
            panel.level = .screenSaver; panel.hasShadow = false
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            let view = SelectionView(frame: NSRect(origin: .zero, size: screen.frame.size))
            view.prompt = prompt
            view.complete = { [weak self] rect in
                self?.panel?.orderOut(nil); self?.panel = nil
                guard let rect else { continuation.resume(returning: nil); return }
                do {
                    let region = try CaptureGeometry.region(selectionX: rect.minX + screen.frame.minX, selectionY: rect.minY + screen.frame.minY, width: rect.width, height: rect.height, displayX: screen.frame.minX, displayY: screen.frame.minY, displayWidth: screen.frame.width, displayHeight: screen.frame.height)
                    continuation.resume(returning: region)
                } catch { continuation.resume(throwing: error) }
            }
            panel.contentView = view; self.panel = panel
            panel.makeKeyAndOrderFront(nil); panel.makeFirstResponder(view)
        }
    }
}

private final class SelectionPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}
@MainActor private final class SelectionView: NSView {
    var prompt = "Drag a region · Return to confirm · Esc to cancel"
    var complete: ((CGRect?) -> Void)?
    private var origin: CGPoint?
    private var selection: CGRect?
    override var acceptsFirstResponder: Bool { true }
    override func mouseDown(with event: NSEvent) {
        origin = convert(event.locationInWindow, from: nil); selection = nil; needsDisplay = true
    }
    override func mouseDragged(with event: NSEvent) {
        guard let origin else { return }
        let point = convert(event.locationInWindow, from: nil)
        selection = CGRect(x: min(origin.x, point.x), y: min(origin.y, point.y), width: abs(point.x - origin.x), height: abs(point.y - origin.y)).intersection(bounds)
        needsDisplay = true
    }
    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 53: finish(nil)
        case 36, 76:
            if let selection, selection.width >= 2, selection.height >= 2 { finish(selection) }
        default: break
        }
    }
    private func finish(_ rect: CGRect?) {
        let callback = complete; complete = nil; callback?(rect)
    }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.withAlphaComponent(0.5).setFill(); bounds.fill()
        if let selection {
            NSColor.white.withAlphaComponent(0.15).setFill(); selection.fill()
            NSColor.systemTeal.setStroke(); let path = NSBezierPath(rect: selection); path.lineWidth = 2; path.stroke()
        }
        let size = selection.map { " · \(Int($0.width)) × \(Int($0.height)) pt" } ?? ""
        let message = prompt + size
        (message as NSString).draw(at: NSPoint(x: 30, y: bounds.height - 60), withAttributes: [.font: NSFont.systemFont(ofSize: 20, weight: .semibold), .foregroundColor: NSColor.white])
    }
}
