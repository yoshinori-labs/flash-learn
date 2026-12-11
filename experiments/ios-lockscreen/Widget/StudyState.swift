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
    private var revision: Int?

    var generation: Int { revision ?? 0 }

    var current: Word? {
        Word.deck.first { $0.id == pending.first }
    }

    mutating func advance(expectedGeneration: Int, learned: Bool) -> Bool {
        guard generation == expectedGeneration, let id = pending.first else { return false }
        pending.removeFirst()
        if !learned { pending.append(id) }
        revision = generation + 1
        return true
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

    @discardableResult
    func advance(expectedGeneration: Int, learned: Bool) throws -> Bool {
        var state = try read()
        guard state.advance(expectedGeneration: expectedGeneration, learned: learned) else { return false }
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(state).write(to: file, options: .atomic)
        return true
    }
}
