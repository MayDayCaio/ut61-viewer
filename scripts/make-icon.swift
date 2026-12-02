// Renders the app icon to a 1024x1024 PNG.
// Usage: swift scripts/make-icon.swift <output.png>
import AppKit

let size = 1024
let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon-1024.png"

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha)
}

let teal = color(0x40D9BF)

guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
) else { fatalError("cannot create bitmap") }

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// Body: rounded square on the standard macOS icon grid (824 pt inside 1024).
let body = NSRect(x: 100, y: 100, width: 824, height: 824)
let bodyPath = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)
NSGraphicsContext.saveGraphicsState()
let drop = NSShadow()
drop.shadowColor = NSColor.black.withAlphaComponent(0.35)
drop.shadowBlurRadius = 24
drop.shadowOffset = NSSize(width: 0, height: -10)
drop.set()
color(0x1A1E23).setFill()
bodyPath.fill()
NSGraphicsContext.restoreGraphicsState()
NSGradient(starting: color(0x2C323A), ending: color(0x101317))!.draw(in: bodyPath, angle: -90)
color(0xFFFFFF, 0.08).setStroke()
bodyPath.lineWidth = 4
bodyPath.stroke()

// Screen.
let screen = NSRect(x: 180, y: 455, width: 664, height: 365)
let screenPath = NSBezierPath(roundedRect: screen, xRadius: 64, yRadius: 64)
NSGradient(starting: color(0x0E1517), ending: color(0x070B0C))!.draw(in: screenPath, angle: -90)
teal.withAlphaComponent(0.25).setStroke()
screenPath.lineWidth = 5
screenPath.stroke()

// Faint grid on the screen.
NSGraphicsContext.saveGraphicsState()
screenPath.addClip()
color(0xFFFFFF, 0.05).setStroke()
for i in 1..<4 {
    let y = screen.minY + screen.height * CGFloat(i) / 4
    let line = NSBezierPath()
    line.move(to: NSPoint(x: screen.minX, y: y))
    line.line(to: NSPoint(x: screen.maxX, y: y))
    line.lineWidth = 3
    line.stroke()
}

// Glowing measurement trace.
let trace = NSBezierPath()
let steps = 120
for i in 0...steps {
    let t = CGFloat(i) / CGFloat(steps)
    let x = screen.minX + 50 + t * (screen.width - 100)
    let y = screen.midY + 95 * sin(t * .pi * 2.6 + 0.4) * (0.55 + 0.45 * t)
    i == 0 ? trace.move(to: NSPoint(x: x, y: y)) : trace.line(to: NSPoint(x: x, y: y))
}
trace.lineWidth = 20
trace.lineCapStyle = .round
trace.lineJoinStyle = .round
let glow = NSShadow()
glow.shadowColor = teal.withAlphaComponent(0.9)
glow.shadowBlurRadius = 34
glow.shadowOffset = .zero
glow.set()
teal.setStroke()
trace.stroke()
NSGraphicsContext.restoreGraphicsState()

// Rotary dial.
let dialCenter = NSPoint(x: 512, y: 270)
let dial = NSBezierPath(ovalIn: NSRect(x: dialCenter.x - 115, y: dialCenter.y - 115, width: 230, height: 230))
NSGradient(starting: color(0x3A414A), ending: color(0x1B1F24))!.draw(in: dial, angle: -90)
color(0xFFFFFF, 0.12).setStroke()
dial.lineWidth = 5
dial.stroke()
let pointer = NSBezierPath()
pointer.move(to: dialCenter)
pointer.line(to: NSPoint(x: dialCenter.x + 62, y: dialCenter.y + 62))
pointer.lineWidth = 22
pointer.lineCapStyle = .round
teal.setStroke()
pointer.stroke()

// Probe jacks.
func jack(_ center: NSPoint, _ ring: NSColor) {
    let outer = NSBezierPath(ovalIn: NSRect(x: center.x - 42, y: center.y - 42, width: 84, height: 84))
    ring.setFill()
    outer.fill()
    let inner = NSBezierPath(ovalIn: NSRect(x: center.x - 18, y: center.y - 18, width: 36, height: 36))
    color(0x050607).setFill()
    inner.fill()
}
jack(NSPoint(x: 282, y: 240), color(0xE5484D))
jack(NSPoint(x: 742, y: 240), color(0x4A525C))

NSGraphicsContext.restoreGraphicsState()

guard let png = rep.representation(using: .png, properties: [:]) else { fatalError("cannot encode PNG") }
try png.write(to: URL(fileURLWithPath: output))
print("Wrote \(output)")
