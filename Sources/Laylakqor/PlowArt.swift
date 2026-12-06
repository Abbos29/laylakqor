import AppKit
import simd

/// How the snowplow is drawn: a small orange municipal truck seen from the side, its blade striped in white.
enum PlowArt {
    private static let orange = NSColor(srgbRed: 0.96, green: 0.52, blue: 0.1, alpha: 1)
    private static let shade = NSColor(srgbRed: 0.8, green: 0.38, blue: 0.06, alpha: 1)
    private static let steel = NSColor(srgbRed: 0.33, green: 0.35, blue: 0.38, alpha: 1)

    static func drawBody() {
        // The chassis, under all of it.
        steel.setFill()
        NSBezierPath(roundedRect: NSRect(x: 4, y: 6, width: 72, height: 9), xRadius: 2, yRadius: 2).fill()
        // The box behind the cab, for grit.
        shade.setFill()
        NSBezierPath(roundedRect: NSRect(x: 6, y: 13, width: 33, height: 17), xRadius: 2.5, yRadius: 2.5).fill()
        orange.setFill()
        NSBezierPath(roundedRect: NSRect(x: 7.5, y: 14.5, width: 30, height: 14), xRadius: 2, yRadius: 2).fill()
        // The exhaust pipe, up behind the cab.
        steel.setFill()
        NSBezierPath(roundedRect: NSRect(x: 38.5, y: 26, width: 3, height: 13), xRadius: 1, yRadius: 1).fill()
        // The cab, with its window.
        let cab = NSBezierPath()
        cab.move(to: NSPoint(x: 41, y: 13))
        cab.line(to: NSPoint(x: 41, y: 35))
        cab.line(to: NSPoint(x: 62, y: 35))
        cab.curve(to: NSPoint(x: 71, y: 24), controlPoint1: NSPoint(x: 67, y: 35), controlPoint2: NSPoint(x: 71, y: 30))
        cab.line(to: NSPoint(x: 71, y: 13))
        cab.close()
        orange.setFill()
        cab.fill()
        let window = NSBezierPath()
        window.move(to: NSPoint(x: 49, y: 23))
        window.line(to: NSPoint(x: 49, y: 32))
        window.line(to: NSPoint(x: 61, y: 32))
        window.curve(to: NSPoint(x: 67.5, y: 23), controlPoint1: NSPoint(x: 65, y: 32), controlPoint2: NSPoint(x: 67.5, y: 28))
        window.close()
        NSColor(srgbRed: 0.62, green: 0.8, blue: 0.95, alpha: 1).setFill()
        window.fill()
        shade.setStroke()
        let door = NSBezierPath()
        door.move(to: NSPoint(x: 47, y: 14))
        door.line(to: NSPoint(x: 47, y: 33))
        door.lineWidth = 0.7
        door.stroke()
        // The blade in front, curved, with white stripes and a steel edge.
        let blade = NSBezierPath()
        blade.move(to: NSPoint(x: 76, y: 1))
        blade.curve(to: NSPoint(x: 80, y: 27), controlPoint1: NSPoint(x: 84, y: 8), controlPoint2: NSPoint(x: 84, y: 20))
        blade.line(to: NSPoint(x: 91, y: 27))
        blade.curve(to: NSPoint(x: 88, y: 1), controlPoint1: NSPoint(x: 94, y: 18), controlPoint2: NSPoint(x: 94, y: 6))
        blade.close()
        orange.setFill()
        blade.fill()
        NSGraphicsContext.saveGraphicsState()
        blade.addClip()
        NSColor(white: 0.98, alpha: 1).setFill()
        for k in 0..<5 {
            let y = CGFloat(k) * 6.5 - 2
            let stripe = NSBezierPath()
            stripe.move(to: NSPoint(x: 74, y: y))
            stripe.line(to: NSPoint(x: 94, y: y + 9))
            stripe.line(to: NSPoint(x: 94, y: y + 12))
            stripe.line(to: NSPoint(x: 74, y: y + 3))
            stripe.close()
            stripe.fill()
        }
        NSGraphicsContext.restoreGraphicsState()
        steel.setFill()
        NSBezierPath(rect: NSRect(x: 76, y: 0.5, width: 12.5, height: 2)).fill()
        // The arm holding the blade.
        NSBezierPath(rect: NSRect(x: 70, y: 9, width: 9, height: 3)).fill()
    }

    static func drawWheel() {
        NSColor(srgbRed: 0.1, green: 0.1, blue: 0.11, alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(x: 0.5, y: 0.5, width: 13, height: 13)).fill()
        NSColor(srgbRed: 0.62, green: 0.64, blue: 0.67, alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(x: 4, y: 4, width: 6, height: 6)).fill()
        // A notch, so it is seen to turn.
        NSColor(srgbRed: 0.1, green: 0.1, blue: 0.11, alpha: 1).setFill()
        NSBezierPath(rect: NSRect(x: 6.4, y: 7, width: 1.2, height: 3)).fill()
    }

    /// Snow heaped against the blade, steep on its side and falling away ahead.
    static func drawRidge() {
        let heap = NSBezierPath()
        heap.move(to: NSPoint(x: 1.5, y: 0))
        heap.line(to: NSPoint(x: 0.5, y: 20))
        heap.curve(to: NSPoint(x: 9, y: 23), controlPoint1: NSPoint(x: 2, y: 23.5), controlPoint2: NSPoint(x: 5, y: 24))
        heap.curve(to: NSPoint(x: 34, y: 0), controlPoint1: NSPoint(x: 20, y: 20), controlPoint2: NSPoint(x: 26, y: 4))
        heap.close()
        let gradient = NSGradient(colors: [
            NSColor(srgbRed: 0.995, green: 0.997, blue: 1, alpha: 1),
            NSColor(srgbRed: 0.93, green: 0.95, blue: 0.975, alpha: 1),
            NSColor(srgbRed: 0.8, green: 0.85, blue: 0.91, alpha: 1),
        ], atLocations: [0, 0.6, 1], colorSpace: .sRGB)
        gradient?.draw(in: heap, angle: -70)
    }

    static func drawBeacon() {
        let center = CGPoint(x: 7, y: 7)
        let glow = NSGradient(colors: [
            NSColor(srgbRed: 1, green: 0.78, blue: 0.2, alpha: 0.9),
            NSColor(srgbRed: 1, green: 0.62, blue: 0.1, alpha: 0),
        ])
        glow?.draw(fromCenter: center, radius: 0, toCenter: center, radius: 7, options: [])
        NSColor(srgbRed: 1, green: 0.85, blue: 0.35, alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(x: 5, y: 5, width: 4, height: 4)).fill()
    }
}

extension Plow {
    /// The truck as it drives along `ground`, its blade at `front`, turned the way it goes.
    func pictures(on ground: SnowLayer, width: Float) -> [PictureSprite] {
        func size(_ picture: Picture) -> SIMD2<Float> {
            let size = Pictures.size(of: picture)
            return SIMD2(Float(size.width), Float(size.height))
        }
        // It runs on what the blade leaves: the lowest of the drift under it, never up onto a heap it went round.
        let ends = [ground.clampedIndex(at: front), ground.clampedIndex(at: front - direction * Self.length)]
        let road = min((ends.min()!...ends.max()!).map(ground.surface).min() ?? ground.base.y, ground.base.y + 6)
        let flip = direction < 0
        let time = travelled / Self.speed
        let blink = max(0, sin(time * 2 * .pi * 1.5))
        // The wheels stand on the road, half in their arches; the body rides on them.
        let wheel = size(.plowWheel).y / 2
        let floor = road + wheel - 1.5
        var sprites: [PictureSprite] = []
        for offset: Float in [73.8, 34] {
            sprites.append(PictureSprite(picture: .plowWheel, position: SIMD2(front - direction * offset, road + wheel), size: size(.plowWheel),
                                         pivot: SIMD2(0.5, 0.5), angle: -direction * travelled / wheel, lit: 0.6))
        }
        sprites.append(PictureSprite(picture: .plowBody, position: SIMD2(front, floor), size: size(.plowBody), pivot: SIMD2(1, 0), flip: flip, lit: 0.6))
        // The ridge before the blade, on the drift still to be cleared, growing with what it holds, up to the blade's top.
        if carried > 0 {
            let fill = min(1, carried / Self.ridgeRoom).squareRoot()
            let bladeTop = floor - road + size(.plowBody).y * 0.45
            sprites.append(PictureSprite(picture: .ridge, position: SIMD2(front - direction * 2, road + 1),
                                         size: SIMD2(22 + 12 * fill, min(Self.blade + 4, bladeTop - 1) * fill), pivot: SIMD2(0, 0), flip: flip))
        }
        // The amber light on the cab's roof.
        sprites.append(PictureSprite(picture: .beacon, position: SIMD2(front - direction * 35.9, floor + size(.plowBody).y * 0.89 + 3.5),
                                     size: size(.beacon), pivot: SIMD2(0.5, 0.5), alpha: 0.25 + 0.75 * blink, lit: 0))
        return sprites
    }
}
