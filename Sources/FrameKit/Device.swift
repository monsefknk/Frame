import CoreGraphics
import Foundation

/// The colour of the device's metal band, or a custom hex colour.
public enum FrameColor: Sendable, Equatable {
    case black, silver, custom(RGB)

    public init?(parsing s: String) {
        switch s.lowercased() {
        case "black": self = .black
        case "silver", "white": self = .silver
        default:
            guard let rgb = RGB(hex: s) else { return nil }
            self = .custom(rgb)
        }
    }

    var band: RGB {
        switch self {
        case .black: RGB(0.20, 0.20, 0.22)
        case .silver: RGB(0.84, 0.85, 0.86)
        case .custom(let c): c
        }
    }

    /// The glass around the screen on phones and iPads with a home button: white on silver models.
    var face: RGB { self == .silver ? RGB(0.95, 0.95, 0.96) : RGB(0.04, 0.04, 0.05) }
}

/// The device shapes Frame draws. Everything is drawn in code: no Apple artwork is bundled.
public enum DeviceStyle: String, CaseIterable, Sendable {
    case island, notch, home, ipad, ipadHome = "ipad-home", plain, none

    /// Proportions as fractions of the screen's short side.
    struct Metrics {
        var side: CGFloat, ends: CGFloat, screenRadius: CGFloat, bodyRadius: CGFloat, band: CGFloat
    }

    var metrics: Metrics {
        switch self {
        case .island: Metrics(side: 0.040, ends: 0.040, screenRadius: 0.125, bodyRadius: 0.165, band: 0.014)
        case .notch: Metrics(side: 0.042, ends: 0.042, screenRadius: 0.11, bodyRadius: 0.152, band: 0.014)
        case .home: Metrics(side: 0.075, ends: 0.29, screenRadius: 0, bodyRadius: 0.17, band: 0.012)
        case .ipad: Metrics(side: 0.045, ends: 0.045, screenRadius: 0.022, bodyRadius: 0.067, band: 0.008)
        case .ipadHome: Metrics(side: 0.073, ends: 0.145, screenRadius: 0, bodyRadius: 0.095, band: 0.006)
        case .plain: Metrics(side: 0.035, ends: 0.035, screenRadius: 0.06, bodyRadius: 0.095, band: 0.010)
        case .none: Metrics(side: 0, ends: 0, screenRadius: 0.05, bodyRadius: 0.05, band: 0)
        }
    }

    /// The shape that matches a screenshot: from App Store Connect's table, or from its proportions.
    public static func detect(_ size: PixelSize) -> DeviceStyle {
        if let match = AppStore.classify(size) { return match.slot.style }
        let ratio = Double(max(size.width, size.height)) / Double(min(size.width, size.height))
        switch ratio {
        case 1.95...: return .island
        case 1.7..<1.95: return .home
        case 1.25..<1.6: return .ipad
        default: return .plain
        }
    }

    /// The device's outline for a screen of this size (portrait or landscape), screen centred inside.
    public func bodySize(forScreen s: CGSize) -> CGSize {
        let short = min(s.width, s.height), m = metrics
        let acrossShort = 2 * m.side * short, acrossLong = 2 * m.ends * short
        return s.width <= s.height
            ? CGSize(width: s.width + acrossShort, height: s.height + acrossLong)
            : CGSize(width: s.width + acrossLong, height: s.height + acrossShort)
    }

    public func screenRadius(forScreen s: CGSize) -> CGFloat { metrics.screenRadius * min(s.width, s.height) }

    /// Side buttons as (fraction of body height from the top, fraction long), per edge.
    private var buttons: (left: [(CGFloat, CGFloat)], right: [(CGFloat, CGFloat)], top: [(CGFloat, CGFloat)]) {
        switch self {
        case .island, .notch: ([(0.185, 0.035), (0.25, 0.07), (0.335, 0.07)], [(0.27, 0.11)], [])
        case .home: ([(0.15, 0.03), (0.215, 0.055), (0.285, 0.055)], [(0.215, 0.065)], [])
        case .ipad, .ipadHome: ([], [(0.06, 0.05), (0.125, 0.05)], [(0.08, 0.09)])
        case .plain, .none: ([], [], [])
        }
    }

    /// Draws the device around `screen` (bottom-left canvas coordinates) with the screenshot inside it.
    public func draw(in ctx: CGContext, screen: CGRect, image: CGImage, color: FrameColor) {
        let m = metrics
        let landscape = screen.width > screen.height
        let sw = min(screen.width, screen.height), sh = max(screen.width, screen.height)
        let bw = sw + 2 * m.side * sw, bh = sh + 2 * m.ends * sw
        let body = CGRect(x: -bw / 2, y: -bh / 2, width: bw, height: bh)
        let radius = m.bodyRadius * sw, band = m.band * sw
        let black = CGColor(srgbRed: 0.02, green: 0.02, blue: 0.025, alpha: 1)

        // Work in portrait coordinates centred on the device; landscape devices are turned a quarter left.
        func local(_ draw: (CGContext) -> Void) {
            ctx.saveGState()
            ctx.translateBy(x: screen.midX, y: screen.midY)
            if landscape { ctx.rotate(by: .pi / 2) }
            draw(ctx)
            ctx.restoreGState()
        }
        func roundedRect(_ r: CGRect, _ radius: CGFloat) -> CGPath {
            let rr = min(radius, r.width / 2, r.height / 2)
            return CGPath(roundedRect: r, cornerWidth: rr, cornerHeight: rr, transform: nil)
        }
        func fill(_ c: CGContext, _ path: CGPath, _ color: CGColor) {
            c.addPath(path)
            c.setFillColor(color)
            c.fillPath()
        }

        local { c in
            // Shadow first, cast by the body alone. (Shadow offsets ignore the rotation, so it always falls down.)
            c.setShadow(offset: CGSize(width: 0, height: -0.012 * max(bh, bw)), blur: 0.05 * min(bw, bh),
                        color: CGColor(gray: 0, alpha: self == .none ? 0.30 : 0.38))
            fill(c, roundedRect(self == .none ? CGRect(x: -sw / 2, y: -sh / 2, width: sw, height: sh) : body, radius), black)
            c.setShadow(offset: .zero, blur: 0, color: nil)
            guard self != .none else { return }

            let t = max(2, (self == .ipad || self == .ipadHome ? 0.006 : 0.012) * sw)
            let button = color.band.mixed(with: RGB(0, 0, 0), 0.18).cgColor
            for (top, length) in buttons.left {
                fill(c, roundedRect(CGRect(x: -bw / 2 - t * 0.8, y: bh / 2 - (top + length) * bh, width: t * 2, height: length * bh), t * 0.6), button)
            }
            for (top, length) in buttons.right {
                fill(c, roundedRect(CGRect(x: bw / 2 - t * 1.2, y: bh / 2 - (top + length) * bh, width: t * 2, height: length * bh), t * 0.6), button)
            }
            for (fromRight, length) in buttons.top {
                fill(c, roundedRect(CGRect(x: bw / 2 - (fromRight + length) * bw, y: bh / 2 - t * 1.2, width: length * bw, height: t * 2), t * 0.6), button)
            }
            fill(c, roundedRect(body, radius), color.band.cgColor)
            let face = (self == .home || self == .ipadHome) ? color.face.cgColor : black
            fill(c, roundedRect(body.insetBy(dx: band, dy: band), radius - band), face)
        }

        ctx.saveGState()
        ctx.addPath(roundedRect(screen, screenRadius(forScreen: screen.size)))
        ctx.clip()
        ctx.interpolationQuality = .high
        ctx.draw(image, in: screen)
        ctx.restoreGState()

        local { c in
            let detail = color == .silver ? CGColor(gray: 0.78, alpha: 1) : CGColor(gray: 0.17, alpha: 1)
            let topBezel = sh / 2 + m.ends * sw / 2, bottomBezel = -(sh / 2 + m.ends * sw / 2)
            switch self {
            case .island:
                let w = 0.32 * sw, h = 0.094 * sw
                fill(c, roundedRect(CGRect(x: -w / 2, y: sh / 2 - 0.028 * sw - h, width: w, height: h), h / 2), black)
            case .notch:
                let w = 0.46 * sw, h = 0.082 * sw, r = 0.05 * sw
                fill(c, roundedRect(CGRect(x: -w / 2, y: sh / 2 - h, width: w, height: h + r), r), black)
            case .home, .ipadHome:
                let phone = self == .home
                if phone {
                    let w = 0.17 * sw, h = 0.022 * sw
                    fill(c, roundedRect(CGRect(x: -w / 2, y: topBezel - h / 2, width: w, height: h), h / 2), detail)
                }
                let cam = (phone ? 0.02 : 0.012) * sw
                let camX = phone ? -0.17 * sw / 2 - 0.07 * sw : 0
                fill(c, CGPath(ellipseIn: CGRect(x: camX - cam, y: topBezel - cam, width: 2 * cam, height: 2 * cam), transform: nil),
                     CGColor(gray: 0.12, alpha: 1))
                let d = (phone ? 0.19 : 0.075) * sw
                let ring = CGRect(x: -d / 2, y: bottomBezel - d / 2, width: d, height: d)
                c.addEllipse(in: ring)
                c.setStrokeColor(detail)
                c.setLineWidth((phone ? 0.012 : 0.005) * sw)
                c.strokePath()
            case .ipad:
                let cam = 0.008 * sw
                fill(c, CGPath(ellipseIn: CGRect(x: -cam, y: topBezel - cam, width: 2 * cam, height: 2 * cam), transform: nil),
                     CGColor(gray: 0.12, alpha: 1))
            case .plain, .none:
                break
            }
        }
    }
}
