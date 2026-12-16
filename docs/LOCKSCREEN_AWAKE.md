# Flash Learn 锁屏交互亮屏实验

2026-12-16 · experiment/lockscreen-awake · 基线 V0.0.7（6d759d6）· 目标设备 iPhone 15

## 决定

停止开发可重置的 15 秒亮屏计时器。已核查的公开接口不能可靠实现完整要求。未找到每次唤醒系统锁屏都能执行应用代码的受支持入口，也没有找到为锁屏指定或重新设置空闲期限的接口。即使某个系统版本在触摸后自然延迟熄屏，也无法由此推断应用可以指定 15 秒。

用户报告连续操作约 5 秒后仍会熄屏。这是已有观察，未记录具体 iOS 版本、认证状态、注视感知和亮暗变化时刻。此次实际执行了文档接口检查及基线源码检查，未连接设备，未运行锁屏计时真机测试。没有生成新 IPA 或增加后台行为。未改动 UI、词库、学习逻辑、进度文件或 CI。

## 证据与边界

| 机制 | 公开行为及判断 |
|---|---|
| [ActivityKit](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities) 和 [ActivityState](https://developer.apple.com/documentation/activitykit/activitystate) | 活动有自己的显示和更新生命周期。一次活动可以跨越多次亮灭屏。活动进入 active 不代表一次屏幕唤醒。[staleDate](https://developer.apple.com/documentation/activitykit/activitycontent/staledate) 标识内容过期，不能设置屏幕超时。 |
| [WidgetKit 交互](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities) | Apple 明确规定，设备锁定时按钮和开关要等认证解锁后才执行操作。不能把未认证的触摸当成一次成功的学习动作。 |
| [LiveActivityIntent](https://developer.apple.com/documentation/appintents/liveactivityintent) | 系统可启动宿主进程执行操作。Face ID 解锁后仍停留在锁屏可尝试操作，进程被唤起不代表 App 前台界面取得显示控制权。无操作唤醒时也没有按钮事件。 |
| [UIApplication.isIdleTimerDisabled](https://developer.apple.com/documentation/uikit/uiapplication/isidletimerdisabled) | Apple 定义的是应用的布尔开关，没有按秒指定期限的参数，也没有给后台宿主提供控制系统锁屏的契约。未修改此开关，避免给前台 App 留下常亮副作用。 |
| [ProcessInfo.beginActivity](https://developer.apple.com/documentation/foundation/processinfo/beginactivity(options:reason:)) 和 [idleDisplaySleepDisabled](https://developer.apple.com/documentation/foundation/processinfo/activityoptions/idledisplaysleepdisabled) | Apple 文档两者均标注 iOS 7 起可用。后者表达保持显示器供电的请求。未找到其对系统锁屏生效或重置空闲计时的保证，也没有自带 15 秒到期机制。没有实测该请求在这台手机上会否产生短时影响，不能宣称 iOS 必定忽略它。 |
| [后台执行限制，Apple DTS](https://developer.apple.com/forums/thread/685525) | 宿主可能在后台被挂起，延时任务无法保证在截止时刻执行。用异步等待再调用 endActivity 无法保证准时释放请求。为此占用后台执行时间或让 Intent 长时间不返回也无法解决首次亮屏入口问题。 |

## 可复查的有限实验

在本分支根目录执行 `pwsh -File docs/check-lockscreen-api.ps1`。脚本仅读取 Apple 官方 DocC JSON，在各主题直接列出的 API 名称里搜索唤醒、休眠、空闲、亮度、屏幕、超时和过期相关词。2026-12-16 结果如下。

| 主题 | 直接条目数 | 相关结果 |
|---|---:|---|
| ActivityKit / Activity | 16 / 36 | 未命中 |
| ActivityContent / ActivityState | 4 / 5 | staleDate、相关构造方法、stale |
| WidgetKit | 19 | 未命中 |
| LiveActivityIntent | 无直接成员列表 | 单独核对协议说明 |
| UIApplication | 77 | isIdleTimerDisabled 及两个截图相关项 |
| ProcessInfo / ActivityOptions | 42 / 12 | idleDisplaySleepDisabled、idleSystemSleepDisabled、userInitiatedAllowingIdleSystemSleep |

名称检索仅辅助定位文档，不涵盖所有继承成员，不能证明设备运行时行为。结合上表逐项检查公开语义后，未发现满足全部条件的实现。

基线调用链检查通过。[锁屏按钮](../experiments/ios-lockscreen/Widget/LockscreenWidget.swift#L216)传入卡片版本，[学习存储](../experiments/ios-lockscreen/Widget/StudyState.swift#L89)拒绝过期版本，[实时活动](../experiments/ios-lockscreen/StudyActivity.swift#L19)调用 update 更新内容。刷新请求本身并不能证明学习动作已生效，也不能证明屏幕计时已重置。

## 两种状态的真机基线

如需复核现有现象，直接用已安装版本，不需重签。保持系统设置不变，记录 iOS 版本、低电量模式、注视感知及环境。用另一台设备或外部秒表计时，分别记下变暗和完全熄屏。以屏幕亮起为零点。每项重复三次，记录原始秒数。

| 情况 | 锁图标闭合，未认证 | Face ID 已开锁，未上滑 |
|---|---|---|
| 无操作约 15 秒熄屏 | 未测 | 未测 |
| 第 10 秒点击，约第 25 秒熄屏 | 未测。认证前不应当作有效点击 | 未测。以成功换卡确认操作生效 |
| 每 5～10 秒交替点击，至少 60 秒，末次后约 15 秒熄屏 | 未测。若触发认证，转入右列另起一轮 | 未测。记录每次换卡及最后一次有效点击 |
| 主动按侧键立即熄屏 | 未测 | 未测 |
| 组内顺序、持久化、耗电和温升 | 未测 | 未测 |

若在第 10 秒前熄屏，记录实际时间及未能点击，不能把再次唤醒计入同一轮。不要关闭 Face ID 安全选项。可只用「下一个」先测自然熄屏，「已学会」只对实际想标记的卡使用。完成后核对单词到短语的顺序及活动重启后的进度。短时观察不足以排除长时耗电。

[Apple 注视感知功能说明](https://support.apple.com/guide/iphone/change-face-id-and-attention-settings-iph646624222/ios)指出 iPhone 会在调暗前检查用户是否注视屏幕。它可能影响观察结果，不能设定固定的 15 秒。只有 Apple 新增可用于系统锁屏的唤醒与限时显示控制能力时，才建议重启此开发方向。
