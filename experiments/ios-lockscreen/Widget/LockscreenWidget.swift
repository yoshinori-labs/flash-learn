import AppIntents
import SwiftUI
import WidgetKit

struct NextWord: AppIntent {
    static let title: LocalizedStringResource = "下一个"
    static let openAppWhenRun = false

    @Parameter(title: "词卡版本") var generation: Int

    init() {}
    init(generation: Int) { self.generation = generation }

    func perform() async throws -> some IntentResult {
        try await performStudyAction(generation: generation, learned: false)
        return .result()
    }
}

struct LearnWord: AppIntent {
    static let title: LocalizedStringResource = "已学会"
    static let openAppWhenRun = false

    @Parameter(title: "词卡版本") var generation: Int

    init() {}
    init(generation: Int) { self.generation = generation }

    func perform() async throws -> some IntentResult {
        try await performStudyAction(generation: generation, learned: true)
        return .result()
    }
}

private let interactiveKind = "FlashLearnLockscreen"
private let readOnlyKind = "FlashLearnReadOnlyCard"
private let learnControlKind = "FlashLearnLearnControl"
private let nextControlKind = "FlashLearnNextControl"

private func performStudyAction(generation: Int, learned: Bool) async throws {
    try await StudyStore.shared.advance(expectedGeneration: generation, learned: learned)
    // A stale tap does not change state, but can still request a new snapshot.
    WidgetCenter.shared.reloadTimelines(ofKind: readOnlyKind)
    WidgetCenter.shared.reloadTimelines(ofKind: interactiveKind)
    if #available(iOSApplicationExtension 18.0, *) {
        ControlCenter.shared.reloadControls(ofKind: learnControlKind)
        ControlCenter.shared.reloadControls(ofKind: nextControlKind)
    }
}

struct CardEntry: TimelineEntry {
    let date = Date()
    let word: Word?
    var generation = 0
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
            let state = try await StudyStore.shared.read()
            return CardEntry(word: state.current, generation: state.generation)
        } catch {
            return CardEntry(word: nil, readFailed: true)
        }
    }
}

struct CardView: View {
    let entry: CardEntry
    let interactive: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let word = entry.word {
                Text(word.text).font(.headline).widgetAccentable()
                Text("\(word.reading) · \(word.meaning)").font(.caption)
                if interactive {
                    HStack(spacing: 10) {
                        Button(intent: LearnWord(generation: entry.generation)) { Text("已学会") }
                        Button(intent: NextWord(generation: entry.generation)) { Text("下一个") }
                    }
                    .buttonStyle(.plain)
                    .font(.caption)
                }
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

struct FlashLearnLockscreenWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: interactiveKind, provider: CardProvider()) { entry in
            CardView(entry: entry, interactive: true)
        }
        .configurationDisplayName("Flash Learn · 普通交互")
        .description("锁屏查看日语词卡。")
        .supportedFamilies([.accessoryRectangular])
    }
}

struct ReadOnlyCardWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: readOnlyKind, provider: CardProvider()) { entry in
            CardView(entry: entry, interactive: false)
        }
        .configurationDisplayName("Flash Learn · 只读词卡")
        .description("搭配锁屏底部的两个 Flash Learn 控件。")
        .supportedFamilies([.accessoryRectangular])
    }
}

@available(iOSApplicationExtension 18.0, *)
private struct StudyControlValue: ControlValueProvider {
    var previewValue: Int { 0 }

    func currentValue() async throws -> Int {
        try await StudyStore.shared.read().generation
    }
}

@available(iOSApplicationExtension 18.0, *)
struct LearnControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: learnControlKind, provider: StudyControlValue()) { generation in
            ControlWidgetButton(action: LearnFromControl(generation: generation)) {
                Label("已学会", systemImage: "checkmark")
            }
        }
        .displayName("Flash Learn · 已学会")
    }
}

@available(iOSApplicationExtension 18.0, *)
struct NextControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: nextControlKind, provider: StudyControlValue()) { generation in
            ControlWidgetButton(action: NextFromControl(generation: generation)) {
                Label("下一个", systemImage: "arrow.right")
            }
        }
        .displayName("Flash Learn · 下一个")
    }
}

struct LearnFromControl: AppIntent {
    static let title: LocalizedStringResource = "已学会"
    static let authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed
    static let openAppWhenRun = false

    @Parameter(title: "词卡版本") var generation: Int

    init() {}
    init(generation: Int) { self.generation = generation }

    func perform() async throws -> some IntentResult {
        try await performStudyAction(generation: generation, learned: true)
        return .result()
    }
}

struct NextFromControl: AppIntent {
    static let title: LocalizedStringResource = "下一个"
    static let authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed
    static let openAppWhenRun = false

    @Parameter(title: "词卡版本") var generation: Int

    init() {}
    init(generation: Int) { self.generation = generation }

    func perform() async throws -> some IntentResult {
        try await performStudyAction(generation: generation, learned: false)
        return .result()
    }
}

@main
struct FlashLearnWidgetBundle: WidgetBundle {
    var body: some Widget {
        FlashLearnLockscreenWidget()
        ReadOnlyCardWidget()
        if #available(iOSApplicationExtension 18.0, *) {
            LearnControl()
            NextControl()
        }
    }
}
