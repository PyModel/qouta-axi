// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "QuotaAXIMenu",
  platforms: [.macOS(.v14)],
  products: [.executable(name: "QuotaAXIMenu", targets: ["QuotaAXIMenu"])],
  targets: [
    .target(name: "QuotaMenuCore"),
    .executableTarget(
      name: "QuotaAXIMenu", dependencies: ["QuotaMenuCore"], resources: [.copy("ProviderMarks")]),
    .testTarget(name: "QuotaMenuCoreTests", dependencies: ["QuotaMenuCore"]),
    .testTarget(name: "QuotaAXIMenuTests", dependencies: ["QuotaAXIMenu", "QuotaMenuCore"]),
  ]
)
