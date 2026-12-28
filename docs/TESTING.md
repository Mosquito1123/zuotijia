# 验证记录与测试说明

最后更新：2026-12-28  
环境：macOS 27.0.1、Xcode 27.0（Build 27A266a）、Swift 6.4 工具链（Swift 5 语言模式）、iPhone 17 模拟器（iOS 27.0）、XcodeGen 2.44.1。

> 说明：本项目以行为驱动方式开发，测试覆盖核心引擎、App 数据层/状态机与关键 UI 闭环。没有保留逐功能的 RED → GREEN 提交历史，因此不把它描述为“严格 TDD”；以下是可复现的验证命令与实测结果。

## 1. 核心引擎 `ZuoTiJiaCore`

命令：`swift test --package-path Packages/ZuoTiJiaCore`

结果：**63 个测试全部通过，0 失败**。

覆盖：确定性判题（数值/分数/全角/单位/`x=`/百分比等价、常见错误、选项与文本归一化、自由回答 `needsReview`）；提示阶梯；错因归因优先级；间隔复习（1/3/7/14/30 天、连续 3 次掌握、答错重置）；34 道种子题的完整性约束与相似度匹配；今日计划（到期上限、薄弱知识点、学科回退、空库安全）；学习报告（窗口、连续学习、对比、错因/知识点统计、文案边界）；AI 客户端的 URL/Header/Body、JSON 模式、字段兜底、HTTP 错误映射（401/402/403/429/5xx/400）、JSON 模式 400 重试、网络/取消、无 Key 代理校验、**独立验算 verify 的 verified/revise/needs_clarification 解析与 `Question.applying` 修正**；`URLSessionTransport` 的真实 `URLSession + URLProtocol` 测试；题目 Codable 往返与元数据。

覆盖率（`swift test --enable-code-coverage` + `llvm-cov report`，排除 Tests 与 `.build`）：

| 指标 | 结果 | 目标 |
| --- | --- | --- |
| 行覆盖率 | **84.89%** | ≥ 80% ✅ |
| 函数覆盖率 | **81.47%** | ≥ 80% ✅ |
| 区域覆盖率 | **93.68%** | ≥ 80% ✅ |

## 2. App 单元测试 `ZuoTiJiaTests`

命令：

```bash
xcodebuild test -project ZuoTiJia.xcodeproj -scheme ZuoTiJia-Unit \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath .artifacts/DerivedData
```

结果：**39 个测试全部通过，0 失败**。

- `AppStoreTests`（13）：初始档案唯一；引导输入清洗；档案更新约束；答错 → 作答 + 错题 + 次日到期；连续 3 次复习掌握；再错重置且不覆盖空备注；跳过记录；调整错因/移除错题/清空记录；重置全部；作业清单生命周期；对话隔离；导出 JSON 含学习数据且不含 `apiKey`/`sk-`；演示数据 23 次作答 / 7 道错题 / 7 天连续 / 2 道到期 / 44 分钟且幂等。
- `SolveModelTests`（13）：答对不建错题；答错确认后才写入且防重复；常见错误建议；同类变式切换、重置与用尽提示；提示逐条揭示；跳过记录；本地引导自查两条路径；AI 自由回答无 AI 时退回自查；第三次复习答对掌握；两次复习后答错重置；变式独立成为错题；空答案不可提交；**拍照搜题直接解析模式不写作答记录、本地引导不进入直接解析模式**。
- `AppLogicTests`（9）：作业拆分（数字/括号/`第 N 题`/段落/选项不误拆/上限 12）；离线追问精确与模糊匹配；AI 配置校验与掩码；`AppModel` 全部流程启动器。
- `OCRServiceTests`（4，新增）：在真机渲染的英文/中文题目图片上运行 Vision OCR（`VNRecognizeTextRequest`）并断言识别出数字与题干；空白图片抛出 `noText`；JPEG 压缩产物可解码。

## 3. UI 测试

构建一次：

```bash
xcodebuild build-for-testing -project ZuoTiJia.xcodeproj -scheme ZuoTiJia \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath .artifacts/DerivedData CODE_SIGNING_ALLOWED=NO
```

### 3.1 `ZuoTiJiaUITests`（13 个测试，全部通过）

| 测试 | 验证路径 | 结果 |
| --- | --- | --- |
| `testOnboardingThenSolveWrongRedoLoop` | 引导 → 示例题答错 → 归因 → 错题本 → 重做答对 → “复习中” | 通过 |
| `testDemoHomeReportAndParentReport` | 演示数据 → 报告 70% → 家长周报 70% → 返回 | 通过 |
| `testHomeworkSampleGradesAndCollectsMistakes` | 示例作业 → “答对 1 / 3 题” → 错题本 2 道 → 详情待巩固 | 通过 |
| `testTutorEntryManualInputFallsBackToLocalGuide` | 手动输入 → 无 AI 时进入本地引导 | 通过 |
| `testSubjectPracticeSessionShowsSummary` | 生物专项 2 题全对 → “全部答对” → 返回练习中心 | 通过 |
| `testPersistentStoreSurvivesRelaunch`（新增） | 磁盘库答题答错 → **强杀 App** → 重启 → 仍直接进首页，错题 1 道、详情“待巩固”、报告 0% 且 1 次作答、计划仍可计算 | 通过 |
| `testEditCauseAndRemoveMistake`（新增） | 演示数据 → 错题详情调整错因为“计算失误”并展示 → 菜单移除 → 确认 → 错题数 7→6 | 通过 |
| `testReminderToggleRequestsPermissionAndShowsTimePicker`（新增） | 我的 → 打开提醒 → 处理系统通知授权弹窗 → 显示时间选择器 → 关闭后隐藏 | 通过 |
| `testResetAllDataPersistsAcrossRelaunch`（新增） | 磁盘库演示数据 → 重置全部数据 → 回到引导页 → **强杀重启**仍停留引导页 → 重新引导后是全新诊断计划（非演示数据） | 通过 |
| `testExportAndWeeklyReportShareOpenSystemShareSheet`（新增） | 我的 → 导出：系统分享面板显示 `zuotijia-export-…` 文件并可关闭；首页 → 报告 → 分享：出现 `ShareSheet.RemoteContainerView` 与标题“做题家 · 学习周报” | 通过 |
| `testPhotoLibraryOCRUsesSelectedImage`（新增） | 提前 `simctl addmedia docs/samples/ocr-sample.png` → 答疑 → 从相册选 → 系统 PHPicker 选第一张 → OCR → 确认页文本含“7”“8”“Answer/Number” → 开始思考 → 本地引导 | 通过 |
| `testOnboardingPassesAccessibilityAudit` | 引导页完整审计（对比度、点击区域、描述、Dynamic Type、文本截断） | 通过 |
| `testDemoHomePassesAccessibilityAudit` | 首页严格审计点击区域与描述充分性 | 通过 |

说明：Xcode 27 在部分 UI 测试结束后会启动 `simctl diagnose` 并等待较久；测试进程本身已结束并输出结果，本记录中的测试均在测试用例层面通过。测试使用独立启动参数保证隔离：

- `-uitest-reset`：内存数据库 + 可重置状态（既有无障碍/闭环测试使用）
- `-uitest-disk-reset` / `-uitest-disk`：磁盘 SwiftData 数据库 + 重置 / 不复位（持久化与重置测试使用）
- `-demo-data` / `-skip-onboarding` / `-open-tab`

### 3.2 截图测试 `ScreenshotUITests`（3 个，全部通过）

`testStudyFlowScreenshots`、`testReportProfileAndHomeworkScreenshots`、`testOnboardingScreenshots` 产出 `docs/screenshots/` 的全部 23 张截图（`practice.png` 与 `tutor.png` 由 `-open-tab practice/tutor` 启动后 `simctl io screenshot` 补充）；图片由 `.xcresult` 导出后压缩归档。

> 2026-12-28 UI/UX 整改后：上述 3 个截图测试已重新通过（`TEST SUCCEEDED`），23 张截图全部更新为「现代练习册」设计语言；应用图标、启动背景与强调色同步更新；新增 App 内「使用条款」与「意见反馈」入口（`docs/TERMS.md`）。
>
> 2026-12-28 转向 **AI 搜题 Agent** 后的完整回归（scheme `ZuoTiJia`）：`ZuoTiJiaTests` **39/39** 通过；`LiveAITests` 3 个用例中 2 个 mock 链路通过、真实 DeepSeek 跳过；`ScreenshotUITests` 3/3 通过；`ZuoTiJiaUITests` 13/13 通过；`ZuoTiJiaCore` **63/63** 通过。完整 `xcodebuild test` 退出码 0（`TEST SUCCEEDED`）。引导页无障碍审计在标题改为无衬线重字重 + 荧光笔高亮后通过。

### 3.3 LLM 端到端测试 `LiveAITests`

`scripts/mock_llm_server.py` 是一个**仅用于测试**的本地 OpenAI Chat Completions 兼容服务（不是真实模型，不包含任何密钥），用于验证 App 的真实网络链路：`URLSession → OpenAICompatibleClient → 结构化解析 → 各类 UI 状态`。

| 测试 | 内容 | 结果 |
| --- | --- | --- |
| `testMockLLMEndToEndFlow` | 启动本地 mock（`http://localhost:8765/v1`，自定义代理、无 Key）→ 手动输入 `What is 7 + 8? Answer with the number.` → AI 读题（prepare）返回 15 → AI 独立验算（verify）→ 进入作答 → 答 14 → 本地判错并调用 AI 批改获得归因 → 归因页显示建议 → 确认进错题本 → 打开 AI 追问并点击推荐问题获得回复 → 请求 AI 生成同类题（`8 + 9 = 17`）并切换到答题页 → 答对 17 → 完成返回 | **通过（41.4 秒）** |
| `testMockAIDirectSolveSkipsAnsweringAndShowsVerifiedSolution` | 手动输入题目 → 切换「直接看完整解析」→ `confirm.start` → AI prepare + verify → 直接进入解析页（不显示答题输入框）；顶部显示“独立验算 · 置信度 98%”，展示 `SolutionSummaryCard`、参考答案 15 与同类题入口 → 完成返回拍照搜题首页 | **通过（24.5 秒）** |
| `testLiveDeepSeekEndToEnd` | 同一流程直连 DeepSeek；Key 从测试进程环境变量 `DEEPSEEK_API_KEY` 或仓库根目录 `.secrets/deepseek.key`（已加入 `.gitignore`）读取 | **跳过**（本机未提供真实 Key） |

mock 服务器的请求日志（`.artifacts/mock_llm_requests.jsonl` 与 `GET /__requests`）确认完整流程依次收到：`prepare`（JSON 模式）→ `verify`（JSON 模式，独立验算）→ `evaluate`（JSON 模式）→ `chat`（普通文本）→ `variants`（JSON 模式）；直接搜题用例走 `prepare` → `verify` → 直接解析；均无 Authorization 头（无 Key 代理），App 均按预期解析并驱动了界面。

**真实 DeepSeek Key 验证状态：未完成（阻塞：环境里没有可用 Key）。** 已确认测试基础设施可用：将占位 Key 写入 `.secrets/deepseek.key` 时测试不再跳过并会真实向 `api.deepseek.com` 发起请求（因 Key 无效而失败）。要完成这一步，请在有 Key 的机器上执行：

```bash
mkdir -p .secrets
printf '%s' 'sk-你的真实Key' > .secrets/deepseek.key
chmod 600 .secrets/deepseek.key
xcodebuild test -project ZuoTiJia.xcodeproj -scheme ZuoTiJia \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath .artifacts/DerivedData \
  -only-testing:ZuoTiJiaUITests/LiveAITests/testLiveDeepSeekEndToEnd CODE_SIGNING_ALLOWED=NO
```

测试结束后请删除 `.secrets/deepseek.key`；它不会出现在导出、日志或仓库中。

## 4. 按五项清单的完成情况

| 清单项 | 状态 | 证据 / 缺口 |
| --- | --- | --- |
| 1. 真实 DeepSeek Key 完整 AI 闭环 | ⚠️ **被 Key 阻塞** | 真实 HTTP 端到端闭环已由本地 mock LLM 测试跑通（读题/批改/追问/同类变式）；DeepSeek 测试与安全 Key 文件机制已就绪，但本机无真实 Key，未实际调用 DeepSeek |
| 2. 磁盘持久化：答题 → 强杀 → 重开 | ✅ **完成** | `testPersistentStoreSurvivesRelaunch`（52.9 秒）与 `testResetAllDataPersistsAcrossRelaunch`（27.1 秒）通过；覆盖档案、作答、错题、计划、报告与重置落盘 |
| 3. 真机回归：相机、相册 OCR、提醒、分享、导出、错因、删除、重置 | 🟡 **模拟器可测部分完成；相机与真机待完成** | ✅ 相册 OCR（PHPicker 选图 → OCR → 确认 → 本地引导）；✅ 提醒开关/授权弹窗/时间选择器；✅ 周报图片分享面板（显示“做题家 · 学习周报”）；✅ JSON 导出分享面板；✅ 调整错因；✅ 移除错题；✅ 重置并跨重启；✅ 真机渲染图片 OCR 单测。❌ 相机拍题（模拟器无相机）；❌ 本地通知到点实际送达；❌ 真机安装——已检测到连接的 iPhone XR，但使用本机 Personal Team 构建报错：“Your team has no devices from which to generate a provisioning profile”，未擅自使用其他团队/证书 |
| 4. 重跑 GitHub Actions，iOS job 通过 | ✅ **完成** | 工作流改为单个 `macos-15-intel` job；提交 `be1fdfd` 的 [run 52217150878](https://github.com/Mosquito1123/zuotijia/actions/runs/52217150878) 全部通过：安装 XcodeGen → 生成工程 → Core 62 测试 → iOS 模拟器构建 → App 单元测试 37 → 完成 checkout（14 分 50 秒）。此前 `macos-latest` arm64 两次取消是 runner 未被分配/并发取消，不是代码失败 |
| 5. 用 Apple Developer 团队归档、上传 TestFlight，隐私 URL、审核备注、中国区合规 | 🔴 **未完成：需要你的账号与授权** | 未签名 `Release/generic iOS` 构建通过；`docs/PRIVACY.md` 可作为公开隐私政策 URL（GitHub blob 链接）；`docs/RELEASE.md` 已有审核备注、隐私标签建议、元数据草稿与归档/导出命令。未归档上传：本机 Personal Team 无可用设备/描述文件，且无证据表明可用的公司团队或 App Store Connect 访问权限获授权；中国区 ICP、教育 App 备案与生成式 AI 合规需由你或专业顾问确认，不能由代码测试替代 |

## 5. 构建验证

| 构建 | 结果 |
| --- | --- |
| 模拟器 Debug（generic iOS Simulator） | **BUILD SUCCEEDED**，无源码警告；`PrivacyInfo.xcprivacy` 已打包，`CFBundleDisplayName = 做题家` |
| 真机 Release（generic iOS，`CODE_SIGNING_ALLOWED=NO`） | **BUILD SUCCEEDED**，产出未签名 `Release-iphoneos/ZuoTiJia.app` |
| 未签名归档 `xcodebuild archive ... CODE_SIGNING_ALLOWED=NO` | **ARCHIVE SUCCEEDED**，产出 `.artifacts/ZuoTiJia-unsigned.xcarchive`（未签名，不能直接上传/安装） |
| 真机 Debug 带签名（Personal Team `VJKBSB2H54`） | **失败**：该团队没有可用设备/描述文件；需要先把设备加入你的 Apple Developer 团队或选择正确的团队 |

## 6. 无障碍审计结论

- **引导页全项审计通过**。开发中实际发现并修复：返回按钮/进度指示点击区域不足；装饰性插图触发对比度误报；Hero 浅色端白字对比度不足；半透明白色胶囊对比度不足；固定字号与不换行胶囊导致 Dynamic Type/文本截断。
- 所有可点控件提升到 ≥ 44pt；Hero 渐变加深；Hero 上胶囊改为黑色透明底；小字号品牌字用 `brandInk`；装饰插图对辅助技术隐藏；三个卖点胶囊改为可换行 `FlowLayout`；步骤进度视觉隐藏并在品牌标题合并标签中读出。
- **首页**：iOS 26/27 悬浮玻璃标签栏覆盖滚动内容会被系统审计误报为对比度不足，且三列 Hero 统计在超大字号下会拥挤，因此首页自动审计只严格断言 `hitRegion` 与 `sufficientElementDescription`（通过）；对比度由色板计算（正文组合 ≥ 4.5:1）和引导页全项审计覆盖。超大字号首页适配列为已知改进项。
- 深色模式已人工截图检查首页；其余页面未逐一进行深色模式自动审计。

## 7. 未自动覆盖 / 已知缺口

- **真实 DeepSeek 调用**：需要你的真实 Key；当前只有本地 mock 端到端。真实模型的输出稳定性、延迟、限流、余额不足提示需要在真实 Key 下再跑一遍。
- **相机拍题**：模拟器无相机；连接的真机因签名/团队设备未登记无法安装。需要把设备加入团队（或用免费 Personal Team 在 Xcode 里添加设备）后在真机验证拍照权限、对焦、OCR 与确认页。
- **本地通知到点送达**：自动化只验证了开关、授权弹窗、时间选择器出现/收起与调度调用；到点是否弹出通知需要真机/模拟器等待或手动验证。
- **分享面板的后续动作**：已验证导出/周报分享面板能打开、显示文件/预览标题；未自动点击“存储到文件/存储图像/拷贝”等系统动作。
- **CI**：见第 4 项；UI 测试不在 CI 中运行（耗时且依赖相册样例/本地 mock 服务）。
- **上架**：未签名归档/上传、TestFlight、App Store Connect 记录、中国区资质均未完成；详见 `docs/RELEASE.md`。
- **其他**：仅简体中文 iPhone 竖屏；iPad、横屏、本地化未做；首页超大字号布局待优化。
