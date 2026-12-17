import Foundation

public struct PixelSize: Hashable, Sendable, CustomStringConvertible {
    public var width: Int
    public var height: Int

    public init(_ width: Int, _ height: Int) {
        self.width = width
        self.height = height
    }

    /// "1320x2868" or "1320×2868".
    public init?(parsing s: String) {
        let parts = s.lowercased().split { $0 == "x" || $0 == "×" }
        guard parts.count == 2, let w = Int(parts[0]), let h = Int(parts[1]), w > 0, h > 0 else { return nil }
        self.init(w, h)
    }

    public var description: String { "\(width)×\(height)" }
    public var swapped: PixelSize { PixelSize(height, width) }
}

public enum Family: String, Sendable { case iPhone, iPad }

/// One of App Store Connect's screenshot slots, with every pixel size it accepts.
public struct DisplayClass: Sendable {
    public let family: Family
    public let name: String
    public let devices: String
    public let portrait: [PixelSize]
    public let landscape: [PixelSize]
    public let style: DeviceStyle

    public var title: String { "\(family.rawValue) · \(name)" }
}

public enum AppStore {
    private static func slot(_ family: Family, _ name: String, _ devices: String, _ style: DeviceStyle,
                             _ portrait: [(Int, Int)], landscape: [(Int, Int)]? = nil) -> DisplayClass {
        let p = portrait.map { PixelSize($0.0, $0.1) }
        return DisplayClass(family: family, name: name, devices: devices, portrait: p,
                            landscape: landscape.map { $0.map { PixelSize($0.0, $0.1) } } ?? p.map(\.swapped), style: style)
    }

    /// From Apple's "Screenshot specifications" page in App Store Connect Help, as of December 2026.
    public static let classes: [DisplayClass] = [
        slot(.iPhone, "iPhone Duo (outer display)", "iPhone Duo", .plain, [(1398, 2034)]),
        slot(.iPhone, "iPhone Duo (inner display)", "iPhone Duo", .plain, [(2007, 2853)]),
        slot(.iPhone, "Dynamic Island (large)", "iPhone Air, 18 Pro Max, 17 Pro Max, 16 Pro Max, 16 Plus, 15 Pro Max, 15 Plus, 14 Pro Max",
             .island, [(1260, 2736), (1290, 2796), (1320, 2868)]),
        slot(.iPhone, "Face ID (large)", "iPhone 14 Plus, 13 Pro Max, 12 Pro Max, 11 Pro Max, 11, XS Max, XR",
             .notch, [(1284, 2778), (1242, 2688)]),
        slot(.iPhone, "Dynamic Island (medium)", "iPhone 18 Pro, 17 Pro, 17, 16 Pro, 16, 15 Pro, 15, 14 Pro",
             .island, [(1179, 2556), (1206, 2622)]),
        slot(.iPhone, "Face ID (medium)", "iPhone 17e, 16e, 14, 13 Pro, 13, 13 mini, 12 Pro, 12, 12 mini, 11 Pro, XS, X",
             .notch, [(1170, 2532), (1125, 2436), (1080, 2340)]),
        slot(.iPhone, "Home Button (large)", "iPhone 8 Plus, 7 Plus, 6S Plus, 6 Plus", .home, [(1242, 2208)]),
        slot(.iPhone, "Home Button (medium)", "iPhone SE (3rd and 2nd gen), 8, 7, 6S, 6", .home, [(750, 1334)]),
        slot(.iPhone, "Home Button (4-inch)", "iPhone SE (1st gen), 5S, 5C, 5", .home,
             [(640, 1096), (640, 1136)], landscape: [(1136, 600), (1136, 640)]),
        slot(.iPhone, "Home Button (3.5-inch)", "iPhone 4S, 4", .home,
             [(640, 920), (640, 960)], landscape: [(960, 600), (960, 640)]),
        slot(.iPad, "13-inch", "iPad Pro (M5, M4), iPad Pro 12.9-inch (6th–3rd, 1st gen), iPad Air 13-inch (M4, M3, M2)",
             .ipad, [(2064, 2752), (2048, 2732)]),
        slot(.iPad, "12.9-inch", "iPad Pro 12.9-inch (2nd gen)", .ipadHome, [(2048, 2732)]),
        slot(.iPad, "11-inch", "iPad Pro 11-inch, iPad Air 11-inch, iPad Air (5th, 4th gen), iPad (A16, 10th gen), iPad mini (A17 Pro, 6th gen)",
             .ipad, [(1488, 2266), (1512, 2316), (1668, 2420), (1668, 2388), (1640, 2360)]),
        slot(.iPad, "10.5-inch", "iPad Pro 10.5-inch, iPad Air (3rd gen), iPad (9th, 8th, 7th gen)", .ipadHome, [(1668, 2224)]),
        slot(.iPad, "9.7-inch", "iPad Pro 9.7-inch, iPad Air 2, iPad Air, iPad (6th–3rd gen), iPad mini 5, 4, 3, 2", .ipadHome,
             [(1536, 2008), (1536, 2048), (768, 1004), (768, 1024)],
             landscape: [(2048, 1496), (2048, 1536), (1024, 748), (1024, 768)]),
    ]

    /// The first slot that accepts this exact size, and whether it's the landscape size.
    public static func classify(_ size: PixelSize) -> (slot: DisplayClass, landscape: Bool)? {
        for c in classes {
            if c.portrait.contains(size) { return (c, false) }
            if c.landscape.contains(size) { return (c, true) }
        }
        return nil
    }
}
