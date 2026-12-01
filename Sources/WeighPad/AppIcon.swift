import AppKit

/// WeighPad's icon, drawn in code: a classic weight standing on a trackpad, with
/// pressure rippling out beneath it.
enum AppIcon {
    static func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: a)
    }

    static func cgImage(size: Int) -> CGImage {
        let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)
        draw(ctx)
        return ctx.makeImage()!
    }

    static func image(size: CGFloat) -> NSImage {
        NSImage(cgImage: cgImage(size: Int(size * 2)), size: NSSize(width: size, height: size))
    }

    static func draw(_ ctx: CGContext) {
        let tile = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 185, cornerHeight: 185, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: rgb(0x000000, 0.32))
        ctx.addPath(tile)
        ctx.setFillColor(rgb(0x2FA4E7))
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(tile)
        ctx.clip()
        let bg = CGGradient(colorsSpace: nil, colors: [rgb(0x6CF5CF), rgb(0x2FA4E7), rgb(0x4144B8)] as CFArray, locations: [0, 0.5, 1])!
        ctx.drawLinearGradient(bg, start: CGPoint(x: 170, y: 924), end: CGPoint(x: 860, y: 100), options: [])
        let glow = CGGradient(colorsSpace: nil, colors: [rgb(0xFFFFFF, 0.35), rgb(0xFFFFFF, 0)] as CFArray, locations: [0, 1])!
        ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 500, y: 560), startRadius: 0,
                               endCenter: CGPoint(x: 500, y: 560), endRadius: 420, options: [])
        let gloss = CGGradient(colorsSpace: nil, colors: [rgb(0xFFFFFF, 0.18), rgb(0xFFFFFF, 0)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(gloss, start: CGPoint(x: 0, y: 924), end: CGPoint(x: 0, y: 600), options: [])
        ctx.restoreGState()

        ctx.saveGState()
        ctx.translateBy(x: 0, y: 44)   // centre the artwork in the tile
        drawTrackpad(ctx)
        drawRipples(ctx)
        drawWeight(ctx)
        ctx.restoreGState()
    }

    /// A four-cornered shape with rounded corners.
    private static func roundedQuad(_ points: [CGPoint], radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        let last = points[points.count - 1]
        path.move(to: CGPoint(x: (last.x + points[0].x) / 2, y: (last.y + points[0].y) / 2))
        for i in 0..<points.count {
            path.addArc(tangent1End: points[i], tangent2End: points[(i + 1) % points.count], radius: radius)
        }
        path.closeSubpath()
        return path
    }

    /// The trackpad, seen from slightly above.
    private static func drawTrackpad(_ ctx: CGContext) {
        let corners = [CGPoint(x: 196, y: 280), CGPoint(x: 828, y: 280), CGPoint(x: 738, y: 556), CGPoint(x: 286, y: 556)]
        let edge = roundedQuad(corners.map { CGPoint(x: $0.x, y: $0.y - 30) }, radius: 42)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 30, color: rgb(0x10164A, 0.45))
        ctx.addPath(edge)
        ctx.setFillColor(rgb(0x8C95A6))
        ctx.fillPath()
        ctx.restoreGState()

        let surface = roundedQuad(corners, radius: 42)
        ctx.saveGState()
        ctx.addPath(surface)
        ctx.clip()
        let metal = CGGradient(colorsSpace: nil, colors: [rgb(0xD3D9E3), rgb(0xF8FAFD)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(metal, start: CGPoint(x: 0, y: 280), end: CGPoint(x: 0, y: 556), options: [])
        ctx.restoreGState()
        ctx.addPath(surface)
        ctx.setStrokeColor(rgb(0xFFFFFF, 0.7))
        ctx.setLineWidth(3)
        ctx.strokePath()
    }

    /// Pressure rippling out from under the weight.
    private static func drawRipples(_ ctx: CGContext) {
        let centre = CGPoint(x: 512, y: 396)
        for (radius, alpha, width) in [(CGFloat(162), CGFloat(0.75), CGFloat(10)), (226, 0.45, 8), (290, 0.22, 7)] {
            let rect = CGRect(x: centre.x - radius, y: centre.y - radius * 0.3, width: radius * 2, height: radius * 0.6)
            ctx.addEllipse(in: rect)
            ctx.setStrokeColor(rgb(0x1FB3A0, alpha))
            ctx.setLineWidth(width)
            ctx.strokePath()
        }
    }

    /// A classic iron weight with a ring handle, marked "g".
    private static func drawWeight(_ ctx: CGContext) {
        // Shadow under the weight
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 24, color: rgb(0x0B1030, 0.45))
        ctx.addEllipse(in: CGRect(x: 512 - 128, y: 396 - 26, width: 256, height: 52))
        ctx.setFillColor(rgb(0x0B1030, 0.35))
        ctx.fillPath()
        ctx.restoreGState()

        let graphite = CGGradient(colorsSpace: nil, colors: [rgb(0x5A6478), rgb(0x2A303C), rgb(0x1A1E26)] as CFArray, locations: [0, 0.55, 1])!

        // Ring handle
        let ring = CGMutablePath()
        ring.addEllipse(in: CGRect(x: 512 - 50, y: 600 - 50, width: 100, height: 100))
        ring.addEllipse(in: CGRect(x: 512 - 24, y: 600 - 24, width: 48, height: 48))
        ctx.saveGState()
        ctx.addPath(ring)
        ctx.clip(using: .evenOdd)
        ctx.drawLinearGradient(graphite, start: CGPoint(x: 462, y: 650), end: CGPoint(x: 562, y: 550), options: [])
        ctx.restoreGState()

        // Body: a tapered block
        let body = roundedQuad([CGPoint(x: 388, y: 396), CGPoint(x: 636, y: 396), CGPoint(x: 596, y: 566), CGPoint(x: 428, y: 566)], radius: 26)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: rgb(0x0B1030, 0.4))
        ctx.addPath(body)
        ctx.setFillColor(rgb(0x2A303C))
        ctx.fillPath()
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(body)
        ctx.clip()
        ctx.drawLinearGradient(graphite, start: CGPoint(x: 400, y: 566), end: CGPoint(x: 640, y: 396), options: [])
        ctx.restoreGState()
        ctx.addPath(body)
        ctx.setStrokeColor(rgb(0xFFFFFF, 0.16))
        ctx.setLineWidth(3)
        ctx.strokePath()

        // The "g" mark
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
        let base = NSFont.systemFont(ofSize: 132, weight: .heavy)
        let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 132) } ?? base
        let mark = NSAttributedString(string: "g", attributes: [
            .font: font,
            .foregroundColor: NSColor(srgbRed: 0.42, green: 0.96, blue: 0.81, alpha: 1),
        ])
        let size = mark.size()
        mark.draw(at: NSPoint(x: 512 - size.width / 2, y: 478 - size.height / 2))
        NSGraphicsContext.restoreGraphicsState()
    }

    static func writeIconSet(to dir: String) {
        let url = URL(fileURLWithPath: dir)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        for (points, scale) in [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)] {
            let name = scale == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
            try? NSBitmapImageRep(cgImage: cgImage(size: points * scale)).representation(using: .png, properties: [:])?
                .write(to: url.appendingPathComponent(name))
        }
        print("wrote \(url.path)")
    }
}
