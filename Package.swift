// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "SS-OLED-Mac-Controller",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "SS-OLED-Mac-Controller",
            targets: ["SSOLEDMacController"]
        )
    ],
    targets: [
        .executableTarget(
            name: "SSOLEDMacController",
            path: "Sources/SSOLEDMacController",
            linkerSettings: [
                .linkedFramework("Accelerate"),
                .linkedFramework("AppIntents"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("CoreMedia"),
                .linkedFramework("IOKit"),
                .linkedFramework("ServiceManagement"),
                .linkedFramework("ScreenCaptureKit")
            ]
        ),
    ]
)
