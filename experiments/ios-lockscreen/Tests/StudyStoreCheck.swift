import Foundation

@main
struct StudyStoreCheck {
    static func main() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appending(path: "state.json")
        let store = StudyStore(file: file)
        let initial = try await store.read()
        precondition(initial.current?.id == "ja-k-01")

        try await store.advance(expectedID: "ja-k-01", learned: false)
        try await store.advance(expectedID: "ja-k-01", learned: true)
        let reopened = StudyStore(file: file)
        let skipped = try await reopened.read()
        precondition(skipped.pending == ["ja-k-02", "ja-k-03", "ja-k-01"])

        for id in skipped.pending {
            try await reopened.advance(expectedID: id, learned: true)
        }
        let finished = try await StudyStore(file: file).read()
        precondition(finished.current == nil && finished.pending.isEmpty)
        print("StudyStore: skip, stale action, learn, reopen, completion passed")
    }
}
