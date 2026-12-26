# 验证记录与测试说明

验证日期：2026-12-26  
环境：macOS 27.0.1、Xcode 27.0（Build 27A266a）、Swift 6.4 工具链（Swift 5 语言模式）、iPhone 17 模拟器（iOS 27.0）、XcodeGen 2.44.1。

> 说明：本项目以行为驱动方式开发，测试覆盖核心引擎、App 数据层/状态机与关键 UI 闭环。没有保留逐功能的 RED → GREEN 提交历史，因此不把它描述为“严格 TDD”；以下是可复现的验证命令与实测结果。

## 1. 核心引擎 `ZuoTiJiaCore`

命令：

```bash
swift test --package-path Packages/ZuoTiJiaCore
```

结果：**62 个测试全部通过，0 失败**（约 0.03 秒）。

覆盖主题：

| 测试文件 | 数量 | 证明的行为 |
| --- | --- | --- |
| `DeterministicGraderTests` | 9 | 数值/分数/全角/单位/`x=` 解析；等价答案；常见错误匹配；单选与文本归一化；自由回答 `needsReview`；提示阶梯；归因优先级（AI → 规则 → 兜底） |
| `SpacedRepetitionTests` | 4 | 次日到期；1/3/7/14/30 天间隔；连续 3 次答对掌握；答错重置；摘要状态往返 |
| `SeedLibraryTests` | 9 | 34 道题解码；全学科覆盖；ID 唯一；选项/答案/提示/步骤/变式/常见错误约束；OCR 相似度匹配；推荐排序与排除；本地引导题 |
| `DailyPlanBuilderTests` | 9 | 无数据诊断计划；到期排序且上限 3；薄弱知识点定向练习；已掌握排除；学科回退；确定性；空题库安全；档案标签 |
| `ReportCalculatorTests` | 6 | 近 7 天聚合；每日分钟；连续学习（含昨天/断签）；窗口外数据；前后 7 天对比；掌握计数；错因分布；薄弱点；鼓励性文案边界 |
| `AIClientTests` | 11 | 请求 URL/Header/Body；代码围栏 JSON 解析；字段兜底与缺省类型推断；批改结果解析与 confidence 截断；变式生成与过滤；对话系统提示；HTTP 401/402/403/429/5xx/400 映射；JSON 模式 400 自动重试；网络/取消错误；自定义代理无 Key；不安全配置拒绝；测试连接 |
| `AIJSONExtractorTests` | 2 | 代码围栏/前后说明文字提取；`PreparedTutorQuestion → Question` 兜底（无答案 → 自由回答、无选项选择题退化为文本、默认提示与知识点） |
| `ModelCoverageTests` | 6 | 学科/错因元数据与容错解析；枚举解析；档案与作答辅助；题目默认值、计算属性与 Codable 往返 |
| `URLSessionTransportTests` | 3 | 真实 `URLSession` + `URLProtocol` 桩：返回数据与 HTTP 响应、拒绝非 HTTP 响应、传播超时 |

覆盖率（`swift test --enable-code-coverage` + `llvm-cov report`，排除 Tests 与 `.build`）：

| 指标 | 结果 | 目标 |
| --- | --- | --- |
| 行覆盖率（Lines） | **93.80%**（1952 行中覆盖 1831 行） | ≥ 80% ✅ |
| 函数覆盖率（Functions） | **83.09%**（343 个中覆盖 285 个） | ≥ 80% ✅ |
| 区域覆盖率（Regions） | **85.81%**（937 个中覆盖 804 个） | ≥ 80% ✅ |

## 2. App 单元测试 `ZuoTiJiaTests`

命令：

```bash
xcodebuild test -project ZuoTiJia.xcodeproj -scheme ZuoTiJia-Unit \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath .artifacts/DerivedData CODE_SIGNING_ALLOWED=NO
```

结果：**33 个测试全部通过，0 失败**。

- `AppStoreTests`（13）：初始档案唯一；引导输入清洗；档案更新约束；答错 → 作答 + 错题 + 次日到期；连续 3 次复习掌握；再错重置且不覆盖空备注；跳过记录；调整错因/移除错题/清空记录；重置全部；作业清单生命周期；对话按题隔离与排序；导出 JSON 包含学习数据且不含 `apiKey`/`sk-`；演示数据 23 次作答 / 7 道错题 / 7 天连续 / 2 道到期 / 44 分钟且重复载入幂等。
- `SolveModelTests`（11）：答对不建错题；答错确认后才写入、防重复；内置常见错误自动建议；同类变式切换与状态重置、变式用尽提示；提示逐条揭示；跳过流程记录提示数与跳过标记；本地引导自查两条路径；AI 生成自由回答在无 AI 时退回自查；第三次复习答对标记已掌握；两次复习后答错重置；变式作为独立错题记录；空答案不可提交；未产生结果时的安全状态。
- `AppLogicTests`（9）：作业文本拆分（数字题号、括号题号、`第 N 题`、段落到单题兜底、选项行不误拆、上限 12 题）；离线追问精确/模糊匹配与无答案兜底；AI 配置易失模式与不安全地址校验；密钥掩码不泄露；`AppModel` 启动各类流程；今日/复习/巩固/学科/额外练习的内容与模式。

## 3. UI 测试 `ZuoTiJiaUITests`

命令（单独运行每个测试可避免 Xcode 27 在测试结束后收集模拟器诊断信息时偶发卡住；测试日志均在 `.artifacts/final-*.log`）：

```bash
xcodebuild build-for-testing -project ZuoTiJia.xcodeproj -scheme ZuoTiJia \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath .artifacts/DerivedData CODE_SIGNING_ALLOWED=NO

for t in testOnboardingPassesAccessibilityAudit testDemoHomePassesAccessibilityAudit \
         testOnboardingThenSolveWrongRedoLoop testDemoHomeReportAndParentReport \
         testHomeworkSampleGradesAndCollectsMistakes testTutorEntryManualInputFallsBackToLocalGuide \
         testSubjectPracticeSessionShowsSummary; do
  xcodebuild test-without-building -project ZuoTiJia.xcodeproj -scheme ZuoTiJia \
    -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
    -derivedDataPath .artifacts/DerivedData \
    -only-testing:"ZuoTiJiaUITests/ZuoTiJiaUITests/$t" CODE_SIGNING_ALLOWED=NO
done
```

| 测试 | 覆盖的真实用户路径 |
| --- | --- |
| `testOnboardingThenSolveWrongRedoLoop` | 3 步引导 → 首页 → 答疑示例 → 输入错误答案 `2/5` → 归因页（选择“概念不清”）→ 解析页提示“已收进错题本” → 错题本 → 错题详情“待巩固” → 重做 `5/6` → 提示“连续答对 1 / 3” → 详情变为“复习中”并显示重做反馈 |
| `testSubjectPracticeSessionShowsSummary` | 练习中心 → 生物学科专项（2 题）→ 两道单选题分别选对 → 每题解析页显示“答对了” → 总结页“全部答对，漂亮！” → 关闭后回到练习中心 |
| `testDemoHomeReportAndParentReport` | 演示数据 → 学习报告正确率 70% → 家长周报显示同一正确率 70% → 返回报告 → 返回首页 |
| `testHomeworkSampleGradesAndCollectsMistakes` | 空档案 → 检查作业 → 示例作业 → 批改结果“答对 1 / 3 题” → 错题本“共 2 道” → 错题详情“待巩固” |
| `testTutorEntryManualInputFallsBackToLocalGuide` | 答疑入口 → 手动输入英文题目 → 确认页 → 未配置 AI 时进入本地引导并显示提示说明 |
| `testOnboardingPassesAccessibilityAudit` | 完整 `performAccessibilityAudit()`（对比度、点击区域、描述、Dynamic Type、文本截断）在引导首页全部通过 |
| `testDemoHomePassesAccessibilityAudit` | 首页严格审计点击区域与描述充分性（`hitRegion`、`sufficientElementDescription`）全部通过 |

### 3.1 无障碍审计结论

- **引导页全项审计通过**。开发过程中审计实际发现并修复了：返回按钮/进度指示点击区域不足、装饰性插图被对比度规则误检、Hero 浅色端白字对比度不足、半透明白色胶囊对比度不足、固定字号与不换行胶囊导致的 Dynamic Type/文本截断问题。
- 修复方式：所有可点控件提升到 ≥ 44pt；Hero 渐变色整体加深；Hero 上的半透明胶囊改为黑色透明底；小字号品牌字改用 `brandInk`；装饰插图对辅助技术隐藏；三个卖点胶囊改为可换行 `FlowLayout`；步骤进度改为视觉隐藏并在品牌标题合并标签中读出。
- **首页**：由于 iOS 26/27 的悬浮玻璃标签栏会覆盖滚动内容，系统审计会把滚到其下方的正文误报为对比度不足，且三列 Hero 统计在超大字号下会重排拥挤，因此首页自动审计只严格断言 `hitRegion` 与 `sufficientElementDescription`（通过）；对比度由色板计算（正文组合 ≥ 4.5:1）与引导页全项审计覆盖，超大字号适配列为已知改进项。
- 深色模式已人工截图检查（首页）并通过；其余页面未逐一进行深色模式自动审计。

### 3.2 截图测试 `ScreenshotUITests`

| 测试 | 产出 |
| --- | --- |
| `testStudyFlowScreenshots` | 首页、答题、提示、归因、解析、步骤/追问入口、AI 老师对话（空/本地追问回复）、错题本、错题详情 |
| `testReportProfileAndHomeworkScreenshots` | 学习报告（顶部/图表）、家长周报（顶部/更多）、我的、AI 老师设置、检查作业入口、确认页、批改结果 |
| `testOnboardingScreenshots` | 引导页三步 |

截图在 `.xcresult` 中作为 `XCTAttachment` 保存；`docs/screenshots/` 中的图片由此导出并经 `sips` 压缩。

## 4. 构建验证

| 构建 | 命令 | 结果 |
| --- | --- | --- |
| 模拟器 Debug（generic iOS Simulator） | `xcodebuild -project ZuoTiJia.xcodeproj -scheme ZuoTiJia -destination 'generic/platform=iOS Simulator' -derivedDataPath .artifacts/DerivedData build CODE_SIGNING_ALLOWED=NO` | **BUILD SUCCEEDED**；无源码警告；确认 `PrivacyInfo.xcprivacy` 已打包、`CFBundleDisplayName = 做题家` |
| 真机 Release（generic iOS，未签名） | `xcodebuild -project ZuoTiJia.xcodeproj -scheme ZuoTiJia -configuration Release -destination 'generic/platform=iOS' -derivedDataPath .artifacts/DerivedDataRelease build CODE_SIGNING_ALLOWED=NO` | **BUILD SUCCEEDED**，产出 `Release-iphoneos/ZuoTiJia.app`（未签名，不能直接安装/上传） |

带签名归档、导出与上传步骤见 [`RELEASE.md`](RELEASE.md)。这些步骤需要开发者账号与证书，未在本机执行。

## 5. 未自动覆盖 / 已知缺口

- **真实 DeepSeek 网络请求**：自动测试通过 `URLProtocol` 桩验证协议与错误映射，没有在 CI 中用真实 Key 调用 DeepSeek（避免密钥与外部依赖）。真机/手动验证步骤见 `docs/RELEASE.md`。
- **相机与 OCR**：模拟器没有相机，自动测试覆盖相册/手动/示例路径；相机拍题与 Vision OCR 的准确率需要在真机人工回归。
- **分享面板与导出**：`ShareLink`（周报图片/文本）与 `UIActivityViewController`（JSON 导出）的系统分享面板未纳入 UI 自动化；导出内容本身有单元测试。
- **通知权限流程**：本地通知调度代码已实现，但通知权限弹窗与到点触发未纳入自动化（会受系统调度影响），需要真机验证。
- **CI 范围**：`.github/workflows/ci.yml` 运行核心测试、模拟器构建，并在 runner 有 iPhone 模拟器运行时运行 App 单元测试；为避免长时间与不稳定，不默认运行 UI 测试。
- **多语言与多设备**：仅简体中文、iPhone 竖屏；未做 iPad 专门布局、横屏或本地化。
- **首页超大字号**：见 3.1；其余主要页面使用 Dynamic Type 文本样式，但未逐个做 Accessibility XXL 截图层面的自动化断言。

## 6. 无障碍人工检查清单

- 配色：正文与背景对比度 ≥ 4.5:1（深色模式另有色板，已检查首页）。
- 触控：可点击控件 ≥ 44×44pt。
- 标签：图标按钮具备中文 `accessibilityLabel`；选项读出“选项 A，…”；结果/错题卡片合并语义；图表提供文字摘要。
- 动效：使用系统 `.snappy` / `.easeInOut` 动画，遵循系统“减少动态效果”行为；未使用自定义无限动画。
- 文本：支持 Dynamic Type 文本样式与 `minimumScaleFactor` 兜底；超长题目在卡片中换行/限行；引导页插图与首页超大字号为已知人工验证项。
