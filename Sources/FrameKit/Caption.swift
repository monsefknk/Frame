import CoreGraphics
import CoreText
import Foundation

public struct Caption: Sendable, Equatable {
    public var title: String
    public var subtitle: String?

    public init(title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    public var isEmpty: Bool { title.isEmpty && (subtitle ?? "").isEmpty }

    /// One line per screenshot, in order: `Title | Subtitle`. A literal `\n` breaks a line, `-` leaves that
    /// screenshot without a caption, and blank lines and `#` comments are skipped.
    public static func parseFile(_ text: String) -> [Caption?] {
        var out: [Caption?] = []
        for raw in text.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            if line == "-" { out.append(nil); continue }
            let parts = line.split(separator: "|", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            let subtitle = parts.count > 1 && !parts[1].isEmpty ? parts[1] : nil
            out.append(Caption(title: parts[0], subtitle: subtitle))
        }
        return out
    }
}

public enum FrameError: Error, CustomStringConvertible {
    case fontNotFound(String), unreadable(String), renderFailed

    public var description: String {
        switch self {
        case .fontNotFound(let name): "No font called “\(name)” is installed."
        case .unreadable(let path): "Can't read \(path) as an image."
        case .renderFailed: "Couldn't render the image."
        }
    }
}

/// A caption laid out at the largest size that fits.
public struct FittedCaption {
    let text: NSAttributedString
    public let height: CGFloat
    public let titleSize: CGFloat
    /// The line width actually used: narrower than the space allowed when that balances the lines.
    public let width: CGFloat

    /// `rect` is in bottom-left canvas coordinates; the text is centred in it.
    func draw(in ctx: CGContext, rect: CGRect) {
        let setter = CTFramesetterCreateWithAttributedString(text)
        let box = CGRect(x: rect.midX - width / 2, y: rect.minY, width: width, height: rect.height)
        let frame = CTFramesetterCreateFrame(setter, CFRange(location: 0, length: 0), CGPath(rect: box, transform: nil), nil)
        CTFrameDraw(frame, ctx)
    }

    static func measure(_ text: NSAttributedString, width: CGFloat) -> (height: CGFloat, lines: Int) {
        let setter = CTFramesetterCreateWithAttributedString(text)
        let height = CTFramesetterSuggestFrameSizeWithConstraints(setter, CFRange(location: 0, length: 0), nil,
                                                                  CGSize(width: width, height: .greatestFiniteMagnitude), nil).height
        let frame = CTFramesetterCreateFrame(setter, CFRange(location: 0, length: 0),
                                             CGPath(rect: CGRect(x: 0, y: 0, width: width, height: 100_000), transform: nil), nil)
        return (height, CFArrayGetCount(CTFrameGetLines(frame)))
    }

    public static func fit(_ caption: Caption, width: CGFloat, maxHeight: CGFloat, startSize: CGFloat,
                           fontName: String?, color: RGB) throws -> FittedCaption {
        var size = startSize
        while true {
            let (text, titleFont) = try build(caption, size: size, fontName: fontName, color: color)
            let (height, lines) = measure(text, width: width)
            // A word wider than the line would be split mid-word, so it must fit on its own too.
            let widest = caption.title.split(whereSeparator: \.isWhitespace).map { word in
                CTLineGetTypographicBounds(CTLineCreateWithAttributedString(
                    NSAttributedString(string: String(word), attributes: [.init(kCTFontAttributeName as String): titleFont])), nil, nil, nil)
            }.max() ?? 0
            if (height <= maxHeight && CGFloat(widest) <= width) || size < startSize * 0.35 {
                // Balance the lines: the narrowest width that still needs no extra line, so no word sits alone.
                var best = width
                if lines > 1 {
                    var w = width
                    while w > width * 0.5 {
                        w -= width * 0.02
                        if CGFloat(widest) > w || measure(text, width: w).lines != lines { break }
                        best = w
                    }
                }
                return FittedCaption(text: text, height: ceil(measure(text, width: best).height) + 2, titleSize: size, width: best)
            }
            size *= 0.94
        }
    }

    static func font(_ name: String?, size: CGFloat, bold: Bool) throws -> CTFont {
        guard let name else {
            return CTFontCreateUIFontForLanguage(bold ? .emphasizedSystem : .system, size, nil)
                ?? CTFontCreateWithName("Helvetica" as CFString, size, nil)
        }
        let font = CTFontCreateWithName(name as CFString, size, nil)
        let names = [CTFontCopyPostScriptName(font), CTFontCopyFamilyName(font), CTFontCopyFullName(font)].map { ($0 as String).lowercased() }
        guard names.contains(name.lowercased()) else { throw FrameError.fontNotFound(name) }
        return bold ? (CTFontCreateCopyWithSymbolicTraits(font, size, nil, .traitBold, .traitBold) ?? font) : font
    }

    static func build(_ caption: Caption, size: CGFloat, fontName: String?, color: RGB) throws -> (NSAttributedString, CTFont) {
        let titleFont = try font(fontName, size: size, bold: true)
        let key = { (k: CFString) in NSAttributedString.Key(k as String) }
        func paragraph(after: CGFloat) -> CTParagraphStyle {
            var alignment = CTTextAlignment.center
            var spacing = after
            var lineGap = size * -0.06
            return withUnsafeBytes(of: &alignment) { a in
                withUnsafeBytes(of: &spacing) { s in
                    withUnsafeBytes(of: &lineGap) { g in
                        let settings = [
                            CTParagraphStyleSetting(spec: .alignment, valueSize: a.count, value: a.baseAddress!),
                            CTParagraphStyleSetting(spec: .paragraphSpacing, valueSize: s.count, value: s.baseAddress!),
                            CTParagraphStyleSetting(spec: .lineSpacingAdjustment, valueSize: g.count, value: g.baseAddress!),
                        ]
                        return CTParagraphStyleCreate(settings, settings.count)
                    }
                }
            }
        }
        let lineBreak = { (s: String) in s.replacingOccurrences(of: "\\n", with: "\u{2028}") }
        let text = NSMutableAttributedString()
        if !caption.title.isEmpty {
            text.append(NSAttributedString(string: lineBreak(caption.title), attributes: [
                key(kCTFontAttributeName): titleFont,
                key(kCTForegroundColorAttributeName): color.cgColor,
                key(kCTParagraphStyleAttributeName): paragraph(after: size * 0.32),
            ]))
        }
        if let subtitle = caption.subtitle, !subtitle.isEmpty {
            let small = try font(fontName, size: size * 0.52, bold: false)
            let faded = CGColor(srgbRed: color.r, green: color.g, blue: color.b, alpha: 0.82)
            text.append(NSAttributedString(string: (text.length > 0 ? "\n" : "") + lineBreak(subtitle), attributes: [
                key(kCTFontAttributeName): small,
                key(kCTForegroundColorAttributeName): faded,
                key(kCTParagraphStyleAttributeName): paragraph(after: 0),
            ]))
        }
        return (text, titleFont)
    }
}
