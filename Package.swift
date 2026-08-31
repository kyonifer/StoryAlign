
// swift-tools-version:6.2

import PackageDescription

let package = Package(
    name: "StoryAlign",
    platforms: [
        .macOS(.v15),
        .iOS( .v18)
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
                .enableExperimentalFeature("Extern"),
                .define("OS_HAS_HARD_MEMORY_LIMIT", .when(platforms: [.iOS, .watchOS, .tvOS, .visionOS]))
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
            url: "https://codeberg.org/richwaters/whisper.cpp-static-binaries/releases/download/v1.9.3-static-xcframework/whisper-v1.9.3.xcframework.static.zip",
            checksum: "9d7b3e1d4bd48625e0b253b2fe1768f8cf43c3c01895eea8041981d64e669770"
        ),
    ]
)
