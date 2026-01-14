// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "DesktopManager",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "DesktopManager",
            path: "Sources/DesktopManager",
            exclude: ["Info.plist"]
        )
    ]
)
