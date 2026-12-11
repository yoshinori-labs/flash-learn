import AppIntents
import SwiftUI
import WidgetKit

struct NextWord: AppIntent {
    static let title: LocalizedStringResource = "下一个"
    static let openAppWhenRun = false

    @Parameter(title: "词汇 ID") var wordID: String

    init() {}
    init(wordID: String) { self.wordID = wordID }

    func perform() async throws -> some IntentResult {
        try await StudyStore.shared.advance(expectedID: wordID, learned: false)
        return .result()
    }
}

struct LearnWord: AppIntent {
    static let title: LocalizedStringResource = "已学会"
    static let openAppWhenRun = false

    @Parameter(title: "词汇 ID") var wordID: String

    init() {}
    init(wordID: String) { self.wordID = wordID }

    func perform() async throws -> some IntentResult {
        try await StudyStore.shared.advance(expectedID: wordID, learned: true)
        return .result()
    }
}

struct CardEntry: TimelineEntry {
    let date = Date()
    let word: Word?
    var readFailed = false
}

struct CardProvider: TimelineProvider {
    func placeholder(in context: Context) -> CardEntry {
        CardEntry(word: Word.deck.first)
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (CardEntry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
        } else {
            Task { completion(await readEntry()) }
        }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<CardEntry>) -> Void) {
        // WidgetKit requests a fresh timeline after a widget button intent returns.
        Task {
            let entry = await readEntry()
            let policy: TimelineReloadPolicy = entry.readFailed ? .after(Date().addingTimeInterval(300)) : .never
            completion(Timeline(entries: [entry], policy: policy))
        }
    }

    private func readEntry() async -> CardEntry {
        do {
            return CardEntry(word: try await StudyStore.shared.read().current)
        } catch {
            return CardEntry(word: nil, readFailed: true)
        }
    }
}

struct CardView: View {
    let entry: CardEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let word = entry.word {
                Text(word.text).font(.headline).widgetAccentable()
                Text("\(word.reading) · \(word.meaning)").font(.caption)
                HStack(spacing: 10) {
                    Button(intent: LearnWord(wordID: word.id)) { Text("已学会") }
                    Button(intent: NextWord(wordID: word.id)) { Text("下一个") }
                }
                .buttonStyle(.plain)
                .font(.caption)
            } else {
                Text(entry.readFailed ? "暂时无法读取" : "三词已学完").font(.headline)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .containerBackground(.clear, for: .widget)
    }
}

@main
struct FlashLearnLockscreenWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "FlashLearnLockscreen", provider: CardProvider()) { entry in
            CardView(entry: entry)
        }
        .configurationDisplayName("Flash Learn")
        .description("锁屏查看日语词卡。")
        .supportedFamilies([.accessoryRectangular])
    }
}
