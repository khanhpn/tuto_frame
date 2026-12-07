import AppKit
let destination = CommandLine.arguments[1]
let image = NSImage(size: NSSize(width: 1024, height: 1024))
image.lockFocus()
NSColor(calibratedRed: 0.08, green: 0.12, blue: 0.22, alpha: 1).setFill()
NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: 1024, height: 1024), xRadius: 220, yRadius: 220).fill()
NSColor(calibratedRed: 0.28, green: 0.80, blue: 0.78, alpha: 1).setStroke()
let frame = NSBezierPath(roundedRect: NSRect(x: 170, y: 240, width: 684, height: 544), xRadius: 70, yRadius: 70)
frame.lineWidth = 48
frame.stroke()
NSColor.white.setFill()
let play = NSBezierPath()
play.move(to: NSPoint(x: 430, y: 370)); play.line(to: NSPoint(x: 430, y: 650)); play.line(to: NSPoint(x: 660, y: 510)); play.close(); play.fill()
image.unlockFocus()
guard let tiff = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff), let png = bitmap.representation(using: .png, properties: [:]) else { fatalError("Cannot render icon") }
try png.write(to: URL(fileURLWithPath: destination))
