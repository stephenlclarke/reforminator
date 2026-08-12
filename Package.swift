// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Reform",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Reform", targets: ["Reform"])
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-docc-plugin.git", from: "1.4.5")
    ],
    targets: [
        .executableTarget(
            name: "Reform",
            path: ".",
            exclude: [
                ".codex",
                ".github",
                ".build",
                ".markdownlint.json",
                "_site",
                "Assets",
                "coverage.lcov",
                "coverage.xml",
                "dist",
                "Makefile",
                "README.md",
                "script",
                "sonar-project.properties",
                "Tests",
                "Tools"
            ]
        ),
        .testTarget(name: "ReformTests", dependencies: ["Reform"], path: "Tests/ReformTests")
    ]
)
