import Foundation

typealias AudioStartCompletion = @MainActor (Result<Void, Error>) -> Void

/// A cancelled system activation can still succeed. Finish it and its release before
/// a newer request changes the category or starts I/O.
@MainActor
final class AudioSessionTransitions {
    private var tail: Task<Void, Never>?
    private var start: Task<Void, Never>?

    var isActivating: Bool { start != nil }

    func activate(
        _ operation: @escaping @MainActor () async throws -> Void,
        completion: @escaping AudioStartCompletion
    ) {
        start?.cancel()
        let previous = tail
        let task = Task { [self] in
            await previous?.value
            let result: Result<Void, Error>
            do {
                try Task.checkCancellation()
                try await operation()
                result = .success(())
            } catch {
                result = .failure(error)
            }
            guard !Task.isCancelled else {
                completion(.failure(CancellationError()))
                return
            }
            start = nil
            completion(result)
        }
        start = task
        tail = task
    }

    func release(_ operation: @escaping @MainActor () async -> Void) {
        start?.cancel()
        start = nil
        let previous = tail
        tail = Task {
            await previous?.value
            await operation()
        }
    }

    func waitUntilSettled() async {
        await tail?.value
    }
}
