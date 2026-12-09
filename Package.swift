// swift-tools-version: 6.0
import PackageDescription
let package = Package(
    name: "TutoFrame",
    platforms: [.macOS(.v15)],
    products: [.executable(name: "TutoFrameUpdater", targets: ["TutoFrameUpdater"]), .executable(name: "TutoFrame", targets: ["TutoFrameApp"]), .library(name: "TutoFrameCore", targets: ["TutoFrameCore"]), .library(name: "TutoFrameMedia", targets: ["TutoFrameMedia"])],
    targets: [
        .target(name: "TutoFrameCore"),
        .executableTarget(name: "TutoFrameUpdater", dependencies: ["TutoFrameCore"]),
        .target(name: "TutoFrameMedia", dependencies: ["TutoFrameCore"]),
        .executableTarget(name: "TutoFrameApp", dependencies: ["TutoFrameCore", "TutoFrameMedia"], resources: [.copy("Resources")]),
        .testTarget(name: "TutoFrameCoreTests", dependencies: ["TutoFrameCore"]),
        .testTarget(name: "TutoFrameMediaTests", dependencies: ["TutoFrameMedia"]),
        .testTarget(name: "TutoFrameAppTests", dependencies: ["TutoFrameApp", "TutoFrameCore", "TutoFrameMedia"])
    ],
    swiftLanguageModes: [.v6]
)
