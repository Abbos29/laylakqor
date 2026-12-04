// Draws the app icon at 1024 px: a white stork, laylak, flying through large flakes of snow.
// Usage: swift scripts/make-icon.swift <output.png>
import AppKit

let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func gradient(_ colors: [CGColor], _ locations: [CGFloat]) -> CGGradient {
    CGGradient(colorsSpace: space, colors: colors as CFArray, locations: locations)!
}

func path(_ build: (CGMutablePath) -> Void) -> CGPath {
    let path = CGMutablePath()
    build(path)
    return path
}

func fill(_ path: CGPath, _ color: CGColor) {
    ctx.addPath(path)
    ctx.setFillColor(color)
    ctx.fillPath()
}

/// A six-armed flake with two pairs of twigs on each arm.
func flake(at center: CGPoint, radius: CGFloat, turn: CGFloat, alpha: CGFloat) {
    ctx.saveGState()
    ctx.translateBy(x: center.x, y: center.y)
    ctx.rotate(by: turn)
    ctx.setStrokeColor(color(0xffffff, alpha))
    ctx.setLineWidth(radius * 0.15)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    let arms = CGMutablePath()
    for k in 0..<6 {
        let turn = CGAffineTransform(rotationAngle: CGFloat(k) * .pi / 3)
        arms.move(to: .zero, transform: turn)
        arms.addLine(to: CGPoint(x: radius, y: 0), transform: turn)
        for (from, reach) in [(0.42, 0.34), (0.7, 0.22)] as [(CGFloat, CGFloat)] {
            arms.move(to: CGPoint(x: radius * (from + reach * 0.62), y: radius * reach * 0.85), transform: turn)
            arms.addLine(to: CGPoint(x: radius * from, y: 0), transform: turn)
            arms.addLine(to: CGPoint(x: radius * (from + reach * 0.62), y: -radius * reach * 0.85), transform: turn)
        }
    }
    ctx.addPath(arms)
    ctx.strokePath()
    ctx.restoreGState()
}

/// A wing raised from the shoulder at the origin: white coverts over a fan of black flight feathers.
func wing(white: CGColor, black: CGColor) {
    let feathers = 8
    for k in 0..<feathers {
        let t = CGFloat(k) / CGFloat(feathers - 1)
        let root = CGPoint(x: 26 - 92 * t, y: 190 - 120 * t)
        let angle = 1.62 + 0.92 * t
        let length = 232 - 96 * t
        ctx.saveGState()
        ctx.translateBy(x: root.x, y: root.y)
        ctx.rotate(by: angle)
        fill(path {
            $0.move(to: CGPoint(x: -30, y: -19))
            $0.addCurve(to: CGPoint(x: length, y: -4), control1: CGPoint(x: length * 0.5, y: -27), control2: CGPoint(x: length * 0.85, y: -22))
            $0.addCurve(to: CGPoint(x: -30, y: 19), control1: CGPoint(x: length * 0.9, y: 14), control2: CGPoint(x: length * 0.5, y: 22))
            $0.closeSubpath()
        }, black)
        ctx.restoreGState()
    }
    fill(path {
        $0.move(to: CGPoint(x: 74, y: -22))
        $0.addCurve(to: CGPoint(x: 44, y: 262), control1: CGPoint(x: 118, y: 74), control2: CGPoint(x: 84, y: 190))
        $0.addCurve(to: CGPoint(x: -128, y: 46), control1: CGPoint(x: -26, y: 232), control2: CGPoint(x: -104, y: 150))
        $0.addCurve(to: CGPoint(x: 74, y: -22), control1: CGPoint(x: -110, y: -24), control2: CGPoint(x: 0, y: -50))
        $0.closeSubpath()
    }, white)
}

let outline = path { squircle in
    let n: CGFloat = 5
    for step in 0...720 {
        let t = CGFloat(step) / 360 * .pi
        let x = tile.midX + tile.width / 2 * (cos(t) < 0 ? -1 : 1) * pow(abs(cos(t)), 2 / n)
        let y = tile.midY + tile.height / 2 * (sin(t) < 0 ? -1 : 1) * pow(abs(sin(t)), 2 / n)
        if step == 0 { squircle.move(to: CGPoint(x: x, y: y)) } else { squircle.addLine(to: CGPoint(x: x, y: y)) }
    }
}

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: color(0x000000, 0.35))
fill(outline, color(0x1f5fa8))
ctx.restoreGState()
ctx.addPath(outline)
ctx.clip()
ctx.drawLinearGradient(gradient([color(0x123a7c), color(0x2f7fc4), color(0x8fd0e6)], [0, 0.58, 1]),
                       start: CGPoint(x: 0, y: tile.maxY), end: CGPoint(x: 0, y: tile.minY), options: [])

for (x, y, radius, turn, alpha) in [
    (246, 762, 72, 0.2, 0.95), (784, 792, 54, 0.45, 0.8), (812, 372, 66, 0.1, 0.9), (236, 296, 46, 0.5, 0.75), (516, 212, 60, 0.3, 0.9),
] as [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] {
    flake(at: CGPoint(x: x, y: y), radius: radius, turn: turn, alpha: alpha)
}

let red = color(0xe8452c)
let white = color(0xffffff)
ctx.saveGState()
ctx.translateBy(x: 500, y: 462)
ctx.rotate(by: 0.16)
ctx.scaleBy(x: 0.88, y: 0.88)
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 30, color: color(0x0b2a5c, 0.4))
ctx.beginTransparencyLayer(auxiliaryInfo: nil)

// The far wing, behind the body and a little ahead of the near one.
ctx.saveGState()
ctx.translateBy(x: 92, y: 14)
ctx.rotate(by: -0.42)
ctx.scaleBy(x: 0.86, y: 0.92)
wing(white: color(0xcfe0ee), black: color(0x2b3a52))
ctx.restoreGState()

ctx.setStrokeColor(red)
ctx.setLineCap(.round)
ctx.setLineWidth(13)
for drop in [0, -20] as [CGFloat] {
    ctx.move(to: CGPoint(x: -130, y: -14 + drop / 2))
    ctx.addLine(to: CGPoint(x: -330, y: -34 + drop))
    ctx.strokePath()
}
fill(path {
    $0.move(to: CGPoint(x: 292, y: 84))
    $0.addLine(to: CGPoint(x: 420, y: 58))
    $0.addLine(to: CGPoint(x: 286, y: 50))
    $0.closeSubpath()
}, red)
fill(path {
    $0.move(to: CGPoint(x: -206, y: 2))
    $0.addCurve(to: CGPoint(x: 120, y: 38), control1: CGPoint(x: -90, y: 62), control2: CGPoint(x: 30, y: 72))
    $0.addCurve(to: CGPoint(x: 262, y: 92), control1: CGPoint(x: 176, y: 16), control2: CGPoint(x: 210, y: 78))
    $0.addCurve(to: CGPoint(x: 306, y: 66), control1: CGPoint(x: 288, y: 100), control2: CGPoint(x: 308, y: 88))
    $0.addCurve(to: CGPoint(x: 262, y: 40), control1: CGPoint(x: 304, y: 46), control2: CGPoint(x: 284, y: 42))
    $0.addCurve(to: CGPoint(x: 108, y: -44), control1: CGPoint(x: 214, y: 34), control2: CGPoint(x: 182, y: -28))
    $0.addCurve(to: CGPoint(x: -206, y: 2), control1: CGPoint(x: 10, y: -68), control2: CGPoint(x: -120, y: -48))
    $0.closeSubpath()
}, white)
fill(CGPath(ellipseIn: CGRect(x: 270, y: 68, width: 12, height: 12), transform: nil), color(0x1b2436))

ctx.saveGState()
ctx.translateBy(x: 10, y: 10)
ctx.rotate(by: 0.12)
// Lifts it off the body, white on white.
ctx.setShadow(offset: CGSize(width: 3, height: -5), blur: 16, color: color(0x0b2a5c, 0.35))
ctx.beginTransparencyLayer(auxiliaryInfo: nil)
wing(white: white, black: color(0x1b2436))
ctx.endTransparencyLayer()
ctx.restoreGState()
ctx.endTransparencyLayer()
ctx.restoreGState()

let image = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: output))
