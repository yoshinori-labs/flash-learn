# Flash Learn V0.0.3 锁屏技术可行性

## 结论

iPhone 锁屏可以显示日语原文、读音和中文释义，用户查看时无需打开 App。普通锁屏 Widget 和 Live Activities 的按钮在设备仍锁定且未认证时不会执行。认证后的锁屏界面能否直接操作、是否留在锁屏界面，以及刷新速度，都需要真机验证。

如果「保持未解锁也能完成两项操作」是硬要求，普通 Widget 和 Live Activity 均不满足。iOS 18 的独立锁屏 Controls 值得单独验证。Apple 支持为这类控件配置认证策略，但控件占用锁屏底部的独立位置，词卡与两个操作无法合并成同一个矩形小组件。每次亮屏自动换词也缺少公开、可靠的触发机制。

## 官方能力与限制

| 问题 | 官方支持或限制 | 需要真机验证 |
| --- | --- | --- |
| 锁屏显示原文、读音、释义 | WidgetKit 的 `.accessoryRectangular` 可放在 iPhone 锁屏，支持多行内容。iOS 16 起可添加锁屏小组件，本原型的交互 API 要求 iOS 17。 [矩形组件](https://developer.apple.com/documentation/widgetkit/widgetfamily/accessoryrectangular) · [Apple WWDC 示例说明](https://developer.apple.com/videos/play/wwdc2022/10050/) | 三项内容及两个按钮在实际尺寸下的可读性、截断和点击区域。 |
| 显示「已学会」「下一个」 | iOS 17 起 WidgetKit 和 Live Activities 支持 SwiftUI 的 Intent 按钮，可执行操作而无需启动宿主 App。 [Apple 交互文档](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities) | 矩形卡在系统实际的锁屏渲染中是否同时保留两个独立点击区域。 |
| 点击是否需要解锁 | Apple 明确规定普通 Widget 和 Live Activity 在设备锁定时不会执行按钮或切换操作，须先认证并解锁。App Intent 默认的 `.alwaysAllowed` 是 Intent 级策略，普通 Widget 仍受其系统入口限制。 [WidgetKit 交互规则](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities) · [Intent 认证策略](https://developer.apple.com/documentation/appintents/appintent/authenticationpolicy) | 分别测试闭合锁图标和 Face ID 认证后仍停留在锁屏的状态。记录系统是忽略、提示认证、直接执行还是进入 App。 |
| 点击后立即换词 | WidgetKit 保证在按钮 Intent 返回后重载时间线。Apple 也指出界面刷新可能有延迟，未给出即时渲染的保证。 [交互与重载](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities) | 计时，确认点击一次只消费一次状态，以及连续点击时屏幕和本地状态是否一致。 |
| 每次亮屏自动换词 | WidgetKit 由系统渲染和调度，扩展即使可见也不会一直运行。时间线建议至少约五分钟间隔。Background Tasks 最早开始时间无准点保证。Apple 的 Shortcuts 官方触发器列表没有通用的「亮屏」或「解锁」事件。部分自动化可在锁定时运行，仍需要它们各自的触发条件。 [WidgetKit 调度](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date) · [后台任务](https://developer.apple.com/documentation/backgroundtasks/bgtaskrequest/earliestbegindate) · [快捷指令触发器](https://support.apple.com/guide/shortcuts/setting-triggers-apde31e9638b/ios) · [锁定时运行自动化](https://support.apple.com/guide/shortcuts/add-automations-apdfbdbd7123/ios) | 可观察重复亮屏的表现，观察结果无法作为未来系统版本的刷新承诺。 |
| 长期显示 | 矩形组件可留在用户选定的锁屏布局中。锁屏布局可随用户选择或专注模式切换。Live Activity 最长活动 8 小时，结束后最多再留 4 小时，无法长驻。 [锁屏自定义](https://support.apple.com/guide/iphone/create-a-custom-lock-screen-iph4d0e6c351/ios) · [ActivityKit 生命周期](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities) | 观察过夜、切换锁屏布局、常亮显示及重启首次解锁前后的显示。 |
| 独立锁屏 Controls | iOS 18 起，系统支持把独立 Control 放到锁屏。可分别配置 `ControlWidgetButton` 和 Intent 认证策略。可尝试将两项操作各做一个 Control，并请求词卡时间线刷新。 [创建 Controls](https://developer.apple.com/documentation/widgetkit/creating-controls-to-perform-actions-across-the-system) · [Controls 认证](https://developer.apple.com/documentation/widgetkit/adding-refinements-and-configuration-to-controls) | 此路径尚未编写。需测未认证点击能否执行、扩展能否读写状态、能否刷新另一块词卡，以及占用底部两个控件位置是否可接受。 |

## 最小原型

工程位于 [experiments/ios-lockscreen](../experiments/ios-lockscreen)，包含一个 SwiftUI 宿主和一个 WidgetKit 扩展。宿主仅提示如何添加组件。扩展使用 V0.0.2 中已有的「約束」「準備」「散歩」及原有 ID，按固定顺序轮转。「下一个」把当前词移到末尾，「已学会」从待学队列移除当前词，学完后显示完成提示。Intent 使用画面中的词 ID 防止对同一旧卡片的重复操作误消费下一词。

时间线和两个 Intent 均在扩展中，状态原子写入该扩展自己的 Application Support 目录。宿主无需共享容器，工程无需 App Groups、推送或自定义权限。原型对 PWA 的 IndexedDB 没有访问路径。Live Activities、Controls 和 Shortcuts 均仅作路线调查。

代码及报告放在 `experiment/ios-lockscreen` 分支。已核对远端 `main` 和 `v0.0.2` 仍指向 `306b2b7`，正式站返回 HTTP 200。 [V0.0.2 正式站](https://yoshinori-labs.github.io/flash-learn/)

## 构建、签名与成本

- **Windows + Codex** 可编写 Swift、准备工程和 CI、阅读 Apple 文档、核查结果。本机无 `xcodebuild` 和 iOS SDK。iOS 编译与模拟器通过 macOS 上的 Xcode 工具链进行，Mac 可以是 CI 托管机器。 [Xcode 系统要求](https://developer.apple.com/xcode/system-requirements)
- **GitHub Actions** 的实验工作流仅由实验分支触发，使用标准 macOS runner，编译 iOS Simulator 构建、验证扩展嵌入、跑状态检查并尝试安装启动宿主。公开仓库使用标准托管 runner 无费用。本流程没有设备签名、Apple 凭据或部署步骤。 [GitHub Actions 计费](https://docs.github.com/en/actions/concepts/billing-and-usage)
- **最低成本真机方式** 是借用已有的 Mac，在兼容版本的 Xcode 中登录普通 Apple Account，选 Personal Team，为宿主和扩展选择同一个 Team，并使用唯一的 bundle ID，扩展 ID 以宿主 ID 加点号为前缀。将自己的 iPhone 连接 Mac，按系统提示启用开发者模式后由 Xcode 自动签名和安装。免费个人部署的 provisioning profile 有七天有效期限。这条路线的签名和安装仍需实测。TestFlight 或 App Store 分发需要 Apple Developer Program 会员。本阶段没有购买服务或账号。 [Apple 账号与 Personal Team](https://developer.apple.com/help/account/basics/about-your-developer-account) · [真机运行步骤](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices)

## 验证记录

| 阶段 | 结果 |
| --- | --- |
| 代码 | 已编写独立 Xcode 工程、锁屏矩形组件、两个 App Intent、本地状态存储和状态检查。 |
| Windows 本地 iOS 编译 | 未运行，本机缺少 macOS/Xcode 和 iOS SDK。 |
| GitHub Actions 编译和状态检查 | 通过。macOS 状态检查覆盖跳过、重复旧操作、已学会、重新读取与完成态。iOS Simulator 构建生成了宿主 App 和内嵌 Widget。 [CI 记录](https://github.com/yoshinori-labs/flash-learn/actions/runs/48720494558) |
| iPhone Simulator | 宿主安装并启动通过。未验证锁屏组件的渲染、按钮、Intent 调用或刷新。 [模拟器检查记录](https://github.com/yoshinori-labs/flash-learn/actions/runs/48720494558/job/149765438928) |
| iPhone 真机 | 未测试。认证、显示、按钮、刷新与重启后表现均待验证。 |

## 下一步

1. 在 Xcode 打开 `experiments/ios-lockscreen/FlashLearnLockscreen.xcodeproj`，选择 `FlashLearnLockscreen` 方案并安装到 iOS 17 或更新版本的 iPhone。启动宿主一次，再长按锁屏，在「自定」里添加 Flash Learn 矩形组件。
2. 让锁图标保持闭合，例如测试时让 Face ID 摄像头看不到脸，分别点两个按钮并记录结果。随后让 Face ID 完成认证，留在锁屏且先别上滑，再重复操作。记录有无启动宿主、认证提示和各次换词耗时。
3. 首词点「下一个」应出现「準備」，随后点「已学会」应出现「散歩」。断网重启并首次解锁后，连续点「下一个」，检查是否只在「散歩」和「約束」之间轮转。记录机型和 iOS 版本，并观察反复亮屏是否保持同一词。
4. 若未认证操作不可少，在 iOS 18 或更新设备上单独试两个 Controls，再决定是否值得继续。若只需锁屏看词，优先验证矩形词卡的可读性。
