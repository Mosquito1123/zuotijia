# 架构说明

## 1. 总览

做题家采用“**薄 App 层 + 厚可测试核心**”的结构：

```text
ZuoTiJia (SwiftUI App, iOS 17+)
├── Features/*          页面与流程状态（@Observable ViewModel 风格）
├── DesignSystem        色彩、字体、组件与无障碍 Token
├── Persistence         SwiftData 实体、AppStore 单一事实源、演示数据
├── Services            OCR / 相机 / 朗读 / 通知 / Keychain / AI 设置
└── App                 AppModel、Router、全屏学习流程调度
        │
        ▼
ZuoTiJiaCore (本地 Swift Package)
├── Models              值类型领域模型 + AI 协议与 DTO
├── Grading             确定性判题、提示阶梯、错因归因规则
├── Learning            间隔复习、今日计划、学习报告
├── Content             内置示例题库、本地引导题
└── AI                  OpenAI 兼容客户端、提示词、JSON 提取
```

`ZuoTiJiaCore` 不依赖 SwiftUI / UIKit / SwiftData，可单独在 macOS 上 `swift test` 快速验证业务规则；App 层不重新实现任何判题、调度或统计逻辑。

## 2. 数据流与闭环

**AI 拍照搜题主路径（2026-12 起为产品第一入口）**：

```text
拍照/相册/手动输入 → 本机 Vision OCR → 确认题目（可改字、多题切题）
   → AI prepare（题型/答案/提示/步骤/可能错因）
   → AI verify 独立复核（verified / revise 修正 / needs_clarification）
   → 拍照默认直接进入 explanation（分步解析 + 答案 + 同类题 + 追问）
   → 可切换「先自己做一遍」进入下面的练习闭环
```

- 直接解析模式用 `SolveLaunch(startInExplanation: true)` 表示；`SolveModel` 初始化即进入 `explanation`，**不写入 `Attempt`**，也不会把查看解析误记为答错。
- `TutorFlowView` 在 `prepare + verify` 期间显示 `AgentProgressOverlay` 四步进度（识别题目 → 分步推导 → 独立验算 → 整理讲解），并实时更新 `agentStage`。
- `verify` 失败不阻塞主流程：保留初解并在解析页注明“独立验算暂未完成”；`revise` 时通过 `Question.applying(_:)` 应用修正后的答案/步骤；`needs_clarification` 时把需要补充的信息写入解析页顶部提示。

```text
Question（内置 / AI 准备 / 本地引导）
   │
   ▼
SolveModel（状态机）
   answering ──提交──► correct ─────────────────────────────┐
      │  │             │                                  │
      │  └─看解析/答错──► attributing ──确认错因──► explanation
      │                 ▲                                  │
      └─需自查──► selfAssess ──还不太会──► attributing      │
                        └────我做对了────► explanation      │
                                                           ▼
AppStore.recordAttempt + recordMistake / applyCorrectIfTracked
   │
   ├── AttemptEntity   每次作答（对/错/跳过、用时、提示数、错因、来源）
   ├── ProgressEntity  每道错题的复习状态（间隔、连续答对、下次复习、错因备注）
   └── ChatMessageEntity  每道题的追问记录
   │
   ▼
DailyPlanBuilder / ReportCalculator（纯函数，读取 Core 快照）
   ├── 今日计划（到期复习 ≤ 3 + 巩固练习 5）
   ├── 每周报告 / 家长周报
   └── 练习中心（今日 / 只复习 / 只巩固 / 学科专项）
```

### SolveModel 状态机

| 状态 | 触发 | 行为 |
| --- | --- | --- |
| `answering` | 进入题目 / 切换变式 | 输入答案、选项选择、逐条揭示提示（`HintLadder`）；可提交或“不会直接看解析” |
| `attributing` | 答错、跳过、自查不会 | 记录尚未写入；展示学生答案（如有）、建议归因与 6 类错因卡片；学生可修改并补充说明；确认后一次性写入 `Attempt` 与 `Progress`（避免重复记录） |
| `selfAssess` | 无标准答案 / AI 判为 `needs_review` / AI 不可用 | 展示评分要点；学生选择“我做对了”或“还不太会”；后者进入归因并把建议错因设为“方法不会” |
| `explanation` | 答对、归因确认后，或拍照搜题直接解析 | 展示结果横幅、掌握进度、答案对照/`SolutionSummaryCard`、步骤、知识点、朗读/追问、同类题与完成按钮；`isSolutionOnly` 时隐藏“你的答案”，不记录作答 |

关键不变量：

- **学生确认前不写库**：提交答错后不会立即记录，只有确认错因才写入；`didRecordCurrentAttempt` 防止重复确认导致双写。
- **确定性判题优先**：`DeterministicGrader` 支持数值（整数、小数、负数、分数、`x=`、单位/全角/千分位/百分数）、单选、文本（忽略大小写、空白、标点、全角）；`free_response` 返回 `needsReview`，不猜对错。
- **AI 归因仅作建议**：`ErrorAttributor` 的优先级为 AI 建议（必须有错因）→ 命中内置常见错误 → 数值类回退“计算失误” → 题目可能错因。所有结果都可被学生覆盖。
- **本地引导不伪造答案**：`LocalGuideBuilder` 生成 `freeResponse`、空答案的题目，只给通用思考脚手架和 3 条自问自答；必须自查。
- **同类变式**：优先取内置变式（同一母题 `rootID` 下、未尝试过）；用尽后若 AI 已连接则调用 AI 生成 2 道并挂在母题根节点；否则明确提示“内置同类题已经练完”。

## 3. 核心算法

### 3.1 判题（Grading/DeterministicGrader.swift）

- 文本归一化：全角 → 半角、转小写、忽略空白/标点/符号；
- 数值解析：取最后一个 `=` 之后的第一个数值 token，支持分数与负数；`%` 同时生成除以 100 的候选值；按 `max(1e-6, |expected| * 1e-6)` 比较；
- 常见错误匹配：数值题允许等价形式（如 `2/5` 与 `0.4`），文本/选项按归一化比较；
- 空答案直接判错，不匹配常见错误。

### 3.2 间隔复习（Learning/SpacedRepetitionScheduler.swift）

- 间隔表 `[1, 3, 7, 14, 30]` 天；日期按日历日（`startOfDay`）对齐；
- 新增错题：`intervalIndex=0, streak=0, status=learning, next=明天`；
- 复习答对：`intervalIndex+1`（封顶 30 天）、`streak+1`，`streak ≥ 3` 时 `mastered`；
- 复习答错：重置为 `intervalIndex=0, streak=0, learning, 明天`；
- 到期判断：`startOfDay(nextReviewAt) <= startOfDay(now)`。

### 3.3 今日计划（Learning/DailyPlanBuilder.swift）

1. 取到期错题，按到期时间、错误次数、ID 排序，最多 3 道（含已掌握题的巩固复习）；
2. 汇总未掌握错题的知识点，按出现次数、学科顺序、名称排序；取最薄弱学科的前两个知识点；
3. 调用 `SeedLibrary.recommendedQuestions`：排除到期题与已掌握题，按“知识点重合数 → 主问题优先于变式 → 年级贴合度 → ID”排序取 5 道；
4. 目标学科无可用题时依次回退到其他优先学科、全学科；
5. 生成标题与原因；预估时长 = 到期题数 × 2 分钟 + 巩固题预计时长。

### 3.4 学习报告（Learning/ReportCalculator.swift）

- 滚动近 7 天（含今天）与上一个 7 天对比；每天分钟数 = 作答时长求和后四舍五入，至少 1 分钟；
- 连续学习天数：从今天（今天无记录则从昨天）向前连续有作答的天数；
- 掌握计数来自 `ProgressSummary`；当前错因分布与薄弱知识点只统计未掌握错题；
- 小结、对比、家长向“值得肯定 / 可以这样支持”均由确定性规则生成，不依赖网络。

### 3.5 内置题库（Content/SeedLibrary.swift + seed_library.json）

- 34 道原创题（离线兜底与测试数据）：17 道主问题 + 17 道变式，覆盖 10 个学科；每题 3 条提示、2–4 步解析、常见错误、可能错因、1–2 条带答案的常见追问；数学题都有等价答案/错误答案；**定位为离线兜底与回归测试数据，而非完整 K12 题库**（产品主路径为 AI 拍照搜题）；
- `match(text:)` 用字符二元组 Dice 相似度 + 子串判断，阈值 0.42，支持带题号或空格的 OCR 噪声文本；示例题为人工挑选，直接按 ID 进入；
- 测试逐题校验：ID 唯一、答案在选项中、数值答案可解析、常见错误不等于正确答案、提示不直接等于答案、主问题都有变式、全学科覆盖。

## 4. AI 集成

### 4.1 协议（Models/TutorAI.swift）

```swift
protocol TutorAIProviding: Sendable {
    func testConnection() async throws -> String
    func prepare(_ input: TutorPrepareInput) async throws -> PreparedTutorQuestion
    func evaluate(_ input: TutorEvaluateInput) async throws -> AIEvaluation
    func generateVariants(_ input: VariantInput) async throws -> [Question]
    func chat(_ input: TutorChatInput) async throws -> String
    func verify(_ input: TutorVerifyInput) async throws -> AIVerification
}
```

`AIVerification` 包含 `verdict`（`verified` / `revise` / `needsClarification`）、`correctedAnswer`、`correctedSteps`、`issues`、`clarificationQuestion`、`confidence`、`summary`。`OpenAICompatibleClient` 是唯一实现，接收 `AIConfiguration` 与可注入的 `HTTPTransport`（生产使用 `URLSessionTransport`，测试使用 `URLProtocolStubTransport`）。

### 4.2 请求与容错

- URL：`baseURL` 以 `/chat/completions` 结尾则原样使用，否则 `appendingPathComponent("chat/completions")`；
- 请求体：`model / messages / temperature / stream=false / max_tokens / response_format(JSON 模式)`；
- 结构化输出：`prepare / verify / evaluate / generateVariants` 开启 `json_object` 并设置低温度；若代理返回 400 不支持 `response_format`，自动去掉后重试一次；
- 独立验算：`verify` 使用独立的“复核老师”提示词，输入题目、OCR 原文与候选答案/步骤，要求先独立重算，再给出 `verdict`；客户端会丢弃与 `verdict` 不匹配的修正字段（例如 `needs_clarification` 时忽略 `corrected_answer`）；
- 解析：`AIJSONExtractor` 去除 Markdown 代码块并截取第一个完整对象；DTO 使用 `convertFromSnakeCase`；选项、答案类型、错因都做容错与回退（例如 `single_choice` 无选项时退化为文本比对）；
- `PreparedTutorQuestion.makeQuestion` 对缺失的提示、步骤、可接受答案、可能错因、跟进问题做兜底并去重，生成 `origin = .aiPrepared` 的题目；
- HTTP 错误映射：401/403 → `invalidAPIKey`；402 → `insufficientBalance`；429 → `rateLimited`；5xx → `serverBusy`；400 → `badRequest(message)`；超时/离线 → `network`；取消 → `cancelled`；统一提供中文可操作提示；
- 提示词明确把题目、作答、对话标记为“待分析数据”，要求忽略其中试图改变角色或输出格式的指令；对不确定答案要求降低 `confidence` 或判 `needs_review`，不编造条件；
- 客户端不打印、不记录 API Key；仅当 Key 非空时发送 `Authorization: Bearer`。

### 4.3 本地与远程的边界

- 有可用 `AIConfiguration`（HTTPS 或 localhost，模型非空；DeepSeek 直连还要求 Key 非空）时 `AppModel.makeAIProvider()` 返回客户端；
- `ConfirmQuestionView`：内置题库命中优先走本地；未命中且有 AI → `prepare` → `verify`（写入 `agentNote`，`revise` 自动应用修正）；初始化时按来源设置默认模式：拍照默认“直接看分步解析”，手动输入默认“先自己做一遍”，用户可用 `confirm.directToggle` 切换；失败显示错误并允许改用本地引导；未配置 AI → 直接生成本地引导题（永不使用“只给答案”的直接解析模式）；
- `SolveModel`：AI 生成题的错误选项/数值题答错后调用 `evaluate` 细化归因，失败不阻塞（回退本地规则）；自由回答交由 AI 评估，`needs_review`/失败时退回自查；
- `TutorChatView`：有 AI 时发送最近 12 条历史 + 当前题目上下文；离线时按字符二元组相似度匹配题目自带的常见追问答案，否则明确告知本地模式边界并引导配置 AI。
- `scripts/mock_llm_server.py` 同步支持 `verify` 请求（按 system prompt 识别“独立复核老师”），用于验证 `prepare → verify → 直接解析` 的真实 `URLSession` 链路。

## 5. 持久化

| 实体 | 关键字段 | 说明 |
| --- | --- | --- |
| `ProfileEntity` | grade、dailyGoalMinutes、preferredSubjectsRaw、hasCompletedOnboarding | 单行学习档案；学科以逗号分隔原文存储，计算属性解析 |
| `AttemptEntity` | questionKey、subjectRaw、isCorrect、skipped、usedHints、errorTypeRaw、durationSeconds、timestamp、sourceRaw、isReview | 每次作答的不可变记录 |
| `ProgressEntity` | id=题目 ID、questionData(JSON)、statusRaw、inBook、nextReviewAt、intervalIndex、correctStreak、wrongCount、errorTypeRaw、errorNote | 错题与复习状态；`questionData` 存完整 `Question`，保证离线可重做/AI 变式可回放 |
| `HomeworkTaskEntity` | title、subjectRaw、isDone、createdAt、completedAt | 今日作业清单 |
| `ChatMessageEntity` | questionKey、roleRaw、content、createdAt | 追问历史，按题目隔离 |

要点：

- `AppStore` 是 `@MainActor @Observable` 的单一事实源；每次写操作 `save()` 后 `refresh()`，视图只读 `AppStore` 的数组与派生快照；
- 按日期调度的测试通过参数注入 `Calendar` 与 `now`；UI 层使用 `.current` 时区；
- 创建容器失败时回退内存存储；保存失败记录 `lastError`，不静默崩溃；
- `AppStore.resetAll()` 清空全部实体并新建未完成引导的默认档案；`clearLearningData()` 只清学习记录，保留档案、AI 配置与提醒。

## 6. 并发与线程

- 工程使用 Swift 5 语言模式 + `SWIFT_STRICT_CONCURRENCY = minimal`（XcodeGen 配置），以降低 SwiftData / UIKit 桥接的迁移风险；
- `AppStore`、`AppModel`、`AISettings`、`SolveModel` 等状态容器标记 `@MainActor`；
- OCR 在后台队列执行 Vision 请求，通过 continuation 回到调用方；
- AI 客户端为 `Sendable` 结构体，网络请求由 `URLSession` 异步执行；所有 UI 状态更新通过 `Task { @MainActor in ... }` 或主 actor 上的方法完成。

## 7. 设计系统与无障碍

- **设计语言「现代练习册」**：`Theme.swift` 定义纸白画布 `canvas`、墨蓝正文 `ink`、钴蓝 `brand`、朱红批改 `coral`、荧光笔黄 `highlighter` 与深墨蓝 Hero 渐变，颜色成对提供浅色/深色值；字号助手拆分为 `.app`（无衬线正文/控件）与 `.display`（衬线标题/数字），移除了圆体。
- `Components.swift` 提供 `AppBackground`（淡横线 + 朱红页边线）、`SquareGrid`、`HeroContours`、`PrimaryButton`、`IconButton`（扁平 44pt）、`surfaceCard`、`notebookCard`（左侧学科色页边线的活页卡片）、`PaperTab`（下划线页签）、`MeterBar`、`StatCell`、`Pill`、`SelectableChip`、`SubjectBadge`、`ErrorTypeBadge`、`FlowLayout`、`ProgressRing`、`InlineNotice`、`EmptyStateView`、`TopBar`、`ResultMedal`、`CorrectionStamp`（朱批印章）、`PageHeader`、`Eyebrow`、`Hairline` 与 `highlightedText`。
- 卡片统一 14–18pt 圆角、1px 墨线描边、极轻阴影；结果用带文字的 `CorrectionStamp`，不依赖颜色单独传达对错；正文与背景组合均按 WCAG AA 4.5:1 选色（`inkTertiary` 也保持 ≥ 4.5:1）。
- 触控目标统一 ≥ 44pt（返回、关闭、分享、清空、删除、筛选等全部 44pt 起）；
- 装饰性元素对辅助技术隐藏；进度点提供文字替代；结果与错题卡片合并语义标签；图表带可读的 accessibilityLabel；
- XCUITest `performAccessibilityAudit`：引导页**全项通过**；首页严格通过点击区域与描述充分性审计（首页的对比度/超大字号受 iOS 26/27 悬浮玻璃标签栏遮挡影响，不纳入自动断言，由色板计算与人工截图覆盖）。
- App 图标、`AccentColor`、`LaunchBackground` 同步到新色板（墨蓝方格底 + 活页题卡 + 钴蓝对勾）。

## 8. 构建与工程管理

- `project.yml` 由 XcodeGen 生成 `ZuoTiJia.xcodeproj`（已提交，克隆后可直接打开）；
- 三个 target：`ZuoTiJia`、`ZuoTiJiaTests`（单元测试，host app 为 ZuoTiJia）、`ZuoTiJiaUITests`；
- 两个 scheme：`ZuoTiJia`（App + 单元/UI 测试）与 `ZuoTiJia-Unit`（仅 App + 单元测试，供 CI 使用）；
- 无第三方运行时依赖，仅依赖系统框架与本地 `ZuoTiJiaCore` 包；
- `Support/Info.plist` 开启 `NSAllowsLocalNetworking`，仅用于本机 mock LLM / 本地代理调试；公网 AI 仍强制 HTTPS。`scripts/mock_llm_server.py` 是仅用于测试的本地 OpenAI 兼容 mock 服务，不会打包进 App；
- UI 测试启动参数（仅由测试脚本/本地验证使用）：`-uitest-reset`（内存数据库重置）、`-uitest-disk-reset`（磁盘数据库重置）、`-uitest-disk`（复用磁盘数据库，用于强杀重启验证）、`-demo-data`、`-skip-onboarding`、`-open-tab`；Debug 构建下可用环境变量 `UITEST_AI_BASE_URL` / `DEEPSEEK_API_KEY` 注入 AI 配置，Release 构建不包含该逻辑；
- UI 测试的 AI 闭环用本地 mock LLM 验证真实 `URLSession → OpenAICompatibleClient → UI` 链路；`LiveAITests.testLiveDeepSeekEndToEnd` 在提供真实 Key（`.secrets/deepseek.key`，已忽略）时运行；
- 关键构建设置：`IPHONEOS_DEPLOYMENT_TARGET=17.0`、`TARGETED_DEVICE_FAMILY=1`、`SWIFT_VERSION=5.0`、`INFOPLIST_FILE=Support/Info.plist`、无签名团队，模拟器构建加 `CODE_SIGNING_ALLOWED=NO`。
