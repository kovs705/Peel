// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Peel",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "Peel", targets: ["Peel"])],
    targets: [
        .target(name: "Peel", path: "Peel/Sources/Peel", resources: [.process("Film.metal")]),
        .testTarget(name: "PeelTests", dependencies: ["Peel"], path: "Peel/Tests/PeelTests")
    ]
)
