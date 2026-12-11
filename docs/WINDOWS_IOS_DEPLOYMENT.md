# Flash Learn V0.0.4 · Windows 真机安装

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
