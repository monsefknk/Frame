// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Frame",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "frame", targets: ["frame"])],
    targets: [
        .target(name: "FrameKit"),
        .executableTarget(name: "frame", dependencies: ["FrameKit"]),
        .testTarget(name: "FrameKitTests", dependencies: ["FrameKit"]),
    ]
)
