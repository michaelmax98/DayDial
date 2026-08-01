// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DayDial",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "DayDial", targets: ["DayDial"])
    ],
    targets: [
        .executableTarget(
            name: "DayDial",
            path: "Sources/DayDial",
            linkerSettings: [
                .linkedFramework("ServiceManagement")
            ]
        )
    ]
)
