import CoreML

nonisolated enum NeuralEngine {
    static var isAvailable: Bool {
        MLModel.availableComputeDevices.contains { device in
            if case .neuralEngine = device { return true }
            return false
        }
    }

    /// The share of `model`'s estimated work Core ML plans to run on the Neural Engine; 0 when
    /// there is no plan.
    static func share(of model: URL, configuration: MLModelConfiguration = MLModelConfiguration()) async -> Double {
        configuration.computeUnits = .cpuAndNeuralEngine
        guard let plan = try? await MLComputePlan.load(contentsOf: model, configuration: configuration),
              case .program(let program) = plan.modelStructure else { return 0 }
        var neural = 0.0
        var total = 0.0
        func walk(_ block: MLModelStructure.Program.Block) {
            for operation in block.operations {
                let weight = plan.estimatedCost(of: operation)?.weight ?? 0
                total += weight
                if case .neuralEngine = plan.deviceUsage(for: operation)?.preferred { neural += weight }
                operation.blocks.forEach(walk)
            }
        }
        program.functions.values.forEach { walk($0.block) }
        return total > 0 ? neural / total : 0
    }
}
