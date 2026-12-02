// swift-tools-version: 6.0

import PackageDescription

let package = Package(
  name: "Minefield",
  platforms: [
    .macOS(.v14)
  ],
  products: [
    .executable(name: "Minefield", targets: ["Minefield"]),
    .library(name: "MinefieldCore", targets: ["MinefieldCore"]),
  ],
  targets: [
    .target(name: "MinefieldCore"),
    .executableTarget(
      name: "Minefield",
      dependencies: ["MinefieldCore"]
    ),
    .testTarget(
      name: "MinefieldCoreTests",
      dependencies: ["MinefieldCore"]
    ),
    .testTarget(
      name: "MinefieldTests",
      dependencies: ["Minefield", "MinefieldCore"]
    ),
  ]
)
