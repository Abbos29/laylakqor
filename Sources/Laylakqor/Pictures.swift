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
    /// Size in points; drawn larger for the textures, which are mipmapped.
    static func size(of picture: Picture) -> CGSize {
        switch picture {
        case .snowmanBody: CGSize(width: 48, height: 70)
        case .snowmanHead: CGSize(width: 30, height: 34)
        case .coal: CGSize(width: 5, height: 5)
        case .twig: CGSize(width: 30, height: 10)
        case .doppi: CGSize(width: 26, height: 12)
        }
    }

    /// `picture` drawn `scale` pixels per point into premultiplied BGRA, its y running up.
    static func draw(_ picture: Picture, scale: CGFloat) -> CGContext? {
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
        switch picture {
        case .snowmanBody: SnowmanArt.drawBody()
        case .snowmanHead: SnowmanArt.drawHead()
        case .coal: SnowmanArt.drawCoal(in: NSRect(origin: .zero, size: size))
        case .twig: SnowmanArt.drawTwig()
        case .doppi: SnowmanArt.drawDoppi()
        }
        return context
    }
}
