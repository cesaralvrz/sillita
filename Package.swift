// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Sillita",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "SillitaCore", targets: ["SillitaCore"]),
        .library(name: "SillitaAI", targets: ["SillitaAI"]),
        .executable(name: "SillitaApp", targets: ["SillitaApp"]),
    ],
    targets: [
        .target(name: "SillitaCore", path: "Sources/SillitaCore"),
        .target(name: "SillitaAI", dependencies: ["SillitaCore"], path: "Sources/SillitaAI"),
        .executableTarget(
            name: "SillitaApp",
            dependencies: ["SillitaCore", "SillitaAI"],
            path: "Sources/SillitaApp",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "SillitaCoreTests",
            dependencies: ["SillitaCore"],
            path: "Tests/SillitaCoreTests"
        ),
        .testTarget(
            name: "SillitaAITests",
            dependencies: ["SillitaAI", "SillitaCore"],
            path: "Tests/SillitaAITests"
        ),
    ],
    swiftLanguageModes: [.v6]
)
