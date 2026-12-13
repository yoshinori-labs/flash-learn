import Darwin
import Foundation

enum Category: String, Codable, CaseIterable, Identifiable, Sendable {
    case all, kanji, loanword, phrase
    var id: Self { self }
    var title: String {
        switch self {
        case .all: "全部"
        case .kanji: "日语汉字词"
        case .loanword: "日语外来语"
        case .phrase: "日语短语"
        }
    }
}

struct Word: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let category: Category
    let text: String
    let reading: String
    let meaning: String

    static func load(at url: URL?) throws -> [Word] {
        guard let url else { throw StudyError.vocabularyUnavailable }
        let words = try JSONDecoder().decode([Word].self, from: Data(contentsOf: url))
        guard words.count == 30, Set(words.map(\.id)).count == 30 else { throw StudyError.vocabularyUnavailable }
        return words
    }
}

enum StudyError: LocalizedError {
    case groupUnavailable, vocabularyUnavailable, invalidProgress, lockUnavailable
    var errorDescription: String? {
        switch self {
        case .groupUnavailable: "共享容器不可用，请检查 App Groups 签名。"
        case .vocabularyUnavailable: "无法读取词库。"
        case .invalidProgress: "学习记录无法读取，可重置测试进度。"
        case .lockUnavailable: "暂时无法访问共享学习记录。"
        }
    }
}

enum StudyAction {
    case next(Int), learn(Int), category(Category), restore(String), reset
}

struct StudyState: Codable, Sendable {
    var category: Category = .all
    var learned: Set<String> = []
    var queue: [String] = []
    var generation = 0

    func current(in words: [Word]) -> Word? { words.first { $0.id == queue.first } }

    func eligible(in words: [Word]) -> Set<String> {
        Set(words.filter { category == .all || $0.category == category }.map(\.id)).subtracting(learned)
    }

    mutating func apply(_ action: StudyAction, words: [Word]) -> Bool {
        switch action {
        case .next(let expected), .learn(let expected):
            guard expected == generation, let id = queue.first else { return false }
            queue.removeFirst()
            if case .learn = action { learned.insert(id) }
            if queue.isEmpty { refill(words, excludingFirst: id) }
        case .category(let value):
            guard category != value else { return false }
            category = value
            refill(words)
        case .restore(let id):
            guard learned.remove(id) != nil else { return false }
            if eligible(in: words).contains(id) { queue.append(id) }
        case .reset:
            category = .all
            learned.removeAll()
            refill(words)
        }
        generation += 1
        return true
    }

    mutating func refill(_ words: [Word], excludingFirst previous: String? = nil) {
        queue = eligible(in: words).shuffled()
        if queue.count > 1 && queue.first == previous { queue.swapAt(0, 1) }
    }

    func validate(_ words: [Word]) throws {
        let eligible = eligible(in: words)
        guard learned.isSubset(of: Set(words.map(\.id))),
              Set(queue).isSubset(of: eligible), Set(queue).count == queue.count,
              queue.isEmpty == eligible.isEmpty, generation >= 0 else { throw StudyError.invalidProgress }
    }
}

actor StudyStore {
    static let group = "group.com.yoshinorilabs.flashlearn.lockscreen"

    static let shared = StudyStore(directory: {
        #if os(iOS)
        let manager = FileManager.default
        let remapped = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] ?? []
        // Ask the OS for access, including a signing tool's explicit remapping of this group.
        let candidates = [group] + remapped.filter { $0 == group || $0.hasPrefix(group + ".") }
        return candidates.lazy.compactMap { manager.containerURL(forSecurityApplicationGroupIdentifier: $0) }.first
        #else
        return nil
        #endif
    }(), vocabulary: Bundle.main.url(forResource: "words", withExtension: "json"))

    private let directory: URL?
    private let vocabulary: URL?

    init(directory: URL?, vocabulary: URL?) {
        self.directory = directory
        self.vocabulary = vocabulary
    }

    func read() throws -> (StudyState, [Word]) { try transaction(nil) }

    func apply(_ action: StudyAction) throws -> (StudyState, [Word]) { try transaction(action) }

    private func transaction(_ action: StudyAction?) throws -> (StudyState, [Word]) {
        guard let directory else { throw StudyError.groupUnavailable }
        let words = try Word.load(at: vocabulary)
        let lock = open(directory.appendingPathComponent("study.lock").path, O_CREAT | O_RDWR, 0o600)
        guard lock >= 0 else { throw StudyError.lockUnavailable }
        defer { close(lock) }
        guard flock(lock, LOCK_EX) == 0 else { throw StudyError.lockUnavailable }
        defer { flock(lock, LOCK_UN) }

        let file = directory.appendingPathComponent("study-v1.json")
        var state: StudyState
        var new = false
        do {
            let data = try Data(contentsOf: file)
            do { state = try JSONDecoder().decode(StudyState.self, from: data) }
            catch { throw StudyError.invalidProgress }
            try state.validate(words)
        } catch CocoaError.fileReadNoSuchFile {
            new = true
            state = StudyState()
            state.refill(words)
        } catch StudyError.invalidProgress {
            guard case .reset? = action else { throw StudyError.invalidProgress }
            new = true
            state = StudyState(generation: Int.random(in: 1...1_000_000_000))
        }

        let changed = action.map { state.apply($0, words: words) } ?? false
        if new || changed { try JSONEncoder().encode(state).write(to: file, options: .atomic) }
        return (state, words)
    }
}
