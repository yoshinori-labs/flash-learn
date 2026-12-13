import ActivityKit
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
        _ = try await applyStudyAction(.next(generation))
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
        _ = try await applyStudyAction(.learn(generation))
        return .result()
    }
}

private let interactiveKind = "FlashLearnLockscreen"
private let readOnlyKind = "FlashLearnReadOnlyCard"
private let learnControlKind = "FlashLearnLearnControl"
private let nextControlKind = "FlashLearnNextControl"

struct CardEntry: TimelineEntry {
    let date = Date()
    let word: Word?
    var generation = 0
    var readFailed = false
}

struct CardProvider: TimelineProvider {
    func placeholder(in context: Context) -> CardEntry {
        CardEntry(word: Word(id: "preview", category: .kanji, text: "約束", reading: "やくそく", meaning: "约定"))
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
            let (state, words) = try await StudyStore.shared.read()
            return CardEntry(word: state.current(in: words), generation: state.generation)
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
                Text(word.text).font(.system(size: interactive ? 20 : 27, weight: .bold)).widgetAccentable().lineLimit(1)
                Text("\(word.reading) · \(word.meaning)")
                    .font(.system(size: 11)).lineLimit(interactive ? 1 : 2)
                if interactive {
                    HStack(spacing: 10) {
                        Button(intent: LearnWord(generation: entry.generation)) { Text("已学会") }
                        Button(intent: NextWord(generation: entry.generation)) { Text("下一个") }
                    }
                    .buttonStyle(.plain)
                    .font(.caption)
                }
            } else {
                Text(entry.readFailed ? "共享状态无法读取" : "本分类已学完").font(.headline)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .minimumScaleFactor(0.55)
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
        .contentMarginsDisabled()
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
        .contentMarginsDisabled()
    }
}

@available(iOSApplicationExtension 18.0, *)
private struct StudyControlValue: ControlValueProvider {
    var previewValue: Int { 0 }

    func currentValue() async throws -> Int {
        let (state, _) = try await StudyStore.shared.read()
        return state.generation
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
        _ = try await applyStudyAction(.learn(generation))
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
        _ = try await applyStudyAction(.next(generation))
        return .result()
    }
}

struct StudyLiveWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyActivity.self) { context in
            VStack(spacing: 4) {
                Text("FLASH LEARN")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(2)
                    .foregroundStyle(Color(white: 0.84))

                if let word = context.state.word {
                    Text(word.text)
                        .font(.system(size: 30, weight: .bold))
                        .accessibilitySpeechLanguage("ja-JP")
                    Text(word.reading)
                        .font(.system(size: 13))
                        .foregroundStyle(Color(white: 0.88))
                        .accessibilitySpeechLanguage("ja-JP")
                    Text(word.meaning).font(.system(size: 14))

                    HStack(spacing: 8) {
                        Button(intent: LearnFromActivity(generation: context.state.generation)) {
                            actionLabel("已学会", primary: true)
                        }
                        Button(intent: NextFromActivity(generation: context.state.generation)) {
                            actionLabel("下一个", primary: false)
                        }
                    }
                    .buttonStyle(.plain)
                } else {
                    Text("本分类已学完").font(.headline)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .activityBackgroundTint(Color(white: 0.14))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.word?.text ?? "本分类已学完").lineLimit(1)
                }
            } compactLeading: {
                Image(systemName: "book")
            } compactTrailing: {
                Text(context.state.word?.text ?? "完成").lineLimit(1)
            } minimal: {
                Image(systemName: "book")
            }
        }
    }

    private func actionLabel(_ title: LocalizedStringKey, primary: Bool) -> some View {
        Text(title)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(primary ? Color.black : Color.white)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(primary ? Color(white: 0.96) : Color(white: 0.26),
                        in: RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
    }
}

@main
struct FlashLearnWidgetBundle: WidgetBundle {
    var body: some Widget {
        FlashLearnLockscreenWidget()
        ReadOnlyCardWidget()
        StudyLiveWidget()
        if #available(iOSApplicationExtension 18.0, *) {
            LearnControl()
            NextControl()
        }
    }
}
