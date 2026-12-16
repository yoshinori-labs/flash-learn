import Foundation

@main
struct StudyStoreCheck {
    static func main() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = URL(fileURLWithPath: CommandLine.arguments[1])
        let deck = try Deck.load(url)
        precondition(Set(deck.pairs.map { $0.word.text + ":" + $0.word.reading }).count == deck.pairs.count)
        for p in deck.pairs {
            precondition(p.word.text.range(of: "\\p{Han}", options: .regularExpression) != nil)
            precondition(p.phrase.category == "phrase" && p.word.category == "kanji")
            precondition(!p.phrase.meaning.isEmpty && !p.word.meaning.isEmpty)
        }
        precondition(deck.index["ja:潜る:くぐる"]?.level == .N1)
        precondition(deck.index["ja:潜る:もぐる"]?.level == .N2)
        precondition(deck.index["ja:確認:かくにん"]?.level == .N3)
        for mask in 1...7 {
            let selected = Set(Level.allCases.enumerated().compactMap { mask & (1 << $0.offset) != 0 ? $0.element : nil })
            var state = StudyState(levels: selected)
            state.refill(deck)
            let first = state.queue
            precondition(Set(first) == Set(deck.pairs.filter { selected.contains($0.level) }.map(\.id)))
            for id in first {
                precondition(state.current(in: deck) == deck.index[id]?.word)
                precondition(state.apply(.next(state.generation), words: deck))
                precondition(state.current(in: deck) == deck.index[id]?.phrase)
                precondition(state.apply(.next(state.generation), words: deck))
            }
            precondition(state.learned.isEmpty && first.last != state.queue.first)
            precondition(first != state.queue && Set(first) == Set(state.queue))
        }

        let pair = deck.index["ja:確認:かくにん"]!
        let small = Deck([pair])
        for word in [true,false] {
            for phrase in [true,false] {
                var s = StudyState()
                s.refill(small)
                let g = s.generation
                precondition(s.apply(word ? .learn(g) : .next(g), words: small))
                precondition(!s.apply(.learn(g), words: small))
                precondition(s.current(in: small) == pair.phrase)
                precondition(s.apply(phrase ? .learn(g+1) : .next(g+1), words: small))
                precondition(s.learned.contains(pair.id) == word && s.learned.contains(pair.phrase.id) == phrase)
                if !s.queue.isEmpty {
                    precondition(!(word && phrase) && s.current(in: small) == pair.word)
                    precondition(s.apply(word ? .next(s.generation) : .learn(s.generation), words: small))
                    precondition(s.current(in: small) == pair.phrase)
                    precondition(s.apply(phrase ? .next(s.generation) : .learn(s.generation), words: small))
                }
                precondition(s.complete(pair.id) && s.queue.isEmpty)
                precondition(s.apply(.restore(pair.phrase.id), words: small))
                precondition(s.queue == [pair.id] && s.learned == [pair.id])
            }
        }

        let legacy = folder.appendingPathComponent("study-v1.json")
        let bytes = Data(#"{"learned":["ja-k-01"]}"#.utf8)
        try bytes.write(to: legacy)
        let app = StudyStore(directory: folder, vocabulary: url)
        let widget = StudyStore(directory: folder, vocabulary: url)
        let (initial, _) = try await app.read()
        precondition(initial.levels == [.N2,.N3])
        let id = initial.queue[0]
        async let a = app.apply(.learn(initial.generation))
        async let b = widget.apply(.learn(initial.generation))
        _ = try await (a,b)
        let (saved, _) = try await StudyStore(directory: folder, vocabulary: url).read()
        precondition(saved.queue == initial.queue && saved.generation == initial.generation+1)
        precondition(saved.learned == [id] && saved.current(in: deck) == deck.index[id]?.phrase)
        let level = deck.index[id]!.level
        _ = try await app.apply(.toggle(level))
        let (filtered, _) = try await widget.read()
        precondition(filtered.levels.count == 1 && !filtered.queue.contains(id))
        _ = try await app.apply(.toggle(level))
        let (resumed, _) = try await widget.read()
        precondition(resumed.current(in: deck) == deck.index[id]?.phrase)
        let (done, _) = try await app.apply(.learn(resumed.generation))
        precondition(done.complete(id) && !done.queue.contains(id))
        let (restored, _) = try await widget.apply(.restore(id))
        precondition(restored.queue.last == id)
        let original = try Data(contentsOf: legacy)
        precondition(original == bytes)
        try Data("bad".utf8).write(to: folder.appendingPathComponent("study-v2.json"))
        do { _ = try await app.read(); fatalError() } catch StudyError.invalidProgress {}
        _ = try await app.apply(.reset)
        do { _ = try await StudyStore(directory: nil, vocabulary: url).read(); fatalError() }
        catch StudyError.groupUnavailable {}

        let stress = folder.appendingPathComponent("stress.json")
        let many = (0..<6500).map { i -> Pair in
            let key = "test\(i)"
            return Pair(id: key, level: .N3,
                        word: Word(id: key, category: "kanji", text: "確認", reading: "かくにん", meaning: "确认"),
                        phrase: Word(id: key+"/p", category: "phrase", text: "確認する", reading: "かくにんする", meaning: "确认"))
        }
        try JSONEncoder().encode(many).write(to: stress)
        let large = StudyStore(directory: folder, vocabulary: stress)
        let start = Date()
        var snapshot = try await large.read().0
        precondition(snapshot.queue.count == many.count)
        let loaded = Date()
        for _ in 0..<40 { snapshot = try await large.apply(.next(snapshot.generation)).0 }
        let elapsed = Date().timeIntervalSince(loaded)
        print("6500 groups, load ms", loaded.timeIntervalSince(start)*1000, "transaction mean ms", elapsed*25)
        precondition(snapshot.queue.count == 6480 && elapsed < 8 && loaded.timeIntervalSince(start) < 3)
        print("Paired study checks passed")
    }
}
