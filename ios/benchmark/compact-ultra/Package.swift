// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "FluidAudio",
    platforms: [.iOS(.v17)],
    products: [.library(name: "FluidAudio", targets: ["FluidAudio"])],
    targets: [
        .target(
            name: "FluidAudio",
            dependencies: ["FastClusterWrapper", "MachTaskSelfWrapper"],
            exclude: ["ASR/Parakeet/Unified/benchmark.md"]
        ),
        .target(name: "FastClusterWrapper"),
        .target(name: "MachTaskSelfWrapper")
    ],
    cxxLanguageStandard: .cxx17
)
