import AppKit
import simd

/// How the snowman is drawn: three balls of snow lit from the upper left like the drift, a scarf in the stripes of Uzbek
/// atlas silk, a carrot, coal and twigs, and a black Chust doppi with white almond motifs.
enum SnowmanArt {
    static func drawBody() {
        snowball(center: NSPoint(x: 24, y: 20), radius: 20)
        snowball(center: NSPoint(x: 24, y: 50), radius: 16)
        for y in [42.0, 49.0, 56.0] {
            drawCoal(in: NSRect(x: 22.3, y: y - 1.7, width: 3.4, height: 3.4))
        }
        scarf()
    }

    static func drawHead() {
        snowball(center: NSPoint(x: 15, y: 14), radius: 12)
        let carrot = NSBezierPath()
        carrot.move(to: NSPoint(x: 16.5, y: 14.3))
        carrot.curve(to: NSPoint(x: 29, y: 11.2), controlPoint1: NSPoint(x: 21, y: 13.6), controlPoint2: NSPoint(x: 26, y: 12.2))
        carrot.curve(to: NSPoint(x: 16.5, y: 10.6), controlPoint1: NSPoint(x: 25, y: 10.9), controlPoint2: NSPoint(x: 20, y: 10.4))
        carrot.close()
        NSColor(srgbRed: 0.95, green: 0.5, blue: 0.12, alpha: 1).setFill()
        carrot.fill()
        NSColor(srgbRed: 0.72, green: 0.32, blue: 0.06, alpha: 1).setStroke()
        for x in [20.0, 23.5] {
            let line = NSBezierPath()
            line.move(to: NSPoint(x: x, y: 13.2 - (x - 20) * 0.25))
            line.line(to: NSPoint(x: x + 0.8, y: 11.2))
            line.lineWidth = 0.5
            line.stroke()
        }
        for (x, y) in [(10.6, 8.2), (12.7, 6.9), (15, 6.4), (17.3, 6.9), (19.4, 8.2)] {
            drawCoal(in: NSRect(x: x - 0.95, y: y - 0.95, width: 1.9, height: 1.9))
        }
    }

    static func drawCoal(in rect: NSRect) {
        NSColor(srgbRed: 0.11, green: 0.1, blue: 0.11, alpha: 1).setFill()
        NSBezierPath(ovalIn: rect).fill()
        NSColor(white: 1, alpha: 0.35).setFill()
        NSBezierPath(ovalIn: NSRect(x: rect.minX + rect.width * 0.25, y: rect.minY + rect.height * 0.55, width: rect.width * 0.25, height: rect.height * 0.25)).fill()
    }

    /// From the shoulder at the left to its tip at the right, with two shoots.
    static func drawTwig() {
        let bark = NSColor(srgbRed: 0.36, green: 0.24, blue: 0.14, alpha: 1)
        bark.setStroke()
        func stroke(_ points: [NSPoint], width: CGFloat) {
            let path = NSBezierPath()
            path.move(to: points[0])
            if points.count == 3 { path.curve(to: points[2], controlPoint1: points[1], controlPoint2: points[1]) } else { path.line(to: points[1]) }
            path.lineWidth = width
            path.lineCapStyle = .round
            path.stroke()
        }
        stroke([NSPoint(x: 1, y: 5), NSPoint(x: 14, y: 4.4), NSPoint(x: 28.5, y: 5.6)], width: 2.1)
        stroke([NSPoint(x: 19, y: 4.9), NSPoint(x: 25.5, y: 8.8)], width: 1.3)
        stroke([NSPoint(x: 23, y: 5.1), NSPoint(x: 27.5, y: 1.6)], width: 1.1)
    }

    /// Seen from the side: a four-sided cap, near black, a white stripe round its rim and white almonds on its sides.
    static func drawDoppi() {
        let cap = NSBezierPath()
        cap.move(to: NSPoint(x: 2, y: 0.5))
        cap.line(to: NSPoint(x: 3.2, y: 9))
        cap.curve(to: NSPoint(x: 13, y: 11.5), controlPoint1: NSPoint(x: 5, y: 11), controlPoint2: NSPoint(x: 9, y: 11.5))
        cap.curve(to: NSPoint(x: 22.8, y: 9), controlPoint1: NSPoint(x: 17, y: 11.5), controlPoint2: NSPoint(x: 21, y: 11))
        cap.line(to: NSPoint(x: 24, y: 0.5))
        cap.close()
        NSColor(srgbRed: 0.08, green: 0.08, blue: 0.09, alpha: 1).setFill()
        cap.fill()
        let white = NSColor(srgbRed: 0.97, green: 0.97, blue: 0.94, alpha: 1)
        white.setStroke()
        let rim = NSBezierPath()
        rim.move(to: NSPoint(x: 2.4, y: 2))
        rim.line(to: NSPoint(x: 23.6, y: 2))
        rim.lineWidth = 0.6
        rim.stroke()
        white.setFill()
        // The almond (bodom): a curled drop, its tip hooked over.
        for (x, width) in [(8.5, 1.0), (17.5, 1.0), (3.6, 0.45), (22.4, 0.45)] {
            let almond = NSBezierPath()
            almond.move(to: NSPoint(x: x, y: 3.2))
            almond.curve(to: NSPoint(x: x + 0.6 * width, y: 9.2), controlPoint1: NSPoint(x: x - 2.6 * width, y: 5), controlPoint2: NSPoint(x: x - 1.6 * width, y: 8.6))
            almond.curve(to: NSPoint(x: x + 1.9 * width, y: 7.6), controlPoint1: NSPoint(x: x + 1.5 * width, y: 9.6), controlPoint2: NSPoint(x: x + 2.1 * width, y: 8.6))
            almond.curve(to: NSPoint(x: x, y: 3.2), controlPoint1: NSPoint(x: x + 1.6 * width, y: 6), controlPoint2: NSPoint(x: x + 1.4 * width, y: 4.2))
            almond.fill()
        }
    }

    /// A snowball in a thin ring with four ticks, outlined so it shows on white windows too.
    static func drawSnowballCursor() {
        let center = NSPoint(x: 14, y: 14)
        let ring = NSBezierPath(ovalIn: NSRect(x: 2.5, y: 2.5, width: 23, height: 23))
        for (width, color) in [(3.0, NSColor(srgbRed: 0.05, green: 0.12, blue: 0.35, alpha: 0.8)), (1.2, NSColor.white)] {
            color.setStroke()
            ring.lineWidth = width
            ring.stroke()
            for (dx, dy) in [(0.0, 1.0), (0, -1), (1, 0), (-1, 0)] {
                let tick = NSBezierPath()
                tick.move(to: NSPoint(x: center.x + dx * 9, y: center.y + dy * 9))
                tick.line(to: NSPoint(x: center.x + dx * 13, y: center.y + dy * 13))
                tick.lineWidth = width
                tick.stroke()
            }
        }
        NSColor(srgbRed: 0.05, green: 0.12, blue: 0.35, alpha: 0.8).setFill()
        NSBezierPath(ovalIn: NSRect(x: 8.2, y: 8.2, width: 11.6, height: 11.6)).fill()
        snowball(center: center, radius: 5.2)
    }

    /// A ball of packed snow, bright toward the upper left and blue-grey in its shade.
    private static func snowball(center: NSPoint, radius: CGFloat) {
        let ball = NSBezierPath(ovalIn: NSRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        let gradient = NSGradient(colors: [
            NSColor(srgbRed: 0.995, green: 0.997, blue: 1, alpha: 1),
            NSColor(srgbRed: 0.93, green: 0.95, blue: 0.975, alpha: 1),
            NSColor(srgbRed: 0.78, green: 0.83, blue: 0.9, alpha: 1),
        ], atLocations: [0, 0.55, 1], colorSpace: .sRGB)
        gradient?.draw(in: ball, relativeCenterPosition: NSPoint(x: -0.35, y: 0.4))
    }

    /// Wound round his neck with one end hanging down his front, striped like atlas.
    private static func scarf() {
        let band = NSBezierPath(roundedRect: NSRect(x: 9.5, y: 59.5, width: 29, height: 7), xRadius: 3.5, yRadius: 3.5)
        stripe(band, slant: 4)
        let tail = NSBezierPath(roundedRect: NSRect(x: -3, y: -12, width: 6.5, height: 24), xRadius: 2, yRadius: 2)
        var turn = AffineTransform(translationByX: 31, byY: 52)
        turn.rotate(byDegrees: 12)
        tail.transform(using: turn)
        stripe(tail, slant: 0)
    }

    private static func stripe(_ shape: NSBezierPath, slant: CGFloat) {
        NSGraphicsContext.saveGraphicsState()
        shape.addClip()
        let box = shape.bounds
        var k = 0
        var y = box.minY - 20
        while y < box.maxY + 20 {
            Garland.colors[k % Garland.colors.count].setFill()
            let strip = NSBezierPath()
            strip.move(to: NSPoint(x: box.minX - 10, y: y))
            strip.line(to: NSPoint(x: box.maxX + 10, y: y + slant))
            strip.line(to: NSPoint(x: box.maxX + 10, y: y + slant + 2.6))
            strip.line(to: NSPoint(x: box.minX - 10, y: y + 2.6))
            strip.close()
            strip.fill()
            k += 1
            y += 2.4
        }
        NSGraphicsContext.restoreGraphicsState()
        NSColor(white: 0, alpha: 0.18).setStroke()
        shape.lineWidth = 0.5
        shape.stroke()
    }
}

extension Snowman {
    /// Him, piece by piece, as he stands, rises out of the drift or sinks back into it, and his doppi wherever it is.
    var pictures: [PictureSprite] {
        func size(_ picture: Picture) -> SIMD2<Float> {
            let size = Pictures.size(of: picture)
            return SIMD2(Float(size.width), Float(size.height))
        }
        func rotate(_ v: SIMD2<Float>, _ angle: Float) -> SIMD2<Float> {
            SIMD2(v.x * cos(angle) - v.y * sin(angle), v.x * sin(angle) + v.y * cos(angle))
        }
        var sprites: [PictureSprite] = []
        let foot = SIMD2(x, base + hop - (1 - form) * (Self.height + 6))
        // His head sits low in the scarf, which wraps the top of his body.
        let neck = foot + rotate(SIMD2(0, 51), wobble)
        let headTurn = wobble * 1.4
        // The doppi sits down over the top of his head.
        let headTop = neck + rotate(SIMD2(0, 21), headTurn)
        if form > 0 {
            // The twigs and the head go in first, so the body hides where the arms are stuck in and the scarf the neck.
            let rest: Float = 0.45
            sprites.append(PictureSprite(picture: .twig, position: foot + rotate(SIMD2(12.5, 40.5), wobble), size: size(.twig), pivot: SIMD2(0.02, 0.5),
                                         angle: wobble - rest + wave * 1.5 + waveSwing * 0.3, lit: 0.5))
            sprites.append(PictureSprite(picture: .twig, position: foot + rotate(SIMD2(-12.5, 40.5), wobble), size: size(.twig), pivot: SIMD2(0.02, 0.5),
                                         angle: wobble + rest, flip: true, lit: 0.5))
            sprites.append(PictureSprite(picture: .snowmanHead, position: neck, size: size(.snowmanHead), pivot: SIMD2(0.5, 0), angle: headTurn))
            let eyes = neck + rotate(SIMD2(0, 17.8), headTurn) + gaze * 1.5
            for side: Float in [-1, 1] {
                sprites.append(PictureSprite(picture: .coal, position: eyes + rotate(SIMD2(side * 5, 0), headTurn), size: SIMD2(3.8, 3.8),
                                             pivot: SIMD2(0.5, 0.5), lit: 0.5))
            }
            sprites.append(PictureSprite(picture: .snowmanBody, position: foot, size: size(.snowmanBody), pivot: SIMD2(0.5, 0), angle: wobble))
        }
        let doppi = size(.doppi)
        switch hat {
        case .onHead where form > 0:
            sprites.append(PictureSprite(picture: .doppi, position: headTop, size: doppi, pivot: SIMD2(0.5, 0.05), angle: headTurn + 0.08, lit: 0.5))
        case .onHead:
            break
        case .flying(let position, let angle):
            sprites.append(PictureSprite(picture: .doppi, position: position, size: doppi, pivot: SIMD2(0.5, 0.05), angle: angle, lit: 0.5))
        case .lying(let position):
            sprites.append(PictureSprite(picture: .doppi, position: position + SIMD2(0, -1.5), size: doppi, pivot: SIMD2(0.5, 0.05), angle: 0.25, lit: 0.5))
        case .returning(let from, let progress):
            let ease = progress * progress * (3 - 2 * progress)
            let position = from + (headTop - from) * ease + SIMD2(0, sin(progress * .pi) * 14)
            sprites.append(PictureSprite(picture: .doppi, position: position, size: doppi, pivot: SIMD2(0.5, 0.05),
                                         angle: 0.25 + (headTurn + 0.08 - 0.25) * ease, lit: 0.5))
        }
        return sprites
    }
}
