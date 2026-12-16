import Darwin
import Foundation

enum Level: String, CaseIterable, Codable, Identifiable, Sendable {
    case N1, N2, N3
    var id: Self { self }
}

struct Word: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let category: String
    let text: String
    let reading: String
    let meaning: String
    var stage: String { category == "phrase" ? "短语 2/2" : "单词 1/2" }
}

struct Pair: Codable, Identifiable, Sendable {
    let id: String
    let level: Level
    let word: Word
    let phrase: Word
}

struct Deck: Sendable {
    let pairs: [Pair]
    let index: [String: Pair]
    init(_ pairs: [Pair]) {
        self.pairs = pairs
        index = Dictionary(uniqueKeysWithValues: pairs.map { ($0.id, $0) })
    }
    static func load(_ url: URL?) throws -> Deck {
        guard let url else { throw StudyError.vocabularyUnavailable }
        let pairs = try JSONDecoder().decode([Pair].self, from: Data(contentsOf: url))
        guard !pairs.isEmpty, Set(pairs.map(\.id)).count == pairs.count,
              pairs.allSatisfy({ $0.word.id == $0.id && $0.phrase.id == $0.id + "/p" &&
                  $0.phrase.text.contains($0.word.text) && $0.phrase.reading.contains($0.word.reading) })
        else { throw StudyError.vocabularyUnavailable }
        return Deck(pairs)
    }
}

enum StudyError: LocalizedError {
    case groupUnavailable, vocabularyUnavailable, invalidProgress, lockUnavailable
    var errorDescription: String? {
        switch self {
        case .groupUnavailable: "共享容器不可用，请检查 App Groups 签名。"
        case .vocabularyUnavailable: "无法读取词库。"
        case .invalidProgress: "学习记录无法读取，可重置学习进度。"
        case .lockUnavailable: "暂时无法访问共享学习记录。"
        }
    }
}

enum StudyAction {
    case next(Int), learn(Int), toggle(Level), restore(String), reset
}

struct StudyState: Codable, Sendable {
    var levels: Set<Level> = [.N2, .N3]
    var learned: Set<String> = []
    // Head = current group. Suspended phrase stages survive level changes.
    var queue: [String] = []
    var phrases: Set<String> = []
    var generation = Int.random(in: 1_000_000_001...2_000_000_000)

    func current(in deck: Deck) -> Word? {
        guard let id = queue.first, let pair = deck.index[id] else { return nil }
        return phrases.contains(id) ? pair.phrase : pair.word
    }

    func complete(_ id: String) -> Bool {
        learned.contains(id) && learned.contains(id + "/p")
    }

    func eligible(_ deck: Deck) -> [String] {
        deck.pairs.compactMap { levels.contains($0.level) && (!complete($0.id) || phrases.contains($0.id)) ? $0.id : nil }
    }

    mutating func refill(_ deck: Deck, after previous: String? = nil) {
        queue = eligible(deck).shuffled()
        if let i = queue.firstIndex(where: { phrases.contains($0) }) { queue.swapAt(0, i) }
        else if queue.count > 1 && queue.first == previous { queue.swapAt(0, 1) }
    }

    mutating func apply(_ action: StudyAction, words: Deck) -> Bool {
        switch action {
        case .next(let expected), .learn(let expected):
            guard expected == generation, let id = queue.first, let card = current(in: words) else { return false }
            if case .learn = action { learned.insert(card.id) }
            if phrases.remove(id) != nil {
                queue.removeFirst()
                if queue.isEmpty { refill(words, after: id) }
            } else {
                phrases.insert(id)
            }
        case .toggle(let level):
            if levels.contains(level) {
                guard levels.count > 1 else { return false }
                levels.remove(level)
                queue.removeAll { words.index[$0]?.level == level }
            } else {
                levels.insert(level)
                let added = eligible(words).filter { words.index[$0]?.level == level }
                let keep = queue.first.map { phrases.contains($0) } == true ? 1 : 0
                let rest = Array(queue.dropFirst(keep)) + added
                queue = Array(queue.prefix(keep)) + rest.filter { phrases.contains($0) } + rest.filter { !phrases.contains($0) }.shuffled()
            }
            if queue.isEmpty { refill(words) }
        case .restore(let card):
            guard learned.remove(card) != nil else { return false }
            let id = card.hasSuffix("/p") ? String(card.dropLast(2)) : card
            if let pair = words.index[id], levels.contains(pair.level), !queue.contains(id) { queue.append(id) }
        case .reset:
            levels = [.N2, .N3]
            learned.removeAll()
            phrases.removeAll()
            refill(words)
        }
        generation += 1
        return true
    }

    mutating func reconcile(_ deck: Deck) throws -> Bool {
        guard !levels.isEmpty, generation >= 0, generation < Int.max - 1,
              Set(queue).count == queue.count else { throw StudyError.invalidProgress }
        let old = queue
        queue = queue.filter { id in
            guard let pair = deck.index[id] else { return false }
            return levels.contains(pair.level) && (!complete(id) || phrases.contains(id))
        }
        if queue.isEmpty { refill(deck) }
        guard old != queue else { return false }
        generation += 1
        return true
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
    }(), vocabulary: Bundle.main.url(forResource: "pairs", withExtension: "json"))

    private let directory: URL?
    private var cached: Deck?
    private let vocabulary: URL?

    init(directory: URL?, vocabulary: URL?) {
        self.directory = directory
        self.vocabulary = vocabulary
    }

    func read() throws -> (StudyState, Deck) { try transaction(nil) }

    func apply(_ action: StudyAction) throws -> (StudyState, Deck) { try transaction(action) }

    private func transaction(_ action: StudyAction?) throws -> (StudyState, Deck) {
        guard let directory else { throw StudyError.groupUnavailable }
        let words = try cached ?? Deck.load(vocabulary)
        cached = words
        let lock = open(directory.appendingPathComponent("study.lock").path, O_CREAT | O_RDWR, 0o600)
        guard lock >= 0 else { throw StudyError.lockUnavailable }
        defer { close(lock) }
        guard flock(lock, LOCK_EX) == 0 else { throw StudyError.lockUnavailable }
        defer { flock(lock, LOCK_UN) }

        let file = directory.appendingPathComponent("study-v2.json")
        var state: StudyState
        var new = false
        do {
            let data = try Data(contentsOf: file)
            do { state = try JSONDecoder().decode(StudyState.self, from: data) }
            catch { throw StudyError.invalidProgress }
            new = try state.reconcile(words)
        } catch CocoaError.fileReadNoSuchFile {
            new = true
            state = StudyState()
            state.refill(words)
        } catch StudyError.invalidProgress {
            guard case .reset? = action else { throw StudyError.invalidProgress }
            new = true
            state = StudyState()
        }

        let changed = action.map { state.apply($0, words: words) } ?? false
        if new || changed { try JSONEncoder().encode(state).write(to: file, options: .atomic) }
        return (state, words)
    }
}
