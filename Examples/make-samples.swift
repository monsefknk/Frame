// Renders the demo screenshots in Examples/screens: a made-up plant-care app at real App Store sizes.
// Run from the repo root:  swift Examples/make-samples.swift
import AppKit
import SwiftUI

let green = Color(red: 0.13, green: 0.59, blue: 0.37), ink = Color(red: 0.08, green: 0.09, blue: 0.10)
let grouped = Color(red: 0.95, green: 0.95, blue: 0.97), water = Color(red: 0.20, green: 0.52, blue: 0.96)

struct StatusBar: View {
    var body: some View {
        HStack {
            Text("9:41").font(.system(size: 17, weight: .semibold))
            Spacer()
            HStack(spacing: 6) { Image(systemName: "cellularbars"); Image(systemName: "wifi"); Image(systemName: "battery.100") }
                .font(.system(size: 15, weight: .semibold))
        }
        .padding(.horizontal, 34).padding(.top, 20).frame(height: 62).foregroundStyle(ink)
    }
}

struct PlantRow: View {
    var name: String, place: String, tint: Color, due: Bool
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "leaf.fill").font(.system(size: 22)).foregroundStyle(.white)
                .frame(width: 48, height: 48).background(tint, in: RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 3) {
                Text(name).font(.system(size: 18, weight: .semibold))
                Text(place).font(.system(size: 14)).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: due ? "drop.fill" : "checkmark.circle.fill").font(.system(size: 24))
                .foregroundStyle(due ? water : green)
        }
        .padding(.vertical, 10)
    }
}

struct TabBar: View {
    var body: some View {
        HStack {
            ForEach([("leaf.fill", "Today"), ("square.grid.2x2", "Plants"), ("calendar", "Schedule"), ("gearshape", "Settings")], id: \.1) { icon, label in
                VStack(spacing: 4) { Image(systemName: icon).font(.system(size: 22)); Text(label).font(.system(size: 11, weight: .medium)) }
                    .foregroundStyle(label == "Today" ? green : .secondary).frame(maxWidth: .infinity)
            }
        }
        .padding(.top, 10).padding(.bottom, 34).background(.white)
    }
}

struct Today: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StatusBar()
            Text("Today").font(.system(size: 36, weight: .bold)).padding(.horizontal, 22).padding(.top, 14)
            Text("3 plants need water").font(.system(size: 17)).foregroundStyle(.secondary).padding(.horizontal, 22)
            HStack(spacing: 20) {
                ZStack {
                    Circle().stroke(green.opacity(0.18), lineWidth: 14)
                    Circle().trim(from: 0, to: 0.625).stroke(green, style: StrokeStyle(lineWidth: 14, lineCap: .round)).rotationEffect(.degrees(-90))
                    Text("5/8").font(.system(size: 22, weight: .bold))
                }
                .frame(width: 96, height: 96)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Watered this week").font(.system(size: 15)).foregroundStyle(.secondary)
                    Text("5 of 8 plants").font(.system(size: 24, weight: .bold))
                    Text("🔥 12-day streak").font(.system(size: 15, weight: .medium))
                }
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: RoundedRectangle(cornerRadius: 22)).padding(20)
            VStack(spacing: 0) {
                PlantRow(name: "Monstera", place: "Living room · every 7 days", tint: green, due: true)
                Divider()
                PlantRow(name: "Fiddle-leaf fig", place: "Office · every 10 days", tint: .orange, due: true)
                Divider()
                PlantRow(name: "Calathea", place: "Bedroom · every 5 days", tint: .pink, due: true)
                Divider()
                PlantRow(name: "Snake plant", place: "Hallway · every 21 days", tint: .teal, due: false)
                Divider()
                PlantRow(name: "Pothos", place: "Kitchen · every 7 days", tint: .indigo, due: false)
            }
            .padding(.horizontal, 18).background(.white, in: RoundedRectangle(cornerRadius: 22)).padding(.horizontal, 20)
            Spacer()
            TabBar()
        }
        .foregroundStyle(ink).background(grouped)
    }
}

struct Detail: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .top) {
                LinearGradient(colors: [Color(red: 0.55, green: 0.85, blue: 0.55), green], startPoint: .top, endPoint: .bottom)
                Image(systemName: "leaf.fill").font(.system(size: 170)).foregroundStyle(.white.opacity(0.9)).padding(.top, 120)
                StatusBar().foregroundStyle(.white)
            }
            .frame(height: 390)
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Monstera deliciosa").font(.system(size: 30, weight: .bold))
                    Text("Living room · bright, indirect light").font(.system(size: 16)).foregroundStyle(.secondary)
                }
                HStack(spacing: 12) {
                    ForEach([("drop.fill", "Every 7 days"), ("sun.max.fill", "Medium light"), ("humidity.fill", "60% humidity")], id: \.1) { icon, text in
                        VStack(spacing: 8) { Image(systemName: icon).font(.system(size: 22)).foregroundStyle(green); Text(text).font(.system(size: 13, weight: .medium)) }
                            .frame(maxWidth: .infinity).padding(.vertical, 14).background(.white, in: RoundedRectangle(cornerRadius: 16))
                    }
                }
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Next watering").font(.system(size: 15)).foregroundStyle(.secondary)
                        Text("Tomorrow").font(.system(size: 24, weight: .bold))
                    }
                    Spacer()
                    Text("Water now").font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 20).padding(.vertical, 12).background(water, in: Capsule())
                }
                .padding(18).background(.white, in: RoundedRectangle(cornerRadius: 20))
                VStack(alignment: .leading, spacing: 12) {
                    Text("Last 8 weeks").font(.system(size: 17, weight: .semibold))
                    HStack(alignment: .bottom, spacing: 12) {
                        ForEach(Array([0.6, 0.8, 0.7, 1.0, 0.9, 0.75, 1.0, 0.95].enumerated()), id: \.offset) { _, v in
                            RoundedRectangle(cornerRadius: 6).fill(green.opacity(0.35 + v * 0.6)).frame(height: 120 * v)
                        }
                    }
                    .frame(height: 120)
                }
                .padding(18).background(.white, in: RoundedRectangle(cornerRadius: 20))
            }
            .padding(20)
            Spacer()
        }
        .foregroundStyle(ink).background(grouped)
    }
}

struct Rooms: View {
    let plants: [(String, Color, String)] = [("Monstera", .green, "Water tomorrow"), ("Bird of paradise", .orange, "Water in 3 days"),
                                              ("Rubber plant", .red, "Water today"), ("String of pearls", .teal, "Water in 6 days"),
                                              ("Peace lily", .indigo, "Water in 2 days"), ("Olive tree", .brown, "Water in 9 days")]
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Sprout").font(.system(size: 28, weight: .bold)).padding(.bottom, 14).padding(.top, 40)
                ForEach([("leaf.fill", "Today"), ("square.grid.2x2", "All plants"), ("sofa.fill", "Living room"), ("bed.double.fill", "Bedroom"),
                         ("fork.knife", "Kitchen"), ("desktopcomputer", "Office")], id: \.1) { icon, name in
                    Label(name, systemImage: icon).font(.system(size: 17, weight: name == "Living room" ? .semibold : .regular))
                        .foregroundStyle(name == "Living room" ? .white : ink).padding(.horizontal, 14).padding(.vertical, 11)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(name == "Living room" ? green : .clear, in: RoundedRectangle(cornerRadius: 12))
                }
                Spacer()
            }
            .padding(.horizontal, 18).frame(width: 300).background(grouped)
            VStack(alignment: .leading, spacing: 22) {
                Text("Living room").font(.system(size: 34, weight: .bold)).padding(.top, 40)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 22), count: 3), spacing: 22) {
                    ForEach(plants, id: \.0) { name, tint, note in
                        VStack(alignment: .leading, spacing: 0) {
                            Image(systemName: "leaf.fill").font(.system(size: 70)).foregroundStyle(.white.opacity(0.9))
                                .frame(maxWidth: .infinity).frame(height: 190).background(tint.gradient)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(name).font(.system(size: 19, weight: .semibold))
                                Text(note).font(.system(size: 15)).foregroundStyle(note == "Water today" ? water : .secondary)
                            }
                            .padding(16)
                        }
                        .background(.white).clipShape(RoundedRectangle(cornerRadius: 20))
                        .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 36).frame(maxWidth: .infinity).background(Color(white: 0.985))
        }
        .foregroundStyle(ink)
    }
}

@MainActor func save(_ view: some View, _ size: CGSize, scale: CGFloat, _ name: String) {
    let host = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
    host.appearance = NSAppearance(named: .aqua)
    host.frame = NSRect(origin: .zero, size: size)
    let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size
    host.cacheDisplay(in: host.bounds, to: rep)
    // Screenshots from a device have no alpha channel; neither should these.
    let opaque = CGContext(data: nil, width: rep.pixelsWide, height: rep.pixelsHigh, bitsPerComponent: 8, bytesPerRow: 0,
                           space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    opaque.setFillColor(.white)
    opaque.fill(CGRect(x: 0, y: 0, width: rep.pixelsWide, height: rep.pixelsHigh))
    opaque.draw(rep.cgImage!, in: CGRect(x: 0, y: 0, width: rep.pixelsWide, height: rep.pixelsHigh))
    let url = URL(fileURLWithPath: "Examples/screens/\(name).png")
    let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, opaque.makeImage()!, nil)
    CGImageDestinationFinalize(dest)
    print("wrote \(url.path) (\(rep.pixelsWide)×\(rep.pixelsHigh))")
}

final class Delegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        MainActor.assumeIsolated {
            try? FileManager.default.createDirectory(atPath: "Examples/screens", withIntermediateDirectories: true)
            save(Today(), CGSize(width: 440, height: 956), scale: 3, "01-today")
            save(Detail(), CGSize(width: 440, height: 956), scale: 3, "02-plant")
            save(Rooms(), CGSize(width: 1376, height: 1032), scale: 2, "03-ipad")
        }
        exit(0)
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let delegate = Delegate()
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
}
