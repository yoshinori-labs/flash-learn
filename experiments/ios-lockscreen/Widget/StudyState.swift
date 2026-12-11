import Foundation

struct Word: Sendable {
    let id: String
    let text: String
    let reading: String
    let meaning: String

    static let deck = [
        Word(id: "ja-k-01", text: "約束", reading: "やくそく", meaning: "约定"),
        Word(id: "ja-k-02", text: "準備", reading: "じゅんび", meaning: "准备"),
        Word(id: "ja-k-03", text: "散歩", reading: "さんぽ", meaning: "散步"),
    ]
}

struct StudyState: Codable, Sendable {
    private(set) var pending = Word.deck.map(\.id)

    var current: Word? {
        Word.deck.first { $0.id == pending.first }
    }

    mutating func advance(expectedID: String, learned: Bool) {
        guard pending.first == expectedID else { return }
        pending.removeFirst()
        if !learned { pending.append(expectedID) }
    }
}

actor StudyStore {
    static let shared = StudyStore(file: URL.applicationSupportDirectory.appending(path: "state.json"))
    private let file: URL

    init(file: URL) {
        self.file = file
    }

    func read() throws -> StudyState {
        do {
            return try JSONDecoder().decode(StudyState.self, from: Data(contentsOf: file))
        } catch CocoaError.fileReadNoSuchFile {
            return StudyState()
        }
    }

    func advance(expectedID: String, learned: Bool) throws {
        var state = try read()
        state.advance(expectedID: expectedID, learned: learned)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(state).write(to: file, options: .atomic)
    }
}
