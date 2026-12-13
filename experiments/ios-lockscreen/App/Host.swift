import ActivityKit
import SwiftUI

@main
struct FlashLearnLockscreenApp: App {
    var body: some Scene { WindowGroup { StudyHome() } }
}

struct StudyHome: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var state: StudyState?
    @State private var words: [Word] = []
    @State private var error: String?
    @State private var busy = false
    @State private var showAnswer = false
    @State private var confirmReset = false

    var body: some View {
        TabView {
            NavigationStack {
                VStack(spacing: 18) {
                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                    if let state {
                        Text(state.category.title).foregroundStyle(.secondary)
                        Spacer()
                        if let word = state.current(in: words) {
                            Text(word.text).font(.largeTitle.bold()).multilineTextAlignment(.center)
                            Button(showAnswer ? "隐藏读音和释义" : "查看读音和释义") { showAnswer.toggle() }
                            if showAnswer { Text(word.reading); Text(word.meaning) }
                            Spacer()
                            HStack {
                                Button("已学会") { perform(.learn(state.generation)) }.buttonStyle(.borderedProminent)
                                Button("下一个") { perform(.next(state.generation)) }.buttonStyle(.bordered)
                            }.controlSize(.large)
                        } else {
                            Text("本分类已学完").font(.title2.bold())
                            Spacer()
                        }
                    } else {
                        Spacer()
                        Button("重新读取共享状态") { perform(nil) }
                        Spacer()
                    }
                    HStack {
                        Button("启动锁屏活动") { activity(start: true) }.disabled(state == nil)
                        Button("结束锁屏活动") { activity(start: false) }
                    }.font(.footnote)
                }
                .padding()
                .navigationTitle("Flash Learn")
                .navigationBarTitleDisplayMode(.inline)
            }.tabItem { Label("学习", systemImage: "book") }

            NavigationStack {
                List(Category.allCases) { category in
                    Button {
                        perform(.category(category))
                    } label: {
                        HStack {
                            Text(category.title)
                            if state?.category == category { Spacer(); Image(systemName: "checkmark") }
                        }
                    }.disabled(state == nil)
                }.navigationTitle("分类")
            }.tabItem { Label("分类", systemImage: "list.bullet") }

            NavigationStack {
                List {
                    if let state {
                        ForEach(words.filter { state.learned.contains($0.id) }) { word in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(word.text).font(.headline)
                                Text("\(word.reading) · \(word.meaning)")
                                Button("恢复待学习") { perform(.restore(word.id)) }
                            }
                        }
                        if state.learned.isEmpty { Text("还没有已学会的词汇。") }
                    }
                    Button("重置测试进度", role: .destructive) { confirmReset = true }
                    if let error { Text(error).foregroundStyle(.red) }
                }.navigationTitle("已学会")
            }.tabItem { Label("已学会", systemImage: "checkmark.circle") }
        }
        .tint(.primary)
        .disabled(busy)
        .task { perform(nil) }
        .onChange(of: scenePhase) { _, phase in if phase == .active { perform(nil) } }
        .confirmationDialog("清除原生测试进度？", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("重置测试进度", role: .destructive) { perform(.reset) }
        }
    }

    private func perform(_ action: StudyAction?) {
        guard !busy else { return }
        busy = true
        Task { @MainActor in
            defer { busy = false }
            do {
                if let action {
                    (state, words) = try await applyStudyAction(action)
                    showAnswer = false
                } else {
                    let (snapshot, vocabulary) = try await StudyStore.shared.read()
                    state = snapshot
                    words = vocabulary
                    await StudyActivity.refresh(snapshot, vocabulary)
                }
                error = nil
            } catch {
                state = nil
                self.error = error.localizedDescription
            }
        }
    }

    private func activity(start: Bool) {
        guard !busy else { return }
        busy = true
        Task { @MainActor in
            defer { busy = false }
            do {
                if start {
                    guard ActivityAuthorizationInfo().areActivitiesEnabled else {
                        error = "请在系统设置允许实时活动。"
                        return
                    }
                    let (snapshot, vocabulary) = try await StudyStore.shared.read()
                    if Activity<StudyActivity>.activities.isEmpty {
                        _ = try Activity.request(attributes: StudyActivity(),
                                                 content: StudyActivity.content(snapshot, vocabulary), pushType: nil)
                    } else {
                        await StudyActivity.refresh(snapshot, vocabulary)
                    }
                } else {
                    for activity in Activity<StudyActivity>.activities {
                        await activity.end(nil, dismissalPolicy: .immediate)
                    }
                }
                error = nil
            } catch { self.error = error.localizedDescription }
        }
    }
}
