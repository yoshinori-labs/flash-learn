# Flash Learn · Windows 真机安装

## V0.0.7 汉字读音与联想学习

登录 GitHub 后下载 **[FlashLearn-0.0.7-iphoneos-arm64](https://github.com/yoshinori-labs/flash-learn/actions/runs/49740001204/artifacts/16972585426)**，保留至 2027-01-15 07:04 UTC。[真机包构建](https://github.com/yoshinori-labs/flash-learn/actions/runs/49740001204) · [状态测试与模拟器](https://github.com/yoshinori-labs/flash-learn/actions/runs/49740000830) · [词库报告](VOCABULARY_007.md)

提交 `64651ec` 的 iPhoneOS ARM64 包已通过解包校验，宿主与扩展的词库一致，Bundle ID、App Group 声明、实时活动及备用 Controls 的 Intent 元数据检查通过。以下是重签前 IPA 本身的 SHA-256。

```text
c069ea0ba0cace0dcda7ba12fe7d2ac4af0f447f66915e726dc5d22b7f4e370d
```

1. 安装前在旧版结束实时活动，保留原 App。解压下载的外层 ZIP，在解压目录运行下面命令，比较两行哈希。若不一致请停止安装。

```powershell
Get-FileHash .\FlashLearn-0.0.7-iphoneos-arm64.ipa -Algorithm SHA256
Get-Content .\SHA256SUMS.txt
```

2. 用 V0.0.6 已成功的 Windows 签名工具和相同 Apple Account，保留原签名标识、Widget 扩展和 App Group。按原方式连接 iPhone 并覆盖安装。CI 的临时签名无法直接安装。不要卸载旧版或重置进度。出现共享容器错误时先核对签名和扩展。
3. 打开 App 检查 N1、N2、N3 分别为 34、69、116 组。首次默认开启 N2 与 N3。旧 30 条测试记录留在原文件中，没有直接对应的正式组，因此不会计入新进度。
4. 启动锁屏学习。记下「单词 1/2」，点「下一个」，核对「短语 2/2」是否包含该词及读音。结束再启动活动、关闭再打开 App，确认仍是这条短语。在短语点「已学会」，确认只记录短语，组数不减。
5. 在另一组的两张卡都点「已学会」，确认剩余减少一组。恢复其中一张，确认剩余增加一组。切换单级、多级后重启核对选择和进度。下次同签名覆盖安装前停在短语阶段，更新后核对组、阶段和已学会记录。
6. 分别在未认证和 Face ID 认证后检查两个锁屏按钮、长短语缩放和快速双击。记录是否要求解锁、是否打开 App、是否跳卡、宿主与锁屏是否一致。普通 Widget 和 Controls 可单独复测，无需配置即可使用实时活动。

## V0.0.6 一体式锁屏卡片

登录 GitHub 后下载 **[FlashLearn-0.0.6-iphoneos-arm64](https://github.com/yoshinori-labs/flash-learn/actions/runs/49083228475/artifacts/16663106673)**。沿用 V0.0.5 成功安装时的工具、Apple Account 和实际签名身份，保留 Widget 扩展，直接覆盖安装。Bundle ID、扩展 ID、App Group 声明及共享进度文件均沿用。安装前可先记下当前词、分类和一条已学会记录，安装后据此确认迁移结果。若工具更换了最终签名标识，iOS 可能使用新的容器。

macOS 状态回归测试和 ARM64 解包检查已通过。检查覆盖旧卡片在换词后重复点「下一个」或「已学会」、两包的权限声明及 Live Activity Intent 元数据。V0.0.6 真机覆盖安装、实际布局与锁屏点击仍待验证。 [自动化测试](https://github.com/yoshinori-labs/flash-learn/actions/runs/49083228294) · [IPA 构建记录](https://github.com/yoshinori-labs/flash-learn/actions/runs/49083228475)

1. 在 App 确认现有进度，点一次「启动锁屏学习」后锁屏。这个测试只需要 Live Activity。时钟下的普通 Widget 和底部独立 Controls 可作为备用。
2. 在浅色及深色壁纸下检查深灰圆角卡片、三行文字和两个等宽按钮。选择日语短语，检查最长原文和读音是否完整、按钮是否可点。卡片宽度和外侧圆角由 iOS 决定，系统可裁切超过 160 点的内容。 [ActivityKit 布局说明](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities)
3. 先保持锁图标闭合，分别测试按钮是否提示认证。再让 Face ID 完成认证，先不离开锁屏，点「下一个」观察换词，点「已学会」观察是否换词且未打开宿主界面。回到宿主确认只标记了点击所见的词。 [Apple 锁屏交互规则](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities)
4. 快速连点并混合点击同一张词卡的两个按钮。记录从点击到显示下一词的时间，确认旧画面的操作不会误标下一词。最后点「结束锁屏学习」，确认活动消失。

### V0.0.5 独立 Controls 联动排查

用户已在 iPhone 15 确认 V0.0.5 可覆盖安装，Live Activity 会显示词汇，但独立 Controls 未与活动正常联动。代码显示，普通 Control Intent 默认经扩展进程执行，Live Activity 更新由宿主 App 的 ActivityKit API 管理。扩展内调用更新的效果尚未得到验证。另外，Control 和卡片各自缓存状态版本，旧版本的点击会被拒绝以保护进度。仅从「卡片未切换」还无法区分是 Control 未写入、旧快照被拒绝，还是写入后活动未刷新。可点一次独立 Control 后回 App 核对当前词和已学会列表，这能区分写入与显示问题。本版继续保留这条备用路径。 [Intent 进程规则](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities) · [ActivityKit 更新 API](https://developer.apple.com/documentation/activitykit/activity/update(_:))

## V0.0.5 安装与检查

登录 GitHub 后下载 **[FlashLearn-0.0.5-iphoneos-arm64](https://github.com/yoshinori-labs/flash-learn/actions/runs/49080941881/artifacts/16662192119)**。解压外层 ZIP，核对随附的 SHA-256，再把 V0.0.5 IPA 交给原先安装成功的工具，继续使用同一测试账号并保留 Widget 扩展。Artifact 保留 30 天，下方的 Windows 安装步骤仍适用。 [真机编译与解包检查记录](https://github.com/yoshinori-labs/flash-learn/actions/runs/49080941881)

V0.0.5 需要宿主和扩展的最终签名都获准访问同一个 App Group。CI 给两个包写入供重签工具读取的临时 ad-hoc entitlement，仍需设备开发签名和描述文件。AltStore 的开源实现会把描述文件中的组写入包配置，App 会尝试原始组及与它对应的重映射组，最终访问由 iOS 校验。Sideloadly 能否在当前免费账号模式正确保留并配置本包的共享组仍待实测。不要删除 Widget 扩展。 [Apple App Groups](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.application-groups) · [AltStore 重签源码](https://github.com/altstoreio/AltStore/blob/develop/AltStore/Operations/ResignAppOperation.swift)

1. 打开 V0.0.5。「学习」应显示词汇，「分类」可切到日语短语。如果显示「共享容器不可用」，记录签名工具与版本及脱敏错误，检查两个包最终是否获准访问同一个共享组。若宿主可读而 Widget 提示读取失败，重点检查扩展签名。CI 包里的声明只能证明确实提出了权限请求。
2. 在「已学会」确认重置测试进度。回到学习页选择「日语短语」，添加锁屏只读词卡，确认显示同一词汇，再通过右下 Control 跳过、左下 Control 标记已学会。回到 App 查看它是否进入「已学会」，再恢复该词。记录控件的锁图标、认证提示及刷新延迟。
3. 在 App 点「启动锁屏活动」。锁屏比较系统分配的显示面积，用截屏记录最长的短语和读音。分别在闭合锁图标和 Face ID 已认证但仍留在锁屏时测试两按钮。记录动作是否执行、是否跳到宿主、刷新用时和学习状态。结合 Control 触发操作，另测 Live Activity 是否同步。最后从 App 结束活动。
4. 关闭 App 后重新打开并核对已学会列表。可选测试飞行模式和重启后首次解锁前后。观察 Live Activity 的实际停留时长。Apple 的上限是活动最多 8 小时，结束后锁屏最多再保留 4 小时。实验仅使用本地 ActivityKit API。 [ActivityKit 官方限制](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities)

V0.0.4 的三词队列位于扩展私有目录。V0.0.5 使用新的共享文件，从 30 词开始。空队列经验证后才显示「本分类已学完」，缺少权限或记录损坏会显示读取错误。用户已确认 V0.0.4 在 iPhone 15 上宿主可打开、Widget 和两个 Controls 可添加。词汇切换与状态同步还没有真机结果。

## V0.0.4 下载和通用安装流程

适用于 Windows 和运行 iOS 18 或更新版本的 iPhone 15。准备一根可传数据的 USB-C 线、可登录的 GitHub 账号和普通 Apple Account。本流程使用免费工具和个人开发签名。

## 下载真机 IPA

登录 GitHub 后下载 **[FlashLearn-0.0.4-iphoneos-arm64](https://github.com/yoshinori-labs/flash-learn/actions/runs/48732106066/artifacts/16495370708)**。解压外层 ZIP，取出 `FlashLearn-0.0.4-iphoneos-arm64.ipa` 和 `SHA256SUMS.txt`，把 IPA 原样交给签名工具。该 Artifact 保留 30 天。到期后请在工作流中查找更新的构建。 [本次构建记录](https://github.com/yoshinori-labs/flash-learn/actions/runs/48732106066) · [iPhone IPA 工作流](https://github.com/yoshinori-labs/flash-learn/actions/workflows/ios-lockscreen-device.yml)

可在 PowerShell 核对下载的 IPA。输出的 SHA-256 应与 `SHA256SUMS.txt` 第一列一致，字母大小写可忽略。

```powershell
Get-FileHash .\FlashLearn-0.0.4-iphoneos-arm64.ipa -Algorithm SHA256
Get-Content .\SHA256SUMS.txt
```

CI 使用 `iphoneos` SDK 生成 ARM64 真机包，保留现有模拟器工作流。安装前，签名工具须为宿主和嵌套 Widget 扩展都生成与最终 Bundle ID、同一开发团队及目标设备相匹配的开发签名和描述文件。工具可能重新分配 Bundle ID，扩展 ID 仍须以最终宿主 ID 加点号为前缀。两个 Controls 位于同一个 Widget 扩展内，不是两个独立安装包。 [Apple 开发描述文件](https://developer.apple.com/help/account/provisioning-profiles/create-a-development-provisioning-profile/) · [Apple 签名技术说明](https://developer.apple.com/documentation/technotes/tn3125-inside-code-signing-provisioning-profiles)

| 包内检查项 | 预期 |
| --- | --- |
| 宿主 | `Payload/FlashLearnLockscreen.app`，Bundle ID `com.yoshinorilabs.flashlearn.lockscreen` |
| 扩展 | 宿主内 `PlugIns/FlashLearnWidget.appex`，Bundle ID `com.yoshinorilabs.flashlearn.lockscreen.widget`，扩展点 `com.apple.widgetkit-extension` |
| 词卡与操作 | 只读词卡及两个 Control 的 kind 位于扩展二进制，两项 Control App Intent 位于扩展生成的 App Intents 元数据 |
| 签名状态 | 构建未使用个人开发签名。宿主与扩展均无 `embedded.mobileprovision`，iPhone 安装前须重签 |

## 工具选择

| 工具 | 资料确认 | Flash Learn 待测 |
| --- | --- | --- |
| **AltStore Classic，优先** | 提供 Windows AltServer。官方文档明确把应用扩展计入 App ID 配额，免费账号共可注册 10 个 App ID，每个有效约 7 天。应保留扩展并预留宿主和扩展所需的两个 App ID。 [Windows 指南](https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows) · [App ID 配额](https://faq.altstore.io/altstore-classic/app-ids) | 未验证重签后 Widget 和两个 Control 能否注册进锁屏图库，或 App Intent 能否执行。 |
| **Sideloadly，备选** | 官方支持 Windows 和免费 Apple Account，免费签名通常 7 天。它提供移除扩展选项，本实验必须保持该选项关闭。 [官网](https://sideloadly.io/) · [FAQ](https://sideloadly.io/faq/) | 未验证本 IPA 的扩展重签、图库注册和 App Intent。 |

第三方工具会处理 Apple Account 认证。建议使用独立的个人测试账号，只在本地官方工具里自行完成密码和验证码输入。CI 无 Apple 凭据，日志、截图和问题报告也应去掉邮箱、设备标识等个人信息。

## Windows 安装步骤

### 首选 AltStore Classic

1. 按 AltStore 当前 Windows 指南安装其指定的 iTunes 及官方 AltServer。保持 iPhone 解锁，用数据线连接，同意「信任此电脑」。打开 iTunes，让设备出现在列表中，按指南登录并启用 Wi‑Fi 同步。保持 AltServer 运行。 [AltStore Windows 安装指南](https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows)
2. 在 Windows 系统托盘打开 AltServer，选 **Install AltStore**，再选 iPhone。在本机工具中完成测试账号认证。按 iPhone 提示在「设置 → 通用 → VPN 与设备管理」信任你自己的开发者身份。若提示开发者模式，到「设置 → 隐私与安全性 → 开发者模式」开启，重启后按屏幕提示确认。 [Apple 开发者模式说明](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device)
3. 保持 USB 连接。将 IPA 保存到 iPhone「文件」，可用 iCloud Drive 或其他已有的文件传输方式。打开 **AltStore Classic → My Apps → +**，选 IPA。如果出现扩展选择，保留所有扩展。等待安装完成，确认「Flash Learn」可打开。 [AltStore Classic 使用说明](https://faq.altstore.io/altstore-classic/your-altstore)
4. 如提示 App ID 配额不足，到 **My Apps → View App IDs** 查看剩余量，等足够的 ID 到期后再试。续签时继续使用同一账号和安装方式，在到期前通过 **Refresh All** 刷新。 [AltStore App IDs](https://faq.altstore.io/altstore-classic/app-ids)

### 备选 Sideloadly

1. 按 Sideloadly 当前官网要求安装 Windows 版及指定的 Apple 组件。它目前要求 Apple 网页版 iTunes 和 iCloud，和 AltStore 的依赖说明不同。 [Sideloadly 安装说明](https://sideloadly.io/)
2. 用 USB 连接已解锁并信任电脑的 iPhone。打开 Sideloadly，选该设备，把原始 IPA 拖入，使用 Apple ID 签名安装模式。保留所有 PlugIns，使用默认签名选项，保持移除限制和注入选项关闭。在本机完成账号认证。按 iPhone 提示信任自己的签名身份和启用开发者模式。 [Sideloadly FAQ](https://sideloadly.io/faq/)
3. 打开 Flash Learn。若安装报描述文件、签名或 Bundle ID 错误，记录经脱敏的错误及工具版本，确认扩展仍被保留。若工具提示撤销现有证书，先停下来核对该证书是否还用于其他测试应用。

## 逐项记录真机结果

1. **宿主安装**。确认 iPhone 上出现 Flash Learn，点击可以打开。记录 iOS 版本与签名工具版本。
2. **扩展注册**。长按锁屏，选「自定 → 锁定屏幕」。确认时钟下的组件图库出现「Flash Learn · 只读词卡」和「Flash Learn · 普通交互」。确认底部控件图库有两个 Flash Learn Controls。若宿主能打开但图库缺项，先确认 Widget 扩展没有被签名工具剥离，且系统为 iOS 18 或更高。
3. **锁屏行为**。时钟下放只读词卡，底部左侧放「已学会」，右侧放「下一个」。避免 Face ID 看到脸，确认锁图标闭合。依次验证右侧将「約束」切到「準備」，左侧标记「準備」后显示「散歩」。记录认证提示、宿主是否打开、刷新耗时，随后在已认证但仍停留锁屏时对照。测试连点、断网及重启后数据是否保留。 [完整对照测试](IOS_LOCKSCREEN_FEASIBILITY.md)

## 验证状态

| 阶段 | 结果 |
| --- | --- |
| ARM64 真机 IPA、包内结构和 Controls 元数据 | 通过。Xcode 16.4 构建，CI 解包验证了宿主与扩展的 iPhoneOS/ARM64、Bundle ID、扩展点、两个 Control 的 kind、对应 App Intents 元数据和无嵌入描述文件。Artifact 已上传，包含 IPA 和 SHA-256 校验文件。 [构建日志](https://github.com/yoshinori-labs/flash-learn/actions/runs/48732106066/job/149803662496) |
| Windows 重签及 USB 安装 | 未验证。 |
| iPhone 宿主启动、Widget 和 Controls 注册 | 未验证。 |
| 未认证操作、词卡刷新、锁定时保存 | 未验证。 |
