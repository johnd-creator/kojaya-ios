// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "KojayaCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    targets: [
        .target(name: "KojayaCore"),
        .testTarget(name: "KojayaCoreTests", dependencies: ["KojayaCore"])
    ]
)
