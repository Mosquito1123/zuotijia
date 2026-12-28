# 做题家 · AI 搜题教练

> 拍一道题，分步讲透。

**做题家** 是一款原生 SwiftUI 的 iOS 学习 App：**拍照搜题**，本机 OCR 先识别文字，AI Agent 再分步推导、**独立验算**，给出答案、解析和同类题；没听懂可以继续追问。做错的题自动收进错题本，按间隔复习；内置示例题库与思考引导在离线时也能兜底。

[![CI](https://github.com/Mosquito1123/zuotijia/actions/workflows/ci.yml/badge.svg)](https://github.com/Mosquito1123/zuotijia/actions/workflows/ci.yml)

| 首页（拍照搜题） | 解题 | 讲解 |
| --- | --- | --- |
| ![首页](docs/screenshots/home.png) | ![答疑](docs/screenshots/solve.png) | ![讲解](docs/screenshots/explanation.png) |
| **错题本** | **学习报告** | **家长周报** |
| ![错题本](docs/screenshots/mistakes.png) | ![学习报告](docs/screenshots/report.png) | ![家长周报](docs/screenshots/parent-report.png) |

更多截图见 [`docs/screenshots/`](docs/screenshots/)：引导页、练习、检查作业、AI 配置、错题详情、追问对话等。

---

## 1. 为什么是“做题家”

主流作业 App 的完整链路是「拍题 → 批改 → 讲解 → 错题 → 练习 → 报告」。做题家把这条链路做成一个**不靠堆题库、也不靠拍完直接给答案**的独立 App：

```text
# AI 拍照搜题主路径
拍照/相册/手动输入 → 本机 OCR → 确认识别结果（多题可切换）
   → AI 读题（prepare）→ AI 独立验算（verify）
   → 直接看分步解析 / 切换「先自己做一遍」

# 练习与复习闭环
分层提示 → 作答/自查 → 判对错 → 错因归因 → 错题本
   → 间隔复习（1 / 3 / 7 / 14 / 30 天）→ 同类变式 → 连续答对 3 次判定“已掌握”
   → 学习报告 / 家长周报 → 调整「今日计划」
```

- **拍照搜题 Agent**：`识别题目 → 分步推导 → 独立验算 → 讲解 + 同类题`。拍照默认直接给分步解析；也可切换为“先自己做一遍”，再走提示、作答、归因和错题复习。
- **独立验算**：初解之后由“复核老师”再做一次，核对 OCR 是否残缺、答案与步骤是否自洽；发现错误可自动修正，题干不完整时会明确提示需要补拍。
- **先思考，再看懂（练习模式）**：提示一次只给一条；直接看解析也要先确认“卡在哪里”，并自动收录错题。
- **本地优先**：判题、归因、复习调度、今日计划、学习报告全部在本机确定性计算，不联网也能闭环。
- **AI 是增强，不是黑盒**：可接 DeepSeek 或任意 OpenAI 兼容代理；不内置任何密钥；不配置也能完整使用内置题库。
- **全科兜底**：语文、数学、英语、物理、化学、生物、历史、地理、道德与法治、科学，共 10 个学科；内置 17 道原创主问题 + 17 道原创变式作为离线示例与回归测试兜底，**不是完整 K12 题库**。任意学科的其他题目，连接 AI 后都可以拍照搜题、分步解析。
- **对真实用户友好的设计**：采用「现代练习册」设计语言——纸感画布与淡横线、墨蓝主色、钴蓝强调、朱红批改印章与荧光笔重点；衬线数字、活页卡片、下划线页签，拒绝模板化的“AI 味”渐变与圆体堆叠；答错用“再想想 / 需订正”代替刺眼红叉；不排名、不诱导付费；支持深色模式、VoiceOver 标签与 44pt 触控区域。

## 2. 功能闭环

| 模块 | 能做什么 |
| --- | --- |
| **今天** | 拍照搜题 Hero（AI 搜题 Agent）、检查作业/错题本/学习报告快捷入口、今日巩固（到期复习 + 巩固练习 + 开始今日学习）、手动作业清单、近 7 天报告入口 |
| **拍照搜题** | 相机拍照、相册选图、手动输入；本机 Vision OCR 后先确认识别文字（多道题可切题）；AI Agent 分步推导 + 独立验算；默认直接看分步解析，也可切换“先自己做一遍”；支持追问、朗读解析、同类题；未连接 AI 时用内置题库/本地引导兜底 |
| **练习** | 今日练习（到期复习 + 巩固题混合）、只复习到期错题、按学科专项练习（全科卡片）；一组练完给出正确率、用时、需巩固题目，可直接去错题本 |
| **错题本** | 自动收录、按状态（待复习 / 复习中 / 已掌握）与学科筛选、搜索题目/知识点/错因；错题卡片显示错因、掌握进度与下次复习时间；详情页支持重做、调整错因、移除错题、查看作答记录 |
| **检查作业** | 拍照/相册/手动录入一页作业，按题号拆分后逐题核对题干、填写答案，统一批改；内置题精确判题，其他题在连接 AI 后由 AI 批改；错题自动收录并给出初步归因 |
| **报告** | 近 7 天正确率、学习时长、连续学习天数、已掌握错题数；学习节奏柱状图、错因分布环形图、学科掌握条、薄弱知识点与本周小结；生成可分享的周报图片 |
| **家长周报** | 面向家长的一页简报：四项核心数据、值得肯定的地方、可以怎样支持孩子、现阶段关注点、本周小结；可分享文本，在本机生成，不自动发送 |
| **AI 老师** | DeepSeek 直连（Key 存本机钥匙串）或自定义 OpenAI 兼容代理（Key 可留空）；测试连接、保存启用、一键断开并清除密钥；AI 读题、独立验算、批改主观题、自由追问与同类题生成 |
| **我的** | 学习档案编辑、AI 配置（搜题/验算所用的模型）、本地每日提醒、导出 JSON 学习数据、载入演示数据、清空学习记录、重置全部数据、隐私与数据说明、使用条款、意见反馈、关于与声明 |

### 错因归因

- **单题归因**：命中内置常见错误时给出规则判断（例如把 `1/2 + 1/3` 算成 `2/5` → 概念不清）；AI 可给出带置信度的归因建议；**学生始终可以修改**错因并补充说明，之后也能在错题详情里调整。
- **学情归因**：学习报告把未掌握错题的错因与知识点聚合成本周小结和下一步建议；今日计划再用最薄弱的知识点选练习题，形成反馈回路。
- **不贴标签**：错因描述“卡在哪里”（概念不清 / 方法不会 / 计算失误 / 审题遗漏 / 步骤不完整 / 记忆模糊），而不是评价孩子“粗心”或“笨”。

### 间隔复习与掌握

- 首次做错：1 天后复习；
- 之后每答对一次，间隔依次为 3 / 7 / 14 / 30 天；
- 连续答对 3 次标记为「已掌握」，仍保留更长的巩固复习；
- 再次做错则回到「待巩固」，连续答对次数清零。

## 3. AI 老师怎么接

| 模式 | 需要配置 | 能力 |
| --- | --- | --- |
| **本地引导（默认）** | 无 | 内置示例题：完整提示、解析、判题、同类题；其他题目：只给思考脚手架，明确告知没有标准答案，可自查或收录错题；聊天只回答题目自带的常见追问 |
| **DeepSeek 直连** | 自己的 DeepSeek API Key | 任意题目：生成提示/解析/答案类型、主观题批改、错因分析、同类变式、自由追问；默认 `https://api.deepseek.com` + `deepseek-chat` |
| **自定义 / 代理** | Base URL + 模型名（可无 Key） | 任意 OpenAI Chat Completions 兼容服务；支持 `https://host/v1`、`https://host` 或完整 `/chat/completions` 地址。生产环境建议由自有代理保管服务端密钥 |

在 App 内进入 **我的 → AI 老师设置**：

1. 选择服务（DeepSeek / 自定义代理）；
2. 填写 Base URL、模型名与 API Key（DeepSeek Key 可在 [platform.deepseek.com](https://platform.deepseek.com/api_keys) 获取）；
3. 点「测试连接」确认；
4. 点「保存并启用」。

安全细节：

- **不内置任何 API Key**，仓库里也没有密钥或证书；`.env`、`Secrets.xcconfig`、`.secrets/` 等已加入 `.gitignore`。
- API Key 只写入本机 Keychain（`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`，不参与 iCloud 同步），不写入日志、导出文件或聊天记录。
- 切换服务会清空草稿里的 Key，必须重新填写，避免把 A 服务的密钥误发给 B 服务。
- 直连模式下，**题目文字、解析草稿、作答和追问**会发送到你配置的 AI 服务（用于分步解析与独立验算）；题目图片本身不上传，只上传本机 OCR 后的文字。
- 请求使用 HTTPS（仅本机 `localhost` 调试允许 HTTP）；导出、报告、计划等不包含任何 AI 凭据。

## 4. 快速开始

环境要求：macOS + Xcode（项目用 Xcode 27 / iOS 27 模拟器构建与测试，部署目标 iOS 17.0，Swift 5 语言模式）；`XcodeGen` 仅在你修改 `project.yml` 后重新生成工程时需要。

```bash
git clone https://github.com/Mosquito1123/zuotijia.git
cd zuotijia

# 方式一：直接打开已提交的工程
open ZuoTiJia.xcodeproj

# 方式二：改了 project.yml 后重新生成
brew install xcodegen
xcodegen generate
open ZuoTiJia.xcodeproj
```

在 Xcode 里选择 `ZuoTiJia` scheme 和任意 iPhone 模拟器运行即可。真机运行需要在 target 的 Signing & Capabilities 里选择你的 Apple Developer Team；仓库不包含签名证书或团队配置。

**快速体验：** 首次启动完成 3 步引导（年级、每日目标、优先学科）后，进入 **我的 → AI 老师** 配置 DeepSeek Key 或自定义代理，回到 **答疑** 点「拍照搜题」即可体验 AI 分步解析与独立验算；暂不配置也可以点示例题或进入 **我的 → 载入演示数据** 体验离线闭环。

## 5. 测试与验证

```bash
# 1) 核心引擎测试（macOS，63 个测试）
swift test --package-path Packages/ZuoTiJiaCore

# 2) 核心引擎覆盖率
cd Packages/ZuoTiJiaCore
swift test --enable-code-coverage
xcrun llvm-cov report \
  .build/out/Products/Debug/ZuoTiJiaCoreTests.xctest/Contents/MacOS/ZuoTiJiaCoreTests \
  -instr-profile=.build/out/Products/Debug/codecov/default.profdata \
  -ignore-filename-regex='Tests|\.build'

# 3) App 单元测试（39 个测试；使用独立 scheme，不编译 UI 测试）
xcodebuild test -project ZuoTiJia.xcodeproj -scheme ZuoTiJia-Unit \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath .artifacts/DerivedData CODE_SIGNING_ALLOWED=NO

# 4) UI 测试：构建一次后按用例单独运行（Xcode 27 在部分运行结束后会等待 simctl 诊断较久）
xcodebuild build-for-testing -project ZuoTiJia.xcodeproj -scheme ZuoTiJia \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath .artifacts/DerivedData CODE_SIGNING_ALLOWED=NO
xcodebuild test-without-building -project ZuoTiJia.xcodeproj -scheme ZuoTiJia \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath .artifacts/DerivedData \
  -only-testing:ZuoTiJiaUITests/ZuoTiJiaUITests/testOnboardingThenSolveWrongRedoLoop CODE_SIGNING_ALLOWED=NO
# 相册 OCR 用例需要先把示例题图加入模拟器相册：
xcrun simctl addmedia booted docs/samples/ocr-sample.png

# 5) LLM 端到端（先用本地 mock 验证真实 URLSession 链路；真实 DeepSeek 见 docs/TESTING.md）
python3 scripts/mock_llm_server.py --port 8765 --log .artifacts/mock_llm_requests.jsonl &
xcodebuild test-without-building -project ZuoTiJia.xcodeproj -scheme ZuoTiJia \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath .artifacts/DerivedData \
  -only-testing:ZuoTiJiaUITests/LiveAITests/testMockLLMEndToEndFlow
# 真实 DeepSeek（需要你的 Key；.secrets/ 已被 .gitignore 忽略）：
# mkdir -p .secrets && printf '%s' "$DEEPSEEK_API_KEY" > .secrets/deepseek.key && chmod 600 .secrets/deepseek.key
# xcodebuild test-without-building ... -only-testing:ZuoTiJiaUITests/LiveAITests/testLiveDeepSeekEndToEnd
```

实测结果（2026-12-28，iPhone 17 / iOS 27.0 模拟器，Xcode 27）：

| 测试层 | 结果 |
| --- | --- |
| `ZuoTiJiaCore` 单元测试 | **63 通过，0 失败**（含独立验算 verify 解析与修正测试） |
| 核心引擎覆盖率（`llvm-cov`） | 行 **84.89%**、函数 **81.47%**、区域 **93.68%** |
| App 单元测试 `ZuoTiJiaTests` | **39 通过，0 失败**（数据层闭环、演示数据、导出、AI 设置、解题状态机含直接解析模式、作业拆分、本地追问、Vision OCR 4 项） |
| UI 测试 `ZuoTiJiaUITests` | **13 个测试通过**：核心闭环、报告/家长周报、作业检查、本地引导、练习总结、磁盘持久化跨强杀重启、调整错因与移除错题、提醒授权与时间选择器、重置跨重启、JSON 导出与周报图片系统分享面板、**系统相册选图 → OCR → 确认 → 本地引导**、引导页完整无障碍审计、首页点击区域/描述审计 |
| 截图 UI 测试 `ScreenshotUITests` | **3 个测试通过**，产出并刷新了 README 与 `docs/screenshots/` 中的截图（含新首页拍照搜题 Hero 与新版引导页） |
| LLM 端到端 `LiveAITests` | **2 个 mock 用例通过**：① 真实 URLSession 闭环（读题 prepare → 独立验算 verify → 答错 → 批改归因 → 追问 → 同类变式 → 答对完成）；② 直接搜题解析（prepare → verify → 跳过作答直接显示参考答案与同类题入口）；**真实 DeepSeek 用例跳过**：本机没有可用 Key，测试与 `.secrets/deepseek.key` 机制已就绪 |
| 构建验证 | 模拟器 Debug 构建通过；已用 Personal Team 完成 iPhone XR 签名构建、安装与启动（新 UI 与 AI 搜题版本已装入设备） |
| CI | 上一次全绿 run（Core 测试 62、iOS 模拟器构建、App 单元测试 37）：[run 52217150878](https://github.com/Mosquito1123/zuotijia/actions/runs/52217150878)；本轮 AI 搜题改动已在本机完整 `xcodebuild test` 通过，推送后触发新的 CI |

更详细的验证记录、TDD 说明与已知缺口见 [`docs/TESTING.md`](docs/TESTING.md)。

## 6. 工程结构

```text
.
├── ZuoTiJia.xcodeproj/            # 可直接打开的 Xcode 工程（由 project.yml 生成并提交）
├── project.yml                    # XcodeGen 工程定义（App / Unit / UI 测试 / 两个 scheme）
├── Packages/ZuoTiJiaCore/         # 纯 Swift 本地 Swift Package：无 UI、可独立测试
│   ├── Sources/ZuoTiJiaCore/
│   │   ├── Models/                # Subject、ErrorType、Question、Attempt、ProfileSnapshot、TutorAI 协议
│   │   ├── Grading/               # DeterministicGrader（数值/选择/文本判题）、HintLadder、ErrorAttributor
│   │   ├── Learning/              # SpacedRepetitionScheduler、DailyPlanBuilder、ReportCalculator
│   │   ├── Content/               # SeedLibrary、LocalGuideBuilder
│   │   ├── AI/                    # OpenAICompatibleClient、PromptBuilder、AIJSONExtractor、HTTPTransport
│   │   └── Resources/seed_library.json   # 17 道主问题 + 17 道变式，全部原创
│   └── Tests/ZuoTiJiaCoreTests/   # 63 个测试
├── ZuoTiJia/
│   ├── App/                       # ZuoTiJiaApp、RootView、MainTabView、AppModel、AppRouter
│   ├── DesignSystem/              # Theme、Components（纸感背景、活页卡片、印章、下划线页签、进度环、FlowLayout…）
│   ├── Persistence/               # SwiftData 实体、AppStore、DemoData
│   ├── Services/                  # OCRService（Vision）、CameraPicker、SpeechService、NotificationService、AISettings、KeychainStore
│   └── Features/
│       ├── Onboarding/            # 三步引导
│       ├── Home/                  # 今天 + 作业清单 + 检查作业流程
│       ├── Tutor/                 # 答疑入口、确认题目、AI 准备
│       ├── Solve/                 # 解题状态机、归因、自查、解析、同类题
│       ├── Chat/                  # AI 老师 · 小做（追问）
│       ├── Practice/              # 练习中心、练习会话与总结
│       ├── Mistakes/              # 错题本、错题详情、调整错因
│       ├── Report/                # 学习报告、家长周报、分享卡片
│       └── Profile/               # 我的、学习档案、AI 设置、隐私说明、使用条款、关于
├── ZuoTiJiaTests/                 # App 单元测试（39 个，含 Vision OCR 测试）
├── ZuoTiJiaUITests/               # XCUITest 功能/持久化/分享/相册 OCR 测试、LLM 端到端、无障碍审计、截图
├── Support/Info.plist             # 权限文案、启动屏、竖屏 iPhone、导出合规
├── ZuoTiJia/Resources/PrivacyInfo.xcprivacy
├── scripts/mock_llm_server.py     # 仅测试用的本地 OpenAI 兼容 mock LLM（README 端到端验证用）
├── docs/                          # 架构、隐私政策、使用条款、上架清单、测试记录、截图、OCR 示例图
│   └── samples/ocr-sample.png     # 相册 OCR UI 测试用示例题图（simctl addmedia）
├── .github/workflows/ci.yml       # CI：单个 macOS job 运行核心测试 + 模拟器构建 + App 单元测试（有模拟器时）
└── .gitignore
```

### 技术栈

- SwiftUI（iOS 17+，iPhone 竖屏），`@Observable` + `@State`，无第三方运行时依赖；
- SwiftData 本地存储：`ProfileEntity`、`AttemptEntity`、`ProgressEntity`、`HomeworkTaskEntity`、`ChatMessageEntity`；
- Swift Charts（柱状图 + `SectorMark` 环形图）；
- Vision OCR 在本机完成，`PhotosUI` / `UIImagePickerController` 负责选图与拍照，`AVSpeechSynthesizer` 负责朗读解析；
- `UNUserNotificationCenter` 本地每日提醒，默认关闭，主动开启才申请权限；
- `Security` Keychain 保存 API Key；
- `ZuoTiJiaCore` 承载所有可测试的纯逻辑，App 层只做 SwiftUI 与平台集成；
- 所有 AI 网络请求仅走 HTTPS（本机调试地址除外），并严格校验响应结构；AI 返回的 JSON 会先解析校验再入库。

架构细则、状态机与数据流见 [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)。

## 7. 设计说明

- **设计语言：现代练习册**。纸感暖白画布配淡横线与左侧朱红页边线；墨蓝文字、钴蓝主操作、朱红批改印章、荧光笔黄重点；App 图标同步为墨蓝方格底上的活页题卡与钴蓝对勾。
- **字体与层级**：正文与控件使用系统无衬线（苹方 / SF）；标题与数字使用系统衬线（New York 等宽数字），像一本排好版的练习册。全站移除了圆体与重字重堆叠。
- **组件规范**：卡片 14–18pt 圆角、1px 墨线描边、极轻阴影或无阴影；核心内容用“活页卡片”（左侧学科色页边线）；筛选使用下划线式 `PaperTab`；结果用略倾斜的 `CorrectionStamp` 朱批印章表达，不依赖颜色单独传达含义。
- **关键流程**：首页为“AI 搜题封面（拍照搜题）→ 检查作业/错题本/学习报告 → 今日巩固 → 作业清单”；拍照搜题经过“确认题目卡 → 四步 Agent 进度 → 分步解析 + 独立验算 + 同类题”；练习模式为“活页题卡 → 荧光笔提示条 → 错因选择 → 朱批结果页”；错题本为“数字台账 + 下划线筛选 + 活页错题卡”。
- **面向学生**：答错用暖色与“弄懂这一步，就赚到了”等文案；解析顶部始终有掌握进度；提示一次给一条；不展示分数排名、不制造焦虑。
- **面向家长**：只呈现学习行为与可执行的陪伴建议，不给孩子贴标签。
- **无障碍**：语义色板（正文与背景对比度 ≥ 4.5:1，已通过引导页完整的 XCUITest 无障碍审计）；主要按钮 44–54pt；VoiceOver 标签、合并/忽略装饰元素；系统动画遵循“减少动态效果”偏好；首页三列 Hero 统计在超大 Dynamic Type 下会显得拥挤（见已知限制）。

## 8. 已知限制与待完成项

- **真实 DeepSeek 用例尚未跑通真实响应**：本机没有可用 DeepSeek Key，因此 `testLiveDeepSeekEndToEnd` 被跳过；真实 HTTP 链路已由本地 mock LLM 端到端用例验证。把 Key 放入 `.secrets/deepseek.key`（已忽略）后运行该用例即可完成真实模型验证。
- **真机相机与通知送达未验证**：模拟器无相机；自动化已验证相册 OCR、通知授权弹窗与时间选择器、导出/分享面板与分享后的系统界面，但拍照、到点通知实际送达和分享面板内的“存储到文件/存储图像”动作需要在真机/手动回归。
- **真机已验证到安装阶段**：已用 Personal Team 自动登记设备并完成对连接的 iPhone XR（iOS 18.7.12）的签名构建与安装；首次启动需在设备上「设置 → 通用 → VPN 与设备管理」信任开发者证书，之后才能验证真机相机拍题与通知送达。
- **题库不是完整 K12 题库**：内置 10 个学科、17 道主问题 + 17 道变式，只作离线兜底与示例；产品重点已放在 **AI Agent 拍照搜题、分步解析、独立验算与追问**。未配置 AI 时，非内置题只提供思考脚手架，不伪造标准答案；整页检查不会自动识别手写答案，需要逐题填写。
- **独立验算不是绝对正确**：复核老师会重新求解并核对，可降低答案出错概率，但仍可能出错；最终请结合课本与老师讲解核对。
- **AI 内容仅供参考**：直连 DeepSeek 需要你自己的 API Key 与余额；AI 生成的讲解、批改、归因和同类题可能有误；主观题采用“正确 / 需订正 / 需自查”的保守策略。
- **未实现云端后端**：没有账号、CloudKit 同步或远程家长查看；家长周报是本地生成 + 手动分享。生产环境若希望免配置使用 AI，需要自建代理并配置为自定义 Base URL。
- **TestFlight / 上架仍未执行**：仓库已准备隐私清单、权限文案、隐私政策（`docs/PRIVACY.md`，可用 GitHub 链接作为公开 URL）、使用条款（`docs/TERMS.md`）、审核备注、元数据草稿和归档命令，详见 `docs/RELEASE.md`。已使用 Personal Team 对 iPhone XR 完成签名安装，但首次启动仍需在设备上信任开发者证书；TestFlight / App Store 上传仍缺少 App Store Connect 凭据与团队授权；中国区上架还涉及 ICP 备案、教育类 App 备案/资质与生成式 AI 合规，需由你或专业顾问确认。
- **仅简体中文 iPhone 竖屏**；未做 iPad、横屏、多语言；首页三列统计在超大 Dynamic Type 下会显得拥挤。

## 9. 隐私与数据

- 默认不登录、不收集账号或个人隐私，无广告、无统计分析、无追踪 SDK；
- 学习数据存在本机；AI 配置中只有 API Key 进入 Keychain，其余配置进入 UserDefaults；
- 拍照图片仅在本机用于 OCR 与确认页预览，不上传；
- 仅当你主动启用 AI 老师时，题目文字、解析草稿、作答与追问才会发送给你配置的 AI 服务；
- 支持导出 JSON、清空学习记录、重置全部数据；
- 完整隐私政策：[`docs/PRIVACY.md`](docs/PRIVACY.md)；App 内「我的 → 隐私与数据说明」有同步的中文说明。
- 使用条款：[`docs/TERMS.md`](docs/TERMS.md)；App 内「我的 → 使用条款」有同步的中文说明（含 AI 内容边界、未成年人使用与付费说明）。

## 10. 声明

- 本项目是独立产品，与猿辅导、作业帮、玄境 AI（XuanjingAI）等均无关联，也未使用其商标、素材或题库；产品结构参考了主流作业辅导 App 的完整闭环，界面与示例题均为原创。
- 如果你希望在此基础上商用或上架，请先自行完成适用的法规、隐私政策、内容安全与教育资质评估；AI 生成内容请结合课本和老师讲解核对。
- 仓库暂未附带开源许可证；如需以开源方式分发，请先补充合适的 LICENSE。

---

**做题家 v1.0.0** · 把不会的，练成会的。
