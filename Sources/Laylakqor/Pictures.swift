import AppKit
import simd

/// The drawings the snowman and the snowplow are put together from, each drawn once into a texture.
enum Picture: Int, CaseIterable {
    /// His two lower balls with the atlas scarf and coal buttons.
    case snowmanBody
    /// His head with the carrot and the coal smile, eyes left out.
    case snowmanHead
    /// A piece of coal: his pupils.
    case coal
    /// A twig: his arm, from the shoulder.
    case twig
    /// A black Chust doppi with four white almond motifs.
    case doppi
    /// The snowplow from the side, facing right: an orange municipal truck with its blade.
    case plowBody
    case plowWheel
    /// The amber light on its cab, glowing.
    case beacon
    /// The snow its blade pushes ahead.
    case ridge
    /// The pointer during a game of snowballs: a snowball in a sight.
    case snowballCursor
}

/// One picture placed on the screen: `pivot`, a share of its width and height from its bottom left, lands on `position`,
/// and it turns `angle` radians around it, mirrored if `flip`. `lit` is how far the scene's light falls on it.
struct PictureSprite {
    var picture: Picture
    var position: SIMD2<Float>
    var size: SIMD2<Float>
    var pivot: SIMD2<Float>
    var angle: Float = 0
    var flip = false
    var alpha: Float = 1
    var lit: Float = 1
}

/// What the picture shader is told about one picture.
struct PictureUniforms {
    var position: SIMD2<Float>
    var size: SIMD2<Float>
    var pivot: SIMD2<Float>
    var angle: Float
    var flip: Float
    var alpha: Float
    var lit: Float
}

enum Pictures {
    /// Size in points, the shape of its sprite; drawn larger for the textures, which are mipmapped.
    static func size(of picture: Picture) -> CGSize {
        switch picture {
        case .snowmanBody: CGSize(width: 42, height: 55.8)
        case .snowmanHead: CGSize(width: 27, height: 27.3)
        case .coal: CGSize(width: 5, height: 5)
        case .twig: CGSize(width: 28, height: 3.9)
        case .doppi: CGSize(width: 25, height: 14.6)
        case .plowBody: CGSize(width: 92, height: 37)
        case .plowWheel: CGSize(width: 12.5, height: 12.6)
        case .beacon: CGSize(width: 8, height: 8.7)
        case .ridge: CGSize(width: 34, height: 24)
        case .snowballCursor: CGSize(width: 28, height: 28.5)
        }
    }

    /// The box the picture's own drawing is made in, when there is no sprite: it is stretched to `size(of:)`.
    private static func drawnSize(of picture: Picture) -> CGSize {
        switch picture {
        case .snowmanBody: CGSize(width: 48, height: 70)
        case .snowmanHead: CGSize(width: 30, height: 34)
        case .twig: CGSize(width: 30, height: 10)
        case .doppi: CGSize(width: 26, height: 12)
        case .plowBody: CGSize(width: 92, height: 40)
        case .plowWheel, .beacon: CGSize(width: 14, height: 14)
        case .snowballCursor: CGSize(width: 28, height: 28)
        case .coal, .ridge: size(of: picture)
        }
    }

    /// Where finished sprites lie: a PNG named after a picture, as `snowmanBody.png`, is drawn in place of the picture's
    /// own drawing. In the app, its Sprites folder.
    static var spriteFolder = Bundle.main.resourceURL?.appendingPathComponent("Sprites", isDirectory: true)

    /// `picture` drawn `scale` pixels per point into premultiplied BGRA, its y running up: from its sprite in `sprites`
    /// if there is one, else from its drawing.
    static func draw(_ picture: Picture, scale: CGFloat, sprites: URL? = spriteFolder) -> CGContext? {
        let size = size(of: picture)
        let width = Int(size.width * scale), height = Int(size.height * scale)
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return nil }
        context.scaleBy(x: scale, y: scale)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        defer { NSGraphicsContext.restoreGraphicsState() }
        if let file = sprites?.appendingPathComponent("\(picture).png"), let sprite = NSImage(contentsOf: file) {
            sprite.draw(in: NSRect(origin: .zero, size: size))
            return context
        }
        let drawn = drawnSize(of: picture)
        context.scaleBy(x: size.width / drawn.width, y: size.height / drawn.height)
        switch picture {
        case .snowmanBody: SnowmanArt.drawBody()
        case .snowmanHead: SnowmanArt.drawHead()
        case .coal: SnowmanArt.drawCoal(in: NSRect(origin: .zero, size: size))
        case .twig: SnowmanArt.drawTwig()
        case .doppi: SnowmanArt.drawDoppi()
        case .plowBody: PlowArt.drawBody()
        case .plowWheel: PlowArt.drawWheel()
        case .beacon: PlowArt.drawBeacon()
        case .ridge: PlowArt.drawRidge()
        case .snowballCursor: SnowmanArt.drawSnowballCursor()
        }
        return context
    }
}
