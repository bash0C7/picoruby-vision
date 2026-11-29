// swift-tools-version:6.3
import PackageDescription

let package = Package(
    name: "PicoRubyVision",
    platforms: [.macOS("26.0"), .iOS("26.0")],
    products: [
        .library(name: "PicoRubyVision", type: .static, targets: ["PicoRubyVision"])
    ],
    targets: [
        .target(name: "PicoRubyVision", path: "Sources/PicoRubyVision")
    ]
)
