import XCTest
@testable import Laylakqor

final class PicturesTests: XCTestCase {
    private func alpha(_ context: CGContext, x: Int, y: Int) -> UInt8 {
        // Premultiplied BGRA, rows from the top: alpha is each pixel's fourth byte.
        let bytes = context.data!.assumingMemoryBound(to: UInt8.self)
        return bytes[y * context.bytesPerRow + x * 4 + 3]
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
}
