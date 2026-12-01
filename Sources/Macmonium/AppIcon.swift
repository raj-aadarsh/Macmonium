import AppKit

/// Macmonium's icon, drawn in code: a MacBook opened like a harmonium — the lid
/// is the bellows, the base is a row of keys — with music drifting out.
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
        ctx.setFillColor(rgb(0xE8643A))
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(tile)
        ctx.clip()
        let bg = CGGradient(colorsSpace: nil, colors: [rgb(0xFFC85E), rgb(0xF47A3B), rgb(0xB42649)] as CFArray, locations: [0, 0.5, 1])!
        ctx.drawLinearGradient(bg, start: CGPoint(x: 170, y: 924), end: CGPoint(x: 860, y: 100), options: [])
        let glow = CGGradient(colorsSpace: nil, colors: [rgb(0xFFF3D1, 0.45), rgb(0xFFF3D1, 0)] as CFArray, locations: [0, 1])!
        ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 430, y: 560), startRadius: 0,
                               endCenter: CGPoint(x: 430, y: 560), endRadius: 430, options: [])
        let gloss = CGGradient(colorsSpace: nil, colors: [rgb(0xFFFFFF, 0.18), rgb(0xFFFFFF, 0)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(gloss, start: CGPoint(x: 0, y: 924), end: CGPoint(x: 0, y: 600), options: [])
        ctx.restoreGState()

        let hinge = CGPoint(x: 232, y: 394)
        let opening: CGFloat = 50 * .pi / 180
        let reach: CGFloat = 520
        ctx.saveGState()
        ctx.translateBy(x: -16, y: -46)   // centre the artwork in the tile
        drawBellows(ctx, hinge: hinge, opening: opening, reach: reach)
        drawLid(ctx, hinge: hinge, opening: opening, reach: reach)
        drawBase(ctx)
        drawNotes(ctx)
        ctx.restoreGState()
    }

    /// Pleated bellows fanning out between the base and the lid.
    private static func drawBellows(_ ctx: CGContext, hinge: CGPoint, opening: CGFloat, reach: CGFloat) {
        let folds = 7
        var outer: [CGPoint] = []
        for i in 0...(folds * 2) {
            let a = opening * CGFloat(i) / CGFloat(folds * 2)
            let r = reach * (i % 2 == 0 ? 0.985 : 0.875)
            outer.append(CGPoint(x: hinge.x + cos(a) * r, y: hinge.y + sin(a) * r))
        }
        let fan = CGMutablePath()
        fan.move(to: hinge)
        fan.addLines(between: outer)
        fan.closeSubpath()
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: rgb(0x4A0718, 0.45))
        ctx.addPath(fan)
        ctx.setFillColor(rgb(0x7E1733))
        ctx.fillPath()
        ctx.restoreGState()
        for i in 0..<(outer.count - 1) {
            let pleat = CGMutablePath()
            pleat.move(to: hinge)
            pleat.addLine(to: outer[i])
            pleat.addLine(to: outer[i + 1])
            pleat.closeSubpath()
            ctx.addPath(pleat)
            ctx.setFillColor(i % 2 == 0 ? rgb(0xB12F4D) : rgb(0x6E1230))
            ctx.fillPath()
        }
        let edge = CGMutablePath()
        edge.addLines(between: outer)
        ctx.addPath(edge)
        ctx.setStrokeColor(rgb(0xFCE8C2))
        ctx.setLineWidth(11)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        ctx.strokePath()
    }

    /// The lid: an aluminium slab rising from the hinge.
    private static func drawLid(_ ctx: CGContext, hinge: CGPoint, opening: CGFloat, reach: CGFloat) {
        var t = CGAffineTransform(translationX: hinge.x, y: hinge.y).rotated(by: opening)
        let lid = CGPath(roundedRect: CGRect(x: -16, y: 0, width: reach + 36, height: 36), cornerWidth: 18, cornerHeight: 18, transform: &t)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: rgb(0x3A0414, 0.4))
        ctx.addPath(lid)
        ctx.setFillColor(rgb(0xDDE0E6))
        ctx.fillPath()
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(lid)
        ctx.clip()
        let normal = CGPoint(x: -sin(opening), y: cos(opening))
        let metal = CGGradient(colorsSpace: nil, colors: [rgb(0xB9BEC8), rgb(0xFFFFFF)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(metal, start: hinge, end: CGPoint(x: hinge.x + normal.x * 36, y: hinge.y + normal.y * 36),
                               options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        ctx.restoreGState()
    }

    /// The base: an aluminium slab whose front is a row of harmonium keys.
    private static func drawBase(_ ctx: CGContext) {
        let body = CGPath(roundedRect: CGRect(x: 200, y: 288, width: 628, height: 108), cornerWidth: 28, cornerHeight: 28, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: rgb(0x3A0414, 0.45))
        ctx.addPath(body)
        ctx.setFillColor(rgb(0xD9DCE3))
        ctx.fillPath()
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(body)
        ctx.clip()
        let metal = CGGradient(colorsSpace: nil, colors: [rgb(0xFFFFFF), rgb(0xC2C6CF)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(metal, start: CGPoint(x: 0, y: 396), end: CGPoint(x: 0, y: 288), options: [])
        ctx.restoreGState()

        let keys = CGRect(x: 226, y: 306, width: 576, height: 70)
        let whiteCount = 12
        let w = keys.width / CGFloat(whiteCount)
        ctx.addPath(CGPath(roundedRect: keys.insetBy(dx: -6, dy: -6), cornerWidth: 12, cornerHeight: 12, transform: nil))
        ctx.setFillColor(rgb(0x2B1712))
        ctx.fillPath()
        for i in 0..<whiteCount {
            let r = CGRect(x: keys.minX + CGFloat(i) * w + 2, y: keys.minY, width: w - 4, height: keys.height)
            ctx.addPath(CGPath(roundedRect: r, cornerWidth: 6, cornerHeight: 6, transform: nil))
            ctx.setFillColor(rgb(0xFFF8EA))
            ctx.fillPath()
        }
        // C D E F G A B C D E F G → black keys after C, D, F, G, A, C, D, F
        for i in [0, 1, 3, 4, 5, 7, 8, 10] {
            let r = CGRect(x: keys.minX + CGFloat(i + 1) * w - 15, y: keys.minY + 30, width: 30, height: keys.height - 30)
            ctx.addPath(CGPath(roundedRect: r, cornerWidth: 5, cornerHeight: 5, transform: nil))
            ctx.setFillColor(rgb(0x241416))
            ctx.fillPath()
        }
    }

    /// Two beamed notes drifting out of the bellows.
    private static func drawNotes(_ ctx: CGContext) {
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: rgb(0x5A0A20, 0.45))
        ctx.setFillColor(rgb(0xFFF6E2))
        let heads = [CGPoint(x: 742, y: 628), CGPoint(x: 836, y: 668)]
        let path = CGMutablePath()
        for h in heads {
            var t = CGAffineTransform(translationX: h.x, y: h.y).rotated(by: 0.42)
            path.addPath(CGPath(ellipseIn: CGRect(x: -34, y: -25, width: 68, height: 50), transform: &t))
        }
        let stemWidth: CGFloat = 13
        let stemHeight: CGFloat = 140
        let stems = heads.map { CGRect(x: $0.x + 20, y: $0.y + 4, width: stemWidth, height: stemHeight) }
        for s in stems { path.addRect(s) }
        let a = CGPoint(x: stems[0].minX, y: stems[0].maxY)
        let b = CGPoint(x: stems[1].maxX, y: stems[1].maxY)
        path.move(to: CGPoint(x: a.x, y: a.y - 28))
        path.addLine(to: CGPoint(x: b.x, y: b.y - 28))
        path.addLine(to: b)
        path.addLine(to: a)
        path.closeSubpath()
        ctx.addPath(path)
        ctx.fillPath()
        ctx.restoreGState()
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
