import CoreGraphics
import Foundation

public struct RGB: Sendable, Equatable {
    public var r, g, b: Double

    public init(_ r: Double, _ g: Double, _ b: Double) {
        self.r = r
        self.g = g
        self.b = b
    }

    /// "#1E3A8A", "1e3a8a" or "#fff".
    public init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        guard s.count == 6, s.allSatisfy(\.isHexDigit), let v = UInt32(s, radix: 16) else { return nil }
        self.init(Double((v >> 16) & 0xFF) / 255, Double((v >> 8) & 0xFF) / 255, Double(v & 0xFF) / 255)
    }

    public var cgColor: CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: 1) }

    public func mixed(with other: RGB, _ t: Double) -> RGB {
        RGB(r + (other.r - r) * t, g + (other.g - g) * t, b + (other.b - b) * t)
    }

    /// WCAG relative luminance.
    public var luminance: Double {
        func linear(_ c: Double) -> Double { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
    }

    public static func contrast(_ a: RGB, _ b: RGB) -> Double {
        let (x, y) = (a.luminance, b.luminance)
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    public static let white = RGB(1, 1, 1)
    public static let ink = RGB(0.07, 0.07, 0.08)

    /// White or near-black: whichever keeps the better contrast on every colour of the background.
    public static func readable(on background: [RGB]) -> RGB {
        let onWhite = background.map { contrast(.white, $0) }.min() ?? 21
        let onInk = background.map { contrast(.ink, $0) }.min() ?? 21
        return onWhite >= onInk ? .white : .ink
    }
}
