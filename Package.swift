
// swift-tools-version:6.2

import PackageDescription

let package = Package(
    name: "StoryAlign",
    platforms: [
        .macOS(.v26),
        .iOS( .v26)
    ],
    products: [
        .library(
            name: "StoryAlignCore",
            targets: ["StoryAlignCore"]
        ),
        .executable(
            name: "storyalign",
            targets: ["StoryAlignCli"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/weichsel/ZIPFoundation.git",       from: "0.9.12"),
        .package(url: "https://github.com/scinfu/SwiftSoup.git",            from: "2.6.0"),
    ],
    targets: [
        .target(
            name: "StoryAlignCore",
            dependencies: [
                "ZIPFoundation",
                "SwiftSoup",
                "WhisperFramework",
            ],
            swiftSettings: [
                .enableExperimentalFeature("Extern")
            ],
            linkerSettings: [
                .linkedFramework("CoreML"),
                .linkedFramework("CoreAudio"),
            ]
        ),

        .executableTarget(
            name: "StoryAlignCli",
            dependencies: [
                "StoryAlignCore",
            ],

        ),

        .testTarget(
            name: "StoryAlignTests",
            dependencies: [
                "StoryAlignCore"
            ],
            resources: [
                .process("Resources"),
            ],
        ),
        .testTarget(
            name: "StoryAlignCliTests",
            dependencies: [
                "StoryAlignCore"
            ],
            path : "Tests/StoryAlignCliTests",
            exclude: [
                "StoryAlignCli/StoryAlignMain.swift"
            ],
            sources: [
                "."
            ],
        ),
        .binaryTarget(
            name: "WhisperFramework",
            url: "https://codeberg.org/richwaters/whisper.cpp-static-binaries/releases/download/v1.8.3-1-static-xcframework/whisper-v1.8.3-1.xcframework.static.zip",
            checksum: "e478d72b0e3a74d7b728cf0b90ea1508589a0688758635246862b77a3688007e"
        ),

    ]
)
