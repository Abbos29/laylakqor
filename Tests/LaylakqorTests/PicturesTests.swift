import XCTest
@testable import Laylakqor

final class PicturesTests: XCTestCase {
    private func alpha(_ context: CGContext, x: Int, y: Int) -> UInt8 {
        // Premultiplied BGRA, rows from the top: alpha is each pixel's fourth byte.
        let bytes = context.data!.assumingMemoryBound(to: UInt8.self)
        return bytes[y * context.bytesPerRow + x * 4 + 3]
    }

    private func pixel(_ context: CGContext, x: Int, y: Int) -> (blue: UInt8, green: UInt8, red: UInt8) {
        let bytes = context.data!.assumingMemoryBound(to: UInt8.self)
        let i = y * context.bytesPerRow + x * 4
        return (bytes[i], bytes[i + 1], bytes[i + 2])
    }

    /// A folder holding one sprite: a picture in solid red, named after `picture`.
    private func spriteFolder(with picture: Laylakqor.Picture) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let image = NSImage(size: NSSize(width: 8, height: 8), flipped: false) { rect in
            NSColor(srgbRed: 1, green: 0, blue: 0, alpha: 1).setFill()
            rect.fill()
            return true
        }
        let data = try XCTUnwrap(NSBitmapImageRep(data: try XCTUnwrap(image.tiffRepresentation))?.representation(using: .png, properties: [:]))
        try data.write(to: folder.appendingPathComponent("\(picture).png"))
        return folder
    }

    func testASpriteFileTakesThePlaceOfTheDrawing() throws {
        let folder = try spriteFolder(with: .snowmanBody)
        defer { try? FileManager.default.removeItem(at: folder) }
        let context = try XCTUnwrap(Pictures.draw(.snowmanBody, scale: 2, sprites: folder))
        let center = pixel(context, x: context.width / 2, y: context.height / 2)
        XCTAssertGreaterThan(center.red, 200)
        XCTAssertLessThan(center.blue, 40)
    }

    func testWithoutASpriteFileThePictureIsDrawn() throws {
        let folder = try spriteFolder(with: .snowmanBody)
        defer { try? FileManager.default.removeItem(at: folder) }
        // The head has no file there: it is drawn, white snow, as before.
        let context = try XCTUnwrap(Pictures.draw(.snowmanHead, scale: 2, sprites: folder))
        let snow = pixel(context, x: context.width / 2, y: Int(Double(context.height) * 0.6))
        XCTAssertGreaterThan(snow.blue, 200)
    }

    func testEveryPictureIsDrawn() throws {
        for picture in Picture.allCases {
            let size = Pictures.size(of: picture)
            let context = try XCTUnwrap(Pictures.draw(picture, scale: 2), "\(picture)")
            XCTAssertEqual(context.width, Int(size.width * 2), "\(picture)")
            XCTAssertEqual(context.height, Int(size.height * 2), "\(picture)")
            XCTAssertGreaterThan(alpha(context, x: context.width / 2, y: context.height / 2), 128, "\(picture)")
            XCTAssertEqual(alpha(context, x: 0, y: context.height - 1), 0, "\(picture)")
        }
    }

    /// The app's own sprites, as they lie in the repository.
    private var appSprites: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/Sprites")
    }

    func testEverySpriteHasItsPicturesShape() throws {
        let files = try FileManager.default.contentsOfDirectory(at: appSprites, includingPropertiesForKeys: nil).filter { $0.pathExtension == "png" }
        XCTAssertFalse(files.isEmpty)
        for file in files {
            let name = file.deletingPathExtension().lastPathComponent
            let picture = try XCTUnwrap(Laylakqor.Picture.allCases.first { "\($0)" == name }, "\(name) names no picture")
            let image = try XCTUnwrap(NSImage(contentsOf: file)?.cgImage(forProposedRect: nil, context: nil, hints: nil))
            let size = Pictures.size(of: picture)
            XCTAssertEqual(Double(image.width) / Double(image.height), Double(size.width / size.height), accuracy: 0.05 * Double(size.width / size.height), name)
            // Drawn into the texture at three pixels a point, it isn't blown up from something smaller.
            XCTAssertGreaterThanOrEqual(Double(image.height), Double(size.height) * 3, name)
        }
    }

    func testNoSpriteKeepsItsMagentaBackground() throws {
        for picture in Laylakqor.Picture.allCases where FileManager.default.fileExists(atPath: appSprites.appendingPathComponent("\(picture).png").path) {
            let context = try XCTUnwrap(Pictures.draw(picture, scale: 3, sprites: appSprites), "\(picture)")
            var magenta = 0
            for y in 0..<context.height {
                for x in 0..<context.width {
                    let p = pixel(context, x: x, y: y)
                    if p.red > 150, p.blue > 150, p.green < 60 { magenta += 1 }
                }
            }
            XCTAssertEqual(magenta, 0, "\(picture)")
        }
    }
}
