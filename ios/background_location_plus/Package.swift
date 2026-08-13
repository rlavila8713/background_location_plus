// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "background_location_plus",
    platforms: [
        // Flutter 3.44 raises the floor to iOS 13, and Swift Package Manager is
        // only reachable from there on. The podspec still says 12.0 so projects
        // that stay on CocoaPods and an older Flutter keep building.
        .iOS("13.0"),
    ],
    products: [
        .library(name: "background-location-plus", targets: ["background_location_plus"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "background_location_plus",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy"),
            ]
        )
    ]
)
