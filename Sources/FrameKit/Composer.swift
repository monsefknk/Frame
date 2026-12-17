import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

public struct Options: Sendable {
    public var background: [RGB] = [RGB(0.31, 0.27, 0.90), RGB(0.12, 0.11, 0.29)]
    public var textColor: RGB?
    /// nil draws the screenshot with rounded corners and a shadow, but no device.
    public var frame: FrameColor? = .black
    /// nil picks the shape from the screenshot's size.
    public var style: DeviceStyle?
    public var fontName: String?
    /// nil keeps the screenshot's own size, which App Store Connect already accepts.
    public var size: PixelSize?
    public var bleed = false

    public init() {}
}

/// Where everything goes on the canvas, in top-left coordinates.
public struct Layout: Equatable {
    public var caption: CGRect
    public var body: CGRect
    public var screen: CGRect

    public static func compute(canvas: CGSize, screenshot: CGSize, style: DeviceStyle, captionHeight: CGFloat, bleed: Bool) -> Layout {
        let pad = 0.06 * min(canvas.width, canvas.height)
        let caption = captionHeight > 0 ? CGRect(x: pad, y: pad * 1.1, width: canvas.width - 2 * pad, height: captionHeight) : .zero
        let top = captionHeight > 0 ? caption.maxY + pad * 0.8 : pad
        let area = CGRect(x: pad, y: top, width: canvas.width - 2 * pad, height: canvas.height - pad - top)
        let natural = style.bodySize(forScreen: screenshot)
        var scale = min(area.width / natural.width, area.height / natural.height)
        let bleeding = bleed && canvas.height > canvas.width
        if bleeding { scale = max(scale, canvas.width * 0.88 / natural.width) }
        let size = CGSize(width: natural.width * scale, height: natural.height * scale)
        let body = CGRect(x: (canvas.width - size.width) / 2,
                          y: bleeding ? top : top + max(0, area.height - size.height) / 2,
                          width: size.width, height: size.height)
        let screen = CGSize(width: screenshot.width * scale, height: screenshot.height * scale)
        return Layout(caption: caption, body: body,
                      screen: CGRect(x: body.midX - screen.width / 2, y: body.midY - screen.height / 2, width: screen.width, height: screen.height))
    }
}

public enum Composer {
    public static func render(_ shot: CGImage, caption: Caption?, options: Options) throws -> CGImage {
        let size = options.size ?? PixelSize(shot.width, shot.height)
        let w = CGFloat(size.width), h = CGFloat(size.height)
        // No alpha channel: App Store Connect rejects screenshots with transparency.
        guard let ctx = CGContext(data: nil, width: size.width, height: size.height, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { throw FrameError.renderFailed }

        let colors = options.background.isEmpty ? [RGB.white] : options.background
        if colors.count == 1 {
            ctx.setFillColor(colors[0].cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        } else if let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors.map(\.cgColor) as CFArray, locations: nil) {
            ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: h), end: .zero, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }

        let short = min(w, h)
        var fitted: FittedCaption?
        if let caption, !caption.isEmpty {
            fitted = try FittedCaption.fit(caption, width: w - 2 * 0.06 * short, maxHeight: (h > w ? 0.24 : 0.2) * h,
                                           startSize: 0.078 * short, fontName: options.fontName,
                                           color: options.textColor ?? RGB.readable(on: colors))
        }
        let style: DeviceStyle = options.frame == nil ? .none : (options.style ?? .detect(PixelSize(shot.width, shot.height)))
        let layout = Layout.compute(canvas: CGSize(width: w, height: h), screenshot: CGSize(width: shot.width, height: shot.height),
                                    style: style, captionHeight: fitted?.height ?? 0, bleed: options.bleed)
        let flip = { (r: CGRect) in CGRect(x: r.minX, y: h - r.maxY, width: r.width, height: r.height) }
        fitted?.draw(in: ctx, rect: flip(layout.caption))
        style.draw(in: ctx, screen: flip(layout.screen), image: shot, color: options.frame ?? .black)
        guard let image = ctx.makeImage() else { throw FrameError.renderFailed }
        return image
    }

    public static func load(_ url: URL) throws -> CGImage {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { throw FrameError.unreadable(url.path) }
        return image
    }

    public static func encode(_ image: CGImage, jpeg: Bool) -> Data? {
        let data = NSMutableData()
        let type = (jpeg ? UTType.jpeg : UTType.png).identifier as CFString
        guard let dest = CGImageDestinationCreateWithData(data, type, 1, nil) else { return nil }
        let props: [CFString: Any] = jpeg ? [kCGImageDestinationLossyCompressionQuality: 0.92] : [:]
        CGImageDestinationAddImage(dest, image, props as CFDictionary)
        return CGImageDestinationFinalize(dest) ? data as Data : nil
    }

    public static func hasAlpha(_ image: CGImage) -> Bool {
        switch image.alphaInfo {
        case .none, .noneSkipFirst, .noneSkipLast: false
        default: true
        }
    }
}
