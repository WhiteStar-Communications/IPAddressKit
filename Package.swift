// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "IPAddressKit",
    platforms: [
        .macOS(.v12),
        .iOS(.v15),
        .tvOS(.v15),
        .watchOS(.v8)
    ],
    products: [
        .library(
            name: "IPAddressKit",
            targets: ["IPAddressKit"]
        ),
    ],
    targets: [
        .target(
            name: "IPAddressKit"
        ),
        .testTarget(
            name: "IPAddressKitTests",
            dependencies: ["IPAddressKit"]
        ),
    ]
)
