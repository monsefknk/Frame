import Foundation
import FrameKit

let version = "0.1.0"
let usage = """
frame — turn App Store screenshots into framed marketing images

USAGE
  frame [options] <screenshot or folder>...
  frame check <screenshot or folder>...     is each file an App Store size, without transparency?
  frame sizes                               every size App Store Connect accepts

OPTIONS
  -t, --title <text>        caption (\\n for a line break)
  -s, --subtitle <text>     a smaller line under the title
  -c, --captions <file>     one "Title | Subtitle" line per screenshot, in order ("-" for none)
  -b, --background <hex>    a colour, or several for a top-to-bottom gradient: 4F46E5,1E1B4B
      --text-color <hex>    default: white or black, whichever reads better on the background
  -f, --frame <colour>      black (default), silver, a hex colour, or none
      --style <shape>       island, notch, home, ipad, ipad-home or plain (default: from the screenshot's size)
      --font <name>         font family or PostScript name (default: the system font, bold)
      --size <WxH>          output size (default: the screenshot's own size)
      --bleed               let the device run off the bottom edge
      --jpeg                write JPEG instead of PNG
  -o, --out <folder>        where to write (default: ./framed)
  -h, --help                show this help
      --version             print the version
"""

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("frame: \(message)\n".utf8))
    exit(2)
}

/// Files as given; folders expand to their PNG and JPEG files, sorted the way Finder sorts them.
func expand(_ paths: [String]) -> [URL] {
    paths.flatMap { path -> [URL] in
        let url = URL(fileURLWithPath: path)
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDir) else { fail("\(path) doesn't exist") }
        guard isDir.boolValue else { return [url] }
        let files = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)) ?? []
        return files.filter { ["png", "jpg", "jpeg"].contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }
}

func describe(_ size: PixelSize) -> String {
    guard let (slot, landscape) = AppStore.classify(size) else { return "not an App Store screenshot size" }
    return "\(slot.title)\(landscape ? ", landscape" : "")"
}

var args = Array(CommandLine.arguments.dropFirst())
if args.isEmpty || args.contains("-h") || args.contains("--help") { print(usage); exit(args.isEmpty ? 2 : 0) }
if args.contains("--version") { print("frame \(version)"); exit(0) }

if args.first == "sizes" {
    for family in [Family.iPhone, .iPad] {
        print(family.rawValue)
        for slot in AppStore.classes where slot.family == family {
            let portrait = slot.portrait.map(\.description).joined(separator: ", ")
            let landscape = slot.landscape.map(\.description).joined(separator: ", ")
            print("  \(slot.name)\n    portrait  \(portrait)\n    landscape \(landscape)\n    \(slot.devices)")
        }
        print("")
    }
    print("From Apple's “Screenshot specifications” page (App Store Connect Help), December 2026. Check it for which sizes are required.")
    exit(0)
}

if args.first == "check" {
    let files = expand(Array(args.dropFirst()))
    if files.isEmpty { fail("no screenshots to check") }
    var problems = 0
    let width = files.map(\.lastPathComponent.count).max() ?? 0
    for url in files {
        let name = url.lastPathComponent.padding(toLength: width, withPad: " ", startingAt: 0)
        guard let image = try? Composer.load(url) else { print("✗ \(name)  can't read it as an image"); problems += 1; continue }
        let size = PixelSize(image.width, image.height)
        var issues: [String] = []
        if AppStore.classify(size) == nil { issues.append("not an App Store screenshot size") }
        if Composer.hasAlpha(image) { issues.append("has an alpha channel (App Store Connect rejects transparency)") }
        if issues.isEmpty {
            print("✓ \(name)  \(size)  \(describe(size))")
        } else {
            problems += 1
            print("✗ \(name)  \(size)  \(issues.joined(separator: "; "))")
        }
    }
    exit(problems == 0 ? 0 : 1)
}

var options = Options()
var title: String?, subtitle: String?, captionsFile: String?
var out = "framed", jpeg = false
var inputs: [String] = []
var i = 0
@MainActor func value() -> String {
    i += 1
    guard i < args.count else { fail("\(args[i - 1]) needs a value") }
    return args[i]
}
while i < args.count {
    let arg = args[i]
    switch arg {
    case "-t", "--title": title = value()
    case "-s", "--subtitle": subtitle = value()
    case "-c", "--captions": captionsFile = value()
    case "-b", "--background":
        let v = value()
        let colors = v.split(separator: ",").map { RGB(hex: String($0)) }
        guard !colors.isEmpty, colors.allSatisfy({ $0 != nil }) else { fail("can't read the colour “\(v)”: use hex like 4F46E5 or 4F46E5,1E1B4B") }
        options.background = colors.compactMap { $0 }
    case "--text-color":
        let v = value()
        guard let c = RGB(hex: v) else { fail("can't read the colour “\(v)”") }
        options.textColor = c
    case "-f", "--frame":
        let v = value()
        if v.lowercased() == "none" { options.frame = nil } else {
            guard let c = FrameColor(parsing: v) else { fail("--frame takes black, silver, none or a hex colour") }
            options.frame = c
        }
    case "--style":
        let v = value()
        guard let s = DeviceStyle(rawValue: v.lowercased()), s != .none else {
            fail("--style takes \(DeviceStyle.allCases.filter { $0 != .none }.map(\.rawValue).joined(separator: ", "))")
        }
        options.style = s
    case "--font": options.fontName = value()
    case "--size":
        let v = value()
        guard let s = PixelSize(parsing: v) else { fail("--size takes WIDTHxHEIGHT, like 1320x2868") }
        options.size = s
    case "--bleed": options.bleed = true
    case "--jpeg": jpeg = true
    case "-o", "--out": out = value()
    default:
        if arg.hasPrefix("-") && arg.count > 1 { fail("unknown option \(arg) (see frame --help)") }
        inputs.append(arg)
    }
    i += 1
}

let files = expand(inputs)
if files.isEmpty { fail("no screenshots given (see frame --help)") }
var captions: [Caption?] = files.map { _ in title == nil && subtitle == nil ? nil : Caption(title: title ?? "", subtitle: subtitle) }
if let captionsFile {
    guard let text = try? String(contentsOfFile: captionsFile, encoding: .utf8) else { fail("can't read \(captionsFile)") }
    let list = Caption.parseFile(text)
    if list.count != files.count {
        FileHandle.standardError.write(Data("frame: note: \(list.count) captions for \(files.count) screenshots; extra screenshots get no caption\n".utf8))
    }
    captions = files.indices.map { $0 < list.count ? list[$0] : nil }
}

let outDir = URL(fileURLWithPath: out)
do { try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true) } catch { fail("can't create \(out)") }
var failures = 0
for (url, caption) in zip(files, captions) {
    do {
        let shot = try Composer.load(url)
        let framed = try Composer.render(shot, caption: caption, options: options)
        let target = outDir.appendingPathComponent(url.deletingPathExtension().lastPathComponent + (jpeg ? ".jpg" : ".png"))
        guard let data = Composer.encode(framed, jpeg: jpeg) else { throw FrameError.renderFailed }
        try data.write(to: target)
        let size = PixelSize(framed.width, framed.height)
        print("✓ \(out)/\(target.lastPathComponent)  \(size)  \(describe(size))")
    } catch {
        failures += 1
        FileHandle.standardError.write(Data("frame: \(url.lastPathComponent): \(error)\n".utf8))
    }
}
exit(failures == 0 ? 0 : 1)
