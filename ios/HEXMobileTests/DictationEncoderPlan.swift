import CoreML
import Foundation
import Testing

/// Sum estimated operation costs. An unknown processor cannot count as CPU or Neural Engine.
struct DictationEncoderPlan: Sendable, Encodable {
    let hasNeuralEngine: Bool
    private(set) var operations = 0
    private(set) var weighted = 0
    private(set) var total = 0.0
    private(set) var neural = 0.0
    private(set) var unknown = 0.0

    var fraction: Double? {
        guard hasNeuralEngine, total > 0, unknown == 0 else { return nil }
        return neural / total
    }

    mutating func add(cost: Double?, prefersNeural: Bool?) {
        operations += 1
        guard let cost, cost.isFinite, cost > 0 else { return }
        weighted += 1
        total += cost
        switch prefersNeural {
        case true: neural += cost
        case nil: unknown += cost
        default: break
        }
    }

    enum Failure: LocalizedError {
        case compiledModel, program

        var errorDescription: String? {
            switch self {
            case .compiledModel: "The compiled model is missing. Check the prepared files."
            case .program: "Core ML didn’t return a plan for the English encoder."
            }
        }
    }

    /// Use a compiled component only. Core ML can abort when given a source package.
    static func inspect(_ url: URL, cpuOnly: Bool = false) async throws -> DictationEncoderPlan {
        guard url.pathExtension == "mlmodelc",
              FileManager.default.fileExists(atPath: url.appending(path: "coremldata.bin").path)
        else { throw Failure.compiledModel }
        try Task.checkCancellation()
        let config = MLModelConfiguration()
        config.computeUnits = cpuOnly ? .cpuOnly : .cpuAndNeuralEngine
        let plan = try await MLComputePlan.load(contentsOf: url, configuration: config)
        try Task.checkCancellation()
        guard case let .program(program) = plan.modelStructure else { throw Failure.program }
        let available = MLModel.availableComputeDevices.contains { device in
            if case .neuralEngine = device { return true }
            return false
        }
        var result = DictationEncoderPlan(hasNeuralEngine: available)
        func walk(_ block: MLModelStructure.Program.Block) throws {
            try Task.checkCancellation()
            for operation in block.operations {
                let neural = plan.deviceUsage(for: operation).map { usage in
                    if case .neuralEngine = usage.preferred { return true }
                    return false
                }
                result.add(cost: plan.estimatedCost(of: operation)?.weight, prefersNeural: neural)
                for nested in operation.blocks { try walk(nested) }
            }
        }
        for function in program.functions.values { try walk(function.block) }
        guard result.operations > 0 else { throw Failure.program }
        return result
    }
}

struct DictationEncoderPlanTests {
    @Test func weightsOperationsAndPreservesUnknownAssignments() throws {
        var value = DictationEncoderPlan(hasNeuralEngine: true)
        #expect(value.fraction == nil)
        value.add(cost: 0.03, prefersNeural: false)
        value.add(cost: 0.02, prefersNeural: false)
        value.add(cost: 0.15, prefersNeural: true)
        value.add(cost: 0, prefersNeural: nil)
        value.add(cost: nil, prefersNeural: nil)
        value.add(cost: .nan, prefersNeural: true)
        #expect(value.operations == 6 && value.weighted == 3)
        let weight = try #require(value.fraction)
        #expect(abs(weight - 0.75) < 1e-9)
        value.add(cost: 0.2, prefersNeural: nil)
        #expect(value.fraction == nil)
        var absent = DictationEncoderPlan(hasNeuralEngine: false)
        absent.add(cost: 1, prefersNeural: false)
        #expect(absent.fraction == nil)
    }

    @Test func refusesSourceAndMissingModelsBeforeCoreML() async {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        await #expect(throws: DictationEncoderPlan.Failure.compiledModel) {
            _ = try await DictationEncoderPlan.inspect(root.appending(path: "english.mlpackage"))
        }
        await #expect(throws: DictationEncoderPlan.Failure.compiledModel) {
            _ = try await DictationEncoderPlan.inspect(root.appending(path: "Missing.mlmodelc"))
        }
        #expect(!FileManager.default.fileExists(atPath: root.path))
    }
}
