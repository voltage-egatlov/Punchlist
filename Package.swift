// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Punchlist",
    platforms: [.macOS(.v14)],
    targets: [
        // The file format: parsing, sequencing/blocker logic, and edits. No UI, fully testable.
        .target(name: "PunchlistCore"),
        // The menu bar app itself.
        .executableTarget(name: "Punchlist", dependencies: ["PunchlistCore"]),
        .testTarget(name: "PunchlistCoreTests", dependencies: ["PunchlistCore"]),
    ]
)
