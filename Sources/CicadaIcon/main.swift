import AppKit

let brandBlue = NSColor(srgbRed: 0.114, green: 0.306, blue: 0.847, alpha: 1)
let ink = NSColor(srgbRed: 0.082, green: 0.09, blue: 0.11, alpha: 1)

enum CicadaLogo {
    static let orange = rgb(0xF97316)
    static let blue = rgb(0x2563EB)
    static let lightBlue = rgb(0x60A5FA)
    static let spine = rgb(0xDBEAFE)
    static let ink = rgb(0x1E293B)
    static let muted = rgb(0x94A3B8)
    static let white = CGColor(gray: 1, alpha: 1)

    static func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }
    static func gradient(_ stops: [(UInt32, CGFloat)], at locations: [CGFloat]) -> CGGradient {
        CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: stops.map { rgb($0.0, $0.1) } as CFArray,
                   locations: locations)!
    }
    static func sparkle(_ c: CGContext, cx: CGFloat, cy: CGFloat, r: CGFloat) {
        c.move(to: CGPoint(x: cx, y: cy - r))
        c.addQuadCurve(to: CGPoint(x: cx + r, y: cy), control: CGPoint(x: cx + r * 0.22, y: cy - r * 0.22))
        c.addQuadCurve(to: CGPoint(x: cx, y: cy + r), control: CGPoint(x: cx + r * 0.22, y: cy + r * 0.22))
        c.addQuadCurve(to: CGPoint(x: cx - r, y: cy), control: CGPoint(x: cx - r * 0.22, y: cy + r * 0.22))
        c.addQuadCurve(to: CGPoint(x: cx, y: cy - r), control: CGPoint(x: cx - r * 0.22, y: cy - r * 0.22))
        c.closePath()
    }

    static func drawIcon(_ c: CGContext, unit: CGFloat) {
        c.saveGState()
        c.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: 100, height: 100), cornerWidth: 23, cornerHeight: 23, transform: nil))
        c.clip()
        c.drawLinearGradient(gradient([(0x2563EB, 1), (0x1D4ED8, 1), (0x1E1B4B, 1)], at: [0, 0.5, 1]),
                             start: CGPoint(x: 10, y: 10), end: CGPoint(x: 92, y: 92), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        c.drawLinearGradient(gradient([(0xFFFFFF, 0.16), (0xFFFFFF, 0)], at: [0, 1]),
                             start: .zero, end: CGPoint(x: 0, y: 54), options: [])

        let nb = CGPath(roundedRect: CGRect(x: 14, y: 14, width: 70, height: 72), cornerWidth: 11, cornerHeight: 11, transform: nil)
        c.saveGState()
        c.setShadow(offset: CGSize(width: 0, height: 2 * unit), blur: 5 * unit, color: rgb(0x0F172A, 0.35))
        c.setFillColor(white); c.addPath(nb); c.fillPath()
        c.restoreGState()

        c.saveGState()
        c.addPath(nb); c.clip()
        c.drawLinearGradient(gradient([(0xFFFFFF, 1), (0xF1F5F9, 1)], at: [0, 1]),
                             start: CGPoint(x: 14, y: 14), end: CGPoint(x: 84, y: 86), options: [])
        c.setFillColor(spine)
        c.fill(CGRect(x: 14, y: 14, width: 14, height: 72))
        c.restoreGState()

        c.setLineCap(.round)
        c.setLineWidth(5.5)
        for (bx, y1, y2, col) in [(39.0, 35.0, 49.0, blue), (49.0, 29.0, 55.0, orange),
                                  (59.0, 36.0, 48.0, blue), (69.0, 39.0, 45.0, lightBlue)] {
            c.setStrokeColor(col)
            c.move(to: CGPoint(x: bx, y: y1)); c.addLine(to: CGPoint(x: bx, y: y2)); c.strokePath()
        }

        c.setLineWidth(5.2)
        c.setStrokeColor(ink); c.move(to: CGPoint(x: 39, y: 65)); c.addLine(to: CGPoint(x: 70, y: 65)); c.strokePath()
        c.setStrokeColor(muted); c.move(to: CGPoint(x: 39, y: 75)); c.addLine(to: CGPoint(x: 58, y: 75)); c.strokePath()

        c.setFillColor(orange)
        sparkle(c, cx: 81, cy: 18, r: 10.5)
        c.fillPath()
        c.restoreGState()
    }
}

func render(_ px: Int, dev: Bool, ios: Bool = false) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = CGFloat(px) / 1024
    let body = ios ? NSRect(x: -80 * s, y: -80 * s, width: 1184 * s, height: 1184 * s) : NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s)
    let squircle = ios ? NSBezierPath(rect: NSRect(x: 0, y: 0, width: 1024 * s, height: 1024 * s))
        : NSBezierPath(roundedRect: body, xRadius: 185 * s, yRadius: 185 * s)
    if !ios {
        let shadow = NSShadow()
        shadow.shadowBlurRadius = 20 * s
        shadow.shadowOffset = NSSize(width: 0, height: -8 * s)
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
        shadow.set()
    }
    brandBlue.setFill()
    squircle.fill()
    NSShadow().set()

    let c = NSGraphicsContext.current!.cgContext
    c.saveGState()
    c.translateBy(x: body.minX, y: body.maxY)
    c.scaleBy(x: body.width / 100, y: -body.height / 100)
    CicadaLogo.drawIcon(c, unit: body.width / 100)
    c.restoreGState()

    if dev {
        NSGraphicsContext.saveGraphicsState()
        squircle.addClip()
        ink.setFill()
        let band = ios ? NSRect(x: 0, y: 0, width: 1024 * s, height: 190 * s) : NSRect(x: body.minX, y: body.minY, width: body.width, height: 170 * s)
        band.fill()
        let font = NSFont.systemFont(ofSize: 110 * s, weight: .heavy)
        let text = NSAttributedString(string: "DEV", attributes: [
            .font: font, .foregroundColor: NSColor.white, .kern: 14 * s,
        ])
        let size = text.size()
        text.draw(at: NSPoint(x: band.midX - size.width / 2 + 7 * s, y: band.minY + (band.height - size.height) / 2 + 6 * s))
        NSGraphicsContext.restoreGraphicsState()
    }
    NSGraphicsContext.restoreGraphicsState()
    if ios, let image = rep.cgImage,
       let opaque = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) {
        opaque.draw(image, in: CGRect(x: 0, y: 0, width: px, height: px))
        if let flat = opaque.makeImage() { return NSBitmapImageRep(cgImage: flat).representation(using: .png, properties: [:])! }
    }
    return rep.representation(using: .png, properties: [:])!
}

let args = Array(CommandLine.arguments.dropFirst())
let dev = args.contains("--dev")
if let i = args.firstIndex(of: "--ios"), i + 1 < args.count {
    try render(1024, dev: dev, ios: true).write(to: URL(fileURLWithPath: args[i + 1]))
    exit(0)
}
let out = URL(fileURLWithPath: args.first { $0 != "--dev" } ?? "AppIcon.iconset")
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    try render(size, dev: dev).write(to: out.appendingPathComponent("icon_\(size)x\(size).png"))
    try render(size * 2, dev: dev).write(to: out.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
