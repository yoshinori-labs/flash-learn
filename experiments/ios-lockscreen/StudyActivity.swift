import ActivityKit
import AppIntents
import WidgetKit

struct StudyActivity: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        let word: Word?
        let generation: Int
    }

    static func content(_ state: StudyState, _ words: [Word]) -> ActivityContent<ContentState> {
        ActivityContent(state: ContentState(word: state.current(in: words), generation: state.generation), staleDate: nil)
    }

    static func refresh(_ state: StudyState, _ words: [Word]) async {
        let content = content(state, words)
        for activity in Activity<Self>.activities {
            guard activity.content.state.generation <= state.generation else { continue }
            await activity.update(content)
        }
    }
}

func applyStudyAction(_ action: StudyAction) async throws -> (StudyState, [Word]) {
    let (state, words) = try await StudyStore.shared.apply(action)
    await StudyActivity.refresh(state, words)
    WidgetCenter.shared.reloadTimelines(ofKind: "FlashLearnReadOnlyCard")
    WidgetCenter.shared.reloadTimelines(ofKind: "FlashLearnLockscreen")
    if #available(iOS 18.0, *) {
        ControlCenter.shared.reloadControls(ofKind: "FlashLearnLearnControl")
        ControlCenter.shared.reloadControls(ofKind: "FlashLearnNextControl")
    }
    return (state, words)
}

struct LearnFromActivity: LiveActivityIntent {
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

struct NextFromActivity: LiveActivityIntent {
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
