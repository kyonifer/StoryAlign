
// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "StoryAlignSwiftUISample",
    platforms: [
        .macOS(.v26)
    ],
    products: [
        .executable(
            name: "StoryAlignSwiftUISample",
            targets: ["StoryAlignSwiftUISample"]
        )
    ],
    dependencies: [
        .package(path: "../..")
    ],
    targets: [
        .executableTarget(
            name: "StoryAlignSwiftUISample",
            dependencies: [
                .product(name: "StoryAlignCore", package: "StoryAlign"),
            ],
            path: "Sources/StoryAlignSwiftUISample"
        )
    ]
)

