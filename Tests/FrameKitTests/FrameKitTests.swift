import CoreGraphics
import ImageIO
import XCTest
@testable import FrameKit

final class ColorAndSizeTests: XCTestCase {
    func testParsesHexColours() {
        XCTAssertEqual(RGB(hex: "#1E3A8A"), RGB(30 / 255, 58 / 255, 138 / 255))
        XCTAssertEqual(RGB(hex: "fff"), RGB(1, 1, 1))
        XCTAssertNil(RGB(hex: "nope"))
        XCTAssertNil(RGB(hex: "#12345"))
        XCTAssertNil(RGB(hex: "+12345"))
    }

    func testPicksReadableTextColour() {
        XCTAssertEqual(RGB.readable(on: [RGB(hex: "1E1B4B")!]), .white)
        XCTAssertEqual(RGB.readable(on: [RGB(hex: "F5F5F4")!, RGB(hex: "D6D3D1")!]), .ink)
        XCTAssertEqual(RGB.contrast(.white, RGB(0, 0, 0)), 21, accuracy: 0.01)
    }

    func testParsesSizes() {
        XCTAssertEqual(PixelSize(parsing: "1320x2868"), PixelSize(1320, 2868))
        XCTAssertEqual(PixelSize(parsing: "1320×2868"), PixelSize(1320, 2868))
        XCTAssertNil(PixelSize(parsing: "1320"))
        XCTAssertNil(PixelSize(parsing: "0x5"))
    }

    func testClassifiesAppStoreSizes() {
        XCTAssertEqual(AppStore.classify(PixelSize(1320, 2868))?.slot.name, "Dynamic Island (large)")
        XCTAssertEqual(AppStore.classify(PixelSize(2868, 1320))?.landscape, true)
        XCTAssertEqual(AppStore.classify(PixelSize(1136, 600))?.slot.name, "Home Button (4-inch)",
                       "landscape without the status bar isn't the portrait size swapped")
        XCTAssertNil(AppStore.classify(PixelSize(600, 1136)))
        XCTAssertEqual(AppStore.classify(PixelSize(2064, 2752))?.slot.family, .iPad)
        XCTAssertNil(AppStore.classify(PixelSize(1000, 1000)))
    }

    func testDetectsTheDeviceShape() {
        XCTAssertEqual(DeviceStyle.detect(PixelSize(1179, 2556)), .island)
        XCTAssertEqual(DeviceStyle.detect(PixelSize(1170, 2532)), .notch)
        XCTAssertEqual(DeviceStyle.detect(PixelSize(750, 1334)), .home)
        XCTAssertEqual(DeviceStyle.detect(PixelSize(1640, 2360)), .ipad)
        XCTAssertEqual(DeviceStyle.detect(PixelSize(1668, 2224)), .ipadHome)
        XCTAssertEqual(DeviceStyle.detect(PixelSize(1200, 2600)), .island, "unknown sizes go by their proportions")
    }
}

final class CaptionTests: XCTestCase {
    func testParsesACaptionsFile() {
        let list = Caption.parseFile("""
        # App Store captions
        Track every habit | Streaks keep you going

        -
        Line one\\nline two
        """)
        XCTAssertEqual(list, [Caption(title: "Track every habit", subtitle: "Streaks keep you going"), nil, Caption(title: "Line one\\nline two")])
    }

    func testLongTitlesShrinkAndWordsNeverSplit() throws {
        let short = try FittedCaption.fit(Caption(title: "Hi"), width: 1000, maxHeight: 300, startSize: 100, fontName: nil, color: .white)
        XCTAssertEqual(short.titleSize, 100)
        let long = try FittedCaption.fit(Caption(title: "A considerably longer caption that needs several lines to fit"),
                                         width: 1000, maxHeight: 300, startSize: 100, fontName: nil, color: .white)
        XCTAssertLessThan(long.titleSize, 100)
        XCTAssertLessThanOrEqual(long.height, 302)
        let word = try FittedCaption.fit(Caption(title: "Supercalifragilisticexpialidocious"), width: 600, maxHeight: 1000,
                                         startSize: 100, fontName: nil, color: .white)
        XCTAssertLessThan(word.titleSize, 100, "a word wider than the line shrinks instead of breaking")
    }

    func testBalancesLines() throws {
        let fitted = try FittedCaption.fit(Caption(title: "Never forget to water again"), width: 1150, maxHeight: 600,
                                           startSize: 103, fontName: nil, color: .white)
        XCTAssertLessThan(fitted.width, 1150, "two even lines rather than one long line and a lone word")
        XCTAssertEqual(FittedCaption.measure(fitted.text, width: fitted.width).lines, FittedCaption.measure(fitted.text, width: 1150).lines)
    }

    func testUnknownFontIsAnError() {
        XCTAssertThrowsError(try FittedCaption.fit(Caption(title: "x"), width: 100, maxHeight: 100, startSize: 20,
                                                   fontName: "No Such Font 123", color: .white))
        XCTAssertNoThrow(try FittedCaption.fit(Caption(title: "x"), width: 100, maxHeight: 100, startSize: 20,
                                               fontName: "Helvetica", color: .white))
    }
}

final class LayoutTests: XCTestCase {
    func testDeviceFitsAndKeepsTheScreenshotShape() {
        let cases = [(CGSize(width: 1320, height: 2868), CGSize(width: 1320, height: 2868)),
                     (CGSize(width: 2752, height: 2064), CGSize(width: 2752, height: 2064)),
                     (CGSize(width: 1290, height: 2796), CGSize(width: 750, height: 1334))]
        for style in DeviceStyle.allCases {
            for (canvas, shot) in cases {
                let layout = Layout.compute(canvas: canvas, screenshot: shot, style: style, captionHeight: 300, bleed: false)
                XCTAssertTrue(CGRect(origin: .zero, size: canvas).contains(layout.body), "\(style) on \(canvas)")
                XCTAssertTrue(layout.body.insetBy(dx: -0.5, dy: -0.5).contains(layout.screen), "\(style) on \(canvas)")
                XCTAssertEqual(layout.screen.width / layout.screen.height, shot.width / shot.height, accuracy: 0.001)
                XCTAssertLessThanOrEqual(layout.caption.maxY, layout.body.minY)
            }
        }
    }

    func testBleedRunsOffTheBottom() {
        let canvas = CGSize(width: 1320, height: 2868)
        let layout = Layout.compute(canvas: canvas, screenshot: canvas, style: .island, captionHeight: 400, bleed: true)
        XCTAssertGreaterThan(layout.body.maxY, canvas.height)
    }
}

final class RenderTests: XCTestCase {
    func solid(_ w: Int, _ h: Int, _ c: RGB, alpha: Bool = false) -> CGImage {
        let info = alpha ? CGImageAlphaInfo.premultipliedLast : .noneSkipLast
        let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info.rawValue)!
        ctx.setFillColor(c.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        return ctx.makeImage()!
    }

    /// The colour at (x, y), top-left origin.
    func pixel(_ image: CGImage, _ x: Int, _ y: Int) -> RGB {
        let ctx = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let p = ctx.data!.assumingMemoryBound(to: UInt8.self) + y * ctx.bytesPerRow + x * 4
        return RGB(Double(p[0]) / 255, Double(p[1]) / 255, Double(p[2]) / 255)
    }

    func testKeepsTheScreenshotSizeWithNoAlpha() throws {
        var options = Options()
        options.background = [RGB(hex: "123456")!]
        let out = try Composer.render(solid(1179, 2556, RGB(1, 0, 0)), caption: Caption(title: "Hello"), options: options)
        XCTAssertEqual(PixelSize(out.width, out.height), PixelSize(1179, 2556))
        let png = try XCTUnwrap(Composer.encode(out, jpeg: false))
        let decoded = try XCTUnwrap(CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithData(png as CFData, nil)!, 0, nil))
        XCTAssertFalse(Composer.hasAlpha(decoded), "App Store Connect rejects screenshots with an alpha channel")
        XCTAssertEqual(pixel(out, 3, 3).b, 0x56 / 255, accuracy: 0.02, "background in the corner")
        let inside = pixel(out, 1179 / 2, 2556 * 2 / 3)
        XCTAssertEqual(inside.r, 1, accuracy: 0.02, "the screenshot inside the device")
        XCTAssertEqual(inside.g, 0, accuracy: 0.02)
    }

    func testCustomSizeWithoutAFrame() throws {
        var options = Options()
        options.frame = nil
        options.size = PixelSize(1290, 2796)
        let out = try Composer.render(solid(750, 1334, RGB(0, 1, 0)), caption: nil, options: options)
        XCTAssertEqual(PixelSize(out.width, out.height), PixelSize(1290, 2796))
        XCTAssertEqual(pixel(out, 645, 1398).g, 1, accuracy: 0.02)
    }

    func testFlagsTransparency() {
        XCTAssertTrue(Composer.hasAlpha(solid(10, 10, .white, alpha: true)))
        XCTAssertFalse(Composer.hasAlpha(solid(10, 10, .white)))
    }
}
