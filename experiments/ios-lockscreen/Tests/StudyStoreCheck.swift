import Foundation

@main
struct StudyStoreCheck {
    static func main() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appending(path: "state.json")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        // V0.0.3 stored only the pending IDs.
        try Data(#"{"pending":["ja-k-01","ja-k-02","ja-k-03"]}"#.utf8).write(to: file)
        let store = StudyStore(file: file)
        let initial = try await store.read()
        precondition(initial.current?.id == "ja-k-01" && initial.generation == 0)

        async let first = store.advance(expectedGeneration: 0, learned: false)
        async let second = store.advance(expectedGeneration: 0, learned: false)
        let outcomes = try await [first, second]
        precondition(outcomes.filter { $0 }.count == 1)
        let stale = try await store.advance(expectedGeneration: 0, learned: true)
        precondition(!stale)
        let reopened = StudyStore(file: file)
        let skipped = try await reopened.read()
        precondition(skipped.pending == ["ja-k-02", "ja-k-03", "ja-k-01"] && skipped.generation == 1)

        for generation in 1...3 {
            let changed = try await reopened.advance(expectedGeneration: generation, learned: true)
            precondition(changed)
        }
        let finished = try await StudyStore(file: file).read()
        precondition(finished.current == nil && finished.pending.isEmpty && finished.generation == 4)
        let empty = try await reopened.advance(expectedGeneration: 4, learned: true)
        precondition(!empty)
        print("StudyStore: legacy state, concurrent duplicate, stale action, learn, reopen, completion passed")
    }
}
