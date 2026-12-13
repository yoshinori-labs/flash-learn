import Foundation

@main
struct StudyStoreCheck {
    static func main() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let vocabulary = URL(fileURLWithPath: CommandLine.arguments[1])
        let app = StudyStore(directory: folder, vocabulary: vocabulary)
        let extensionStore = StudyStore(directory: folder, vocabulary: vocabulary)
        let (initial, words) = try await app.read()
        precondition(words.count == 30 && initial.queue.count == 30)
        let (secondRead, _) = try await extensionStore.read()
        precondition(secondRead.queue == initial.queue)

        let (selected, _) = try await app.apply(.category(.phrase))
        precondition(selected.queue.count == 10 && selected.current(in: words)?.category == .phrase)
        let id = selected.queue[0]
        async let first = app.apply(.learn(selected.generation))
        async let second = extensionStore.apply(.learn(selected.generation))
        _ = try await (first, second)
        let (learned, _) = try await app.read()
        precondition(learned.learned == [id] && learned.generation == selected.generation + 1)
        let (restored, _) = try await extensionStore.apply(.restore(id))
        precondition(restored.learned.isEmpty && restored.queue.contains(id))
        let (skipped, _) = try await app.apply(.next(restored.generation))
        precondition(skipped.learned.isEmpty && skipped.queue.count == 9)
        let (staleLearn, _) = try await extensionStore.apply(.learn(restored.generation))
        precondition(staleLearn.queue == skipped.queue && staleLearn.learned.isEmpty)
        let (staleNext, _) = try await extensionStore.apply(.next(restored.generation))
        precondition(staleNext.queue == skipped.queue && staleNext.generation == skipped.generation)
        var latest = skipped
        while !latest.queue.isEmpty { (latest, _) = try await app.apply(.learn(latest.generation)) }
        precondition(latest.learned.count == 10 && latest.current(in: words) == nil)
        let (reset, _) = try await extensionStore.apply(.reset)
        precondition(reset.queue.count == 30 && reset.learned.isEmpty && reset.generation > latest.generation)

        do {
            _ = try await StudyStore(directory: nil, vocabulary: vocabulary).read()
            preconditionFailure("Missing group should throw")
        } catch StudyError.groupUnavailable {}
        try Data("invalid".utf8).write(to: folder.appendingPathComponent("study-v1.json"))
        do {
            _ = try await app.read()
            preconditionFailure("Invalid JSON should throw")
        } catch StudyError.invalidProgress {}
        let (repaired, _) = try await app.apply(.reset)
        precondition(repaired.queue.count == 30)
        print("PASS: category, skip, cross-store duplicate, learn, restore, completion, reset, missing group and corrupt state")
    }
}
