# Flash Learn 0.0.7 汉字读音词库报告

| 统计项目 | N1 | N2 | N3 | 合计 |
|---|---:|---:|---:|---:|
| 原始词汇 | 3070 | 1778 | 1659 | 6507 |
| 排除非汉字 | 312 | 310 | 218 | 840 |
| 重复 | 0 | 0 | 0 | 0 |
| 有效汉字词 | 2751 | 1467 | 1441 | 5659 |
| 有效搭配 | 34 | 69 | 116 | 219 |
| 正式学习组 | 34 | 69 | 116 | 219 |
| 正式卡片 | 68 | 138 | 232 | 438 |
| 待复核 | 2724 | 1399 | 1325 | 5448 |

按字形和读音统计，每组两张卡。默认 N2 和 N3 共 185 组。全部等级合计 219 组，含 7 对同形异读，覆盖 212 种字形。5,659 是有字典依据的候选数，App 只统计已经配好短语的组。待复核与候选有交集，原始数等于排除数、重复数、正式组数和待复核数之和。

## 来源与许可

- 采用 [OpenJLPT 固定快照](https://github.com/evanclan/OpenJLPT/tree/0d1d3410bec90bd4098a7c72de820543cb4f707c/data/json/vocab)，仅读取 n1、n2、n3。等级源于 [Jonathan Waller](https://www.tanos.co.uk/jlpt/) 的 CC BY 社区词表，属于参考分级。调查的 [Yomitan JLPT Vocabulary](https://github.com/stephenmk/yomitan-jlpt-vocab) 同样基于 Waller 并修订字形，因此没有二次合并。
- [JMdict](https://www.edrdg.org/wiki/index.php/JMdict-EDICT_Dictionary_Project) 英语数据取自 [scriptin 3.6.2 快照](https://github.com/scriptin/jmdict-simplified/releases/tag/3.6.2%2B20261215195728)，词典日期 2026-12-15。版权归 Electronic Dictionary Research and Development Group 所有，按 [EDRDG 许可](https://www.edrdg.org/edrdg/licence.html) 使用。OpenJLPT、JMdict 和衍生数据采用 [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)。详见[数据署名](../experiments/ios-lockscreen/data/LICENSE.md)。未复制 Tatoeba 例句。
- 项目方提供把握、負担、促す、補う、著しい、伴う六组示例。其他 213 条搭配及中译由 Codex 编写，按词义、助词、活用、语境和整句读音复读检查。词条保留来源和 AI 复核标记。没有进行母语者独立审校或语料频次排名。

## 生成与核对

在项目根目录运行 `python -X utf8 experiments/ios-lockscreen/data/build.py`。仅需 Python 3.10 以上标准库。首次从公开源下载，后续使用忽略提交的缓存。四个输入都校验 SHA-256。再次生成后执行 `git diff --exit-code -- experiments/ios-lockscreen/data experiments/ios-lockscreen/pairs.json` 可比较交付物。

1. 校验文件与等级，NFC 规范化后按 Unicode 汉字过滤。相同字形和读音只收一次，若跨级优先 N3、N2、N1 中相对基础的等级。本次未发现重复或冲突。[排除清单](../experiments/ios-lockscreen/data/excluded.jsonl) 各列为等级、字形、读音、原因。
2. 按 JMdict 编号、表记、读音对表记的限制、义项对表记和读音的限制、词性交集及非空英文释义逐项匹配。7 条缺编号，南（なん）的指定编号不支持该读音。其余 5,659 条通过结构匹配。其中 5,440 条仍需搭配与中译复核。[待复核清单](../experiments/ios-lockscreen/data/pending.jsonl) 各列为等级、字形、假名、JMdict 编号和原因。None 表示无编号。
3. [搭配源文件](../experiments/ios-lockscreen/data/phrases.txt) 每行依次为原文、假名、中译、短语模板、读音模板、短语中译、英文义项关键词。星号各出现一次，分别替换为同一词的原文及读音。脚本检查目标读音、外围假名与送假名位置、长度、唯一性、适用英文义项关键词。语法自然度、其他汉字读音及中译仍依赖编辑复核，脚本无法证明语义正确。最终提交的模板全部通过，未生成搭配的词统一隔离。
4. [正式数据](../experiments/ios-lockscreen/pairs.json) 保存配对、读音、中译、词性、所选义项、来源和校验状态。稳定组 ID 由 ja、字形和假名构成，短语 ID 追加 /p。潜る（くぐる）配「門を潜る」，潜る（もぐる）配「海に潜る」。同形异读另有認める、汚す、縁、角、退く、退ける。未来改动表记或读音应提供 ID 映射，单纯排序和增补无需改 ID。
5. 新版只读写共享容器中的 study-v2.json。队首为当前组，登记在 phrases 内的组处于短语阶段，切走该等级时暂存，重新选择时恢复。完成状态由两个卡片 ID 的掌握记录共同确定。新增组最迟在下一轮加入。旧 study-v1.json 保留，旧测试词没有可直接映射的正式组。

## V0.0.7 验证记录

- Windows 全量对账通过。6,507 条输入逐条对应正式、待复核和排除三种去向。219 条短语互不重复，438 张卡 ID 唯一。
- [macOS 26 自动化测试](https://github.com/yoshinori-labs/flash-learn/actions/runs/49740000830)通过。覆盖七种等级组合、同形异读、轮次与组内顺序、四种按钮组合、部分掌握重现、恢复、切换后续学、重新读取、两份 Store 并发提交同一版本、损坏进度与共享容器不可用。6,500 组合成数据首次加载 57.2 毫秒，40 次本地事务平均 7.59 毫秒。该值不含系统刷新与锁屏渲染。
- 模拟器通过宿主和扩展编译、宿主安装及启动。未执行模拟器 UI 点击或锁屏截图比对。
- [iPhoneOS ARM64 构建与包校验](https://github.com/yoshinori-labs/flash-learn/actions/runs/49740001204)通过。原 macOS 15 工作流长时间排队，交付使用标准 macOS 26 运行器。
- iPhone 15 尚未验证本版重签、安装、进度恢复、锁屏点击、认证、文字裁切和各入口同步。详见[Windows 覆盖安装和验收](WINDOWS_IOS_DEPLOYMENT.md)。
