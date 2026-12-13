# Flash Learn 锁屏技术可行性

## V0.0.5 · 原生学习、共享状态与实时活动

用户已在 iPhone 15 验证 V0.0.4 可经 Windows 重签安装，宿主可启动，Widget 与两个 Controls 可添加。实际换词、学习状态同步还未验证。旧组件的「三词已学完」来自已成功解码的空测试队列。无法从该画面判断是哪次操作消耗了队列。

V0.0.5 的宿主、Widget 和 Controls 读写同一 App Group 文件。进度更新加跨进程文件锁，并原子保存。PWA 继续使用原有 IndexedDB。Live Activity 提供和当前词卡一致的三个文字字段及两项操作，使用本地更新。Apple 明确规定普通 Widget 和 Live Activity 内嵌按钮在设备仍锁定且未认证时不会执行。独立 Controls 有单独的认证策略。 [Apple 锁屏交互规则](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities)

macOS 自动化已验证分类、跳过、标记已学会、恢复、完成、重置、两个存储实例的并发重复操作，以及缺少容器和损坏记录均返回错误。CI 已完成 iPhoneOS ARM64 编译，解包检查宿主与扩展的组权限声明、30 词资源和 App Intents 元数据。新版的重签、跨进程实际授权、显示空间、按钮与刷新仍待 iPhone 实测。测试顺序及记录项见 [Windows 真机安装说明](WINDOWS_IOS_DEPLOYMENT.md)。 [状态测试](https://github.com/yoshinori-labs/flash-learn/actions/runs/49080941748) · [真机打包检查](https://github.com/yoshinori-labs/flash-learn/actions/runs/49080941881)

## V0.0.4 · 独立锁屏 Controls

本版在同一 Widget 扩展内提供「Flash Learn · 只读词卡」及两个 iOS 18+ Control。只读词卡显示日语原文、读音和中文释义。用户在锁屏编辑器把「已学会」放在左下、「下一个」放在右下，iOS 决定实际样式和位置。普通交互词卡仍在组件图库，可在同一设备对照测试。四个入口共用同一份本地学习状态，继续使用「約束」「準備」「散歩」。

| 验证项 | 官方依据与原型行为 | 真机待验证 |
| --- | --- | --- |
| 未认证执行 | 两个 Control 的 App Intent 显式使用 `.alwaysAllowed`。Apple 允许这一 Intent 策略在设备锁定时运行，也支持为独立 Controls 选择认证策略。普通 Widget 的内嵌按钮仍适用下文的认证限制。 [App Intent 认证策略](https://developer.apple.com/documentation/appintents/appintent/authenticationpolicy) · [Control 认证](https://developer.apple.com/documentation/widgetkit/adding-refinements-and-configuration-to-controls) | 锁图标闭合且 Face ID 未认证时分别点两个按钮，观察是否执行、提示认证或被忽略。 |
| 宿主是否打开 | 使用普通 App Intent，`openAppWhenRun = false`，代码只编入 Widget 扩展。没有跳转 Intent 或打开 URL 的逻辑。 [创建 Controls](https://developer.apple.com/documentation/widgetkit/creating-controls-to-perform-actions-across-the-system) | 拔线并结束宿主后，从锁屏点两项操作，观察是否跳转到宿主。 |
| 词卡刷新 | Intent 等原子写入结束后，通过 `WidgetCenter` 请求刷新只读和普通词卡，同时请求两个控件重新读取状态。系统负责调度，词卡与按钮的画面可能先后更新。 [WidgetCenter](https://developer.apple.com/documentation/widgetkit/widgetcenter) · [刷新机制](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date) | 录像记录点击至词卡变化的时间。记录控件与词卡不同步时，下一次点击实际修改了哪个词。 |
| 锁定时存储 | 使用扩展自己的 Application Support 目录，原子写 JSON，沿用系统默认文件保护。Apple 说明默认保护下，重启后首次解锁前文件不可访问，首次解锁再锁定后原则上可以访问。 [iOS 文件保护](https://developer.apple.com/documentation/uikit/encrypting-your-app-s-files) | 分别验证重启首次解锁前、首次解锁后再锁定两种情况，以及断网后的保存与重读。 |
| 连续操作 | 词卡和两个 Control 的操作带上各自快照中的状态版本。扩展内的 actor 串行写入，同一版本最多消费一次。系统若先刷新控件而词卡还停在旧画面，新快照仍可能操作下一词。多个进程调度与实际点击频率需要设备观察。 | 快速连点同一个按钮、左右交替点击，再按每次词卡刷新后的节奏逐个点，对比三种结果。 |
| 额外权限 | 工程未申请 App Groups、推送、自定义权限，也未修改 iOS 数据保护设置。真机开发签名和开发者模式仍按系统要求。用户需手工添加词卡及控件。 [Apple 锁屏访问设置](https://support.apple.com/guide/iphone/turn-on-lock-screen-features-iph9a2a69136/ios) | 记录具体系统设置、锁屏配置和任何系统提示。 |

### V0.0.4 验证记录

| 阶段 | 结果 |
| --- | --- |
| 理论依据 | Apple 文档支持独立锁屏 Control 和可在锁定时运行的 Intent 策略。实际锁屏调用、文件访问与词卡联动待测。 |
| 代码 | 已编写只读词卡、两个 Controls、保留的普通交互词卡，以及共享状态与旧状态读取的自动化检查。 |
| 编译与自动化 | 通过。macOS 检查覆盖 V0.0.3 状态读取、并发重复操作、旧快照、保存后重读与完成态。Xcode 已成功编译宿主和包含两个 Controls 的扩展。 [CI 记录](https://github.com/yoshinori-labs/flash-learn/actions/runs/48722417969) |
| 模拟器 | iPhone Simulator 安装并启动宿主通过。未验证锁屏图库、控件点击或词卡渲染。 [模拟器记录](https://github.com/yoshinori-labs/flash-learn/actions/runs/48722417969/job/149771807780) |
| iPhone 真机 | 未运行。 |

### Xcode 真机安装与验证

只有 Windows 时，可使用 [Windows 真机安装说明及 IPA](WINDOWS_IOS_DEPLOYMENT.md)。iPhoneOS ARM64 包已通过 CI 解包检查，第三方工具重签和真机安装待验证。

1. 在可借用的 Mac 上克隆 [Flash Learn](https://github.com/yoshinori-labs/flash-learn)，切换到 `experiment/ios-lockscreen`，用兼容手机系统的 Xcode 打开 `experiments/ios-lockscreen/FlashLearnLockscreen.xcodeproj`。测试 Controls 需要 iOS 18 或更高。
2. 在 Xcode 的 Accounts 登录个人 Apple Account。分别在 `FlashLearnLockscreen` 和 `FlashLearnWidget` 的 Signing & Capabilities 启用 Automatically manage signing，选同一个 Personal Team。若 bundle ID 被占用，改宿主 ID 为唯一值，并让扩展 ID 以宿主 ID 加点号为前缀。
3. 用数据线连接已解锁的 iPhone，按系统提示信任电脑。如提示启用开发者模式，从「设置 → 隐私与安全性 → 开发者模式」启用并按指引重启。Xcode 选择 `FlashLearnLockscreen` 方案及该 iPhone，运行并打开宿主一次。安装测试可先用免费 Personal Team，其个人部署描述文件有七天期限。 [Apple 真机运行](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices) · [Personal Team](https://developer.apple.com/help/account/basics/about-your-developer-account)
4. 停止 Xcode 调试。长按锁屏，选「自定 → 锁定屏幕」。在时钟下添加「Flash Learn · 只读词卡」，把下方左槽改为「Flash Learn · 已学会」，右槽改为「Flash Learn · 下一个」，保存布局。要对照时可另建一个锁屏布局，添加「Flash Learn · 普通交互」。两套组件共享同一学习状态。 [Apple 锁屏编辑说明](https://support.apple.com/guide/iphone/create-a-custom-lock-screen-iph4d0e6c351/ios)
5. 从新安装的初始状态开始，先避免摄像头看到脸，确认锁图标闭合。单点右下，应尝试从「約束」切到「準備」。单点左下，应尝试标记「準備」并显示「散歩」。记录哪些动作实际执行、锁图标、认证提示、宿主是否出现及刷新耗时。再让 Face ID 认证但不离开锁屏，重复测试并对照普通 Widget。
6. 飞行模式下快速交替点击及等待刷新后逐次点击，记录多消费、被忽略或时延。重启后，首次解锁前先观察，解锁一次后再锁定，确认已学习的「準備」是否保持移除。若需要干净状态，使用独立测试安装或重新安装实验 App。

## V0.0.3 · 普通 Widget 调查和结果

### 结论

iPhone 锁屏可以显示日语原文、读音和中文释义，用户查看时无需打开 App。普通锁屏 Widget 和 Live Activities 的按钮在设备仍锁定且未认证时不会执行。认证后的锁屏界面能否直接操作、是否留在锁屏界面，以及刷新速度，都需要真机验证。

如果「保持未解锁也能完成两项操作」是硬要求，普通 Widget 和 Live Activity 均不满足。iOS 18 的独立锁屏 Controls 在 V0.0.4 单独验证。每次亮屏自动换词仍缺少公开、可靠的触发机制。

### 官方能力与限制

| 问题 | 官方支持或限制 | 需要真机验证 |
| --- | --- | --- |
| 锁屏显示原文、读音、释义 | WidgetKit 的 `.accessoryRectangular` 可放在 iPhone 锁屏，支持多行内容。iOS 16 起可添加锁屏小组件，本原型的交互 API 要求 iOS 17。 [矩形组件](https://developer.apple.com/documentation/widgetkit/widgetfamily/accessoryrectangular) · [Apple WWDC 示例说明](https://developer.apple.com/videos/play/wwdc2022/10050/) | 三项内容及两个按钮在实际尺寸下的可读性、截断和点击区域。 |
| 显示「已学会」「下一个」 | iOS 17 起 WidgetKit 和 Live Activities 支持 SwiftUI 的 Intent 按钮，可执行操作而无需启动宿主 App。 [Apple 交互文档](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities) | 矩形卡在系统实际的锁屏渲染中是否同时保留两个独立点击区域。 |
| 点击是否需要解锁 | Apple 明确规定普通 Widget 和 Live Activity 在设备锁定时不会执行按钮或切换操作，须先认证并解锁。App Intent 默认的 `.alwaysAllowed` 是 Intent 级策略，普通 Widget 仍受其系统入口限制。 [WidgetKit 交互规则](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities) · [Intent 认证策略](https://developer.apple.com/documentation/appintents/appintent/authenticationpolicy) | 分别测试闭合锁图标和 Face ID 认证后仍停留在锁屏的状态。记录系统是忽略、提示认证、直接执行还是进入 App。 |
| 点击后立即换词 | WidgetKit 保证在按钮 Intent 返回后重载时间线。Apple 也指出界面刷新可能有延迟，未给出即时渲染的保证。 [交互与重载](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities) | 计时，确认点击一次只消费一次状态，以及连续点击时屏幕和本地状态是否一致。 |
| 每次亮屏自动换词 | WidgetKit 由系统渲染和调度，扩展即使可见也不会一直运行。时间线建议至少约五分钟间隔。Background Tasks 最早开始时间无准点保证。Apple 的 Shortcuts 官方触发器列表没有通用的「亮屏」或「解锁」事件。部分自动化可在锁定时运行，仍需要它们各自的触发条件。 [WidgetKit 调度](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date) · [后台任务](https://developer.apple.com/documentation/backgroundtasks/bgtaskrequest/earliestbegindate) · [快捷指令触发器](https://support.apple.com/guide/shortcuts/setting-triggers-apde31e9638b/ios) · [锁定时运行自动化](https://support.apple.com/guide/shortcuts/add-automations-apdfbdbd7123/ios) | 可观察重复亮屏的表现，观察结果无法作为未来系统版本的刷新承诺。 |
| 长期显示 | 矩形组件可留在用户选定的锁屏布局中。锁屏布局可随用户选择或专注模式切换。Live Activity 最长活动 8 小时，结束后最多再留 4 小时，无法长驻。 [锁屏自定义](https://support.apple.com/guide/iphone/create-a-custom-lock-screen-iph4d0e6c351/ios) · [ActivityKit 生命周期](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities) | 观察过夜、切换锁屏布局、常亮显示及重启首次解锁前后的显示。 |
| 独立锁屏 Controls | iOS 18 起，系统支持把独立 Control 放到锁屏。可分别配置 `ControlWidgetButton` 和 Intent 认证策略。 [创建 Controls](https://developer.apple.com/documentation/widgetkit/creating-controls-to-perform-actions-across-the-system) · [Controls 认证](https://developer.apple.com/documentation/widgetkit/adding-refinements-and-configuration-to-controls) | V0.0.3 只做路线调查，原型和待测项见 V0.0.4。 |

### 最小原型

工程位于 [experiments/ios-lockscreen](../experiments/ios-lockscreen)，包含一个 SwiftUI 宿主和一个 WidgetKit 扩展。宿主仅提示如何添加组件。扩展使用 V0.0.2 中已有的「約束」「準備」「散歩」及原有 ID，按固定顺序轮转。「下一个」把当前词移到末尾，「已学会」从待学队列移除当前词，学完后显示完成提示。Intent 使用画面中的词 ID 防止对同一旧卡片的重复操作误消费下一词。

时间线和两个 Intent 均在扩展中，状态原子写入该扩展自己的 Application Support 目录。宿主无需共享容器，工程无需 App Groups、推送或自定义权限。原型对 PWA 的 IndexedDB 没有访问路径。Live Activities、Controls 和 Shortcuts 均仅作路线调查。

代码及报告放在 `experiment/ios-lockscreen` 分支。已核对远端 `main` 和 `v0.0.2` 仍指向 `306b2b7`，正式站返回 HTTP 200。 [V0.0.2 正式站](https://yoshinori-labs.github.io/flash-learn/)

### 构建、签名与成本

- **Windows + Codex** 可编写 Swift、准备工程和 CI、阅读 Apple 文档、核查结果。本机无 `xcodebuild` 和 iOS SDK。iOS 编译与模拟器通过 macOS 上的 Xcode 工具链进行，Mac 可以是 CI 托管机器。 [Xcode 系统要求](https://developer.apple.com/xcode/system-requirements)
- **GitHub Actions** 的实验工作流仅由实验分支触发，使用标准 macOS runner，编译 iOS Simulator 构建、验证扩展嵌入、跑状态检查并尝试安装启动宿主。公开仓库使用标准托管 runner 无费用。本流程没有设备签名、Apple 凭据或部署步骤。 [GitHub Actions 计费](https://docs.github.com/en/actions/concepts/billing-and-usage)
- **最低成本真机方式** 是借用已有的 Mac，在兼容版本的 Xcode 中登录普通 Apple Account，选 Personal Team，为宿主和扩展选择同一个 Team，并使用唯一的 bundle ID，扩展 ID 以宿主 ID 加点号为前缀。将自己的 iPhone 连接 Mac，按系统提示启用开发者模式后由 Xcode 自动签名和安装。免费个人部署的 provisioning profile 有七天有效期限。这条路线的签名和安装仍需实测。TestFlight 或 App Store 分发需要 Apple Developer Program 会员。本阶段没有购买服务或账号。 [Apple 账号与 Personal Team](https://developer.apple.com/help/account/basics/about-your-developer-account) · [真机运行步骤](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices)

### 验证记录

| 阶段 | 结果 |
| --- | --- |
| 代码 | 已编写独立 Xcode 工程、锁屏矩形组件、两个 App Intent、本地状态存储和状态检查。 |
| Windows 本地 iOS 编译 | 未运行，本机缺少 macOS/Xcode 和 iOS SDK。 |
| GitHub Actions 编译和状态检查 | 通过。macOS 状态检查覆盖跳过、重复旧操作、已学会、重新读取与完成态。iOS Simulator 构建生成了宿主 App 和内嵌 Widget。 [CI 记录](https://github.com/yoshinori-labs/flash-learn/actions/runs/48720494558) |
| iPhone Simulator | 宿主安装并启动通过。未验证锁屏组件的渲染、按钮、Intent 调用或刷新。 [模拟器检查记录](https://github.com/yoshinori-labs/flash-learn/actions/runs/48720494558/job/149765438928) |
| iPhone 真机 | 未测试。认证、显示、按钮、刷新与重启后表现均待验证。 |

### 普通 Widget 对照步骤

1. 在 Xcode 打开 `experiments/ios-lockscreen/FlashLearnLockscreen.xcodeproj`，选择 `FlashLearnLockscreen` 方案并安装到 iOS 17 或更新版本的 iPhone。启动宿主一次，再长按锁屏，在「自定」里添加 Flash Learn 矩形组件。
2. 让锁图标保持闭合，例如测试时让 Face ID 摄像头看不到脸，分别点两个按钮并记录结果。随后让 Face ID 完成认证，留在锁屏且先别上滑，再重复操作。记录有无启动宿主、认证提示和各次换词耗时。
3. 首词点「下一个」应出现「準備」，随后点「已学会」应出现「散歩」。断网重启并首次解锁后，连续点「下一个」，检查是否只在「散歩」和「約束」之间轮转。记录机型和 iOS 版本，并观察反复亮屏是否保持同一词。
4. 若未认证操作不可少，在 iOS 18 或更新设备上单独试两个 Controls，再决定是否值得继续。若只需锁屏看词，优先验证矩形词卡的可读性。
