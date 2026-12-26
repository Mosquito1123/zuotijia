# 做题家 · AI 作业教练

> 不只是答案，是下一次自己做对。

**做题家** 是一款原生 SwiftUI 的 iOS 作业辅导 App：先让学生自己试一步，再给分层提示；做错后先确认错因，再自动收进错题本，按间隔复习，最后用同类题练到真正掌握。**离线也能完整闭环**，连接 AI 老师后可以讲解任意学科的题目。

[![CI](https://github.com/Mosquito1123/zuotijia/actions/workflows/ci.yml/badge.svg)](https://github.com/Mosquito1123/zuotijia/actions/workflows/ci.yml)

| 首页 | 答疑 | 讲解 |
| --- | --- | --- |
| ![首页](docs/screenshots/home.png) | ![答疑](docs/screenshots/solve.png) | ![讲解](docs/screenshots/explanation.png) |
| **错题本** | **学习报告** | **家长周报** |
| ![错题本](docs/screenshots/mistakes.png) | ![学习报告](docs/screenshots/report.png) | ![家长周报](docs/screenshots/parent-report.png) |

更多截图见 [`docs/screenshots/`](docs/screenshots/)：引导页、练习、检查作业、AI 配置、错题详情、追问对话等。

---

## 1. 为什么是“做题家”

主流作业 App 的完整链路是「拍题 → 批改 → 讲解 → 错题 → 练习 → 报告」。做题家把这条链路做成一个**不靠堆题库、也不靠拍完直接给答案**的独立 App：

```text
拍照/输入 → 确认识别结果 → 分层提示 → 作答/自查 → 判对错
   → 错因归因 → 自动进入错题本 → 间隔复习（1 / 3 / 7 / 14 / 30 天）
   → 同类变式 → 连续答对 3 次判定“已掌握”
   → 学习报告 / 家长周报 → 调整「今日计划」
```

- **先思考，再看懂**：提示一次只给一条；直接看解析也要先确认“卡在哪里”，并自动收录错题。
- **本地优先**：判题、归因、复习调度、今日计划、学习报告全部在本机确定性计算，不联网也能闭环。
- **AI 是增强，不是黑盒**：可接 DeepSeek 或任意 OpenAI 兼容代理；不内置任何密钥；不配置也能完整使用内置题库。
- **全科目录**：语文、数学、英语、物理、化学、生物、历史、地理、道德与法治、科学，共 10 个学科；内置 17 道原创主问题 + 17 道原创变式，覆盖全部学科（数学 5 组，其余学科各 1–2 组）。任意学科的其他题目在连接 AI 后都可以问。
- **对真实用户友好**：清新、有层次感的学生向界面；错误用“再想想 / 需订正”代替刺眼红叉；不排名、不诱导付费；支持深色模式、VoiceOver 标签与 44pt 触控区域。

## 2. 功能闭环

| 模块 | 能做什么 |
| --- | --- |
| **今天** | 今日专注卡片、学习进度环、到期复习数、巩固练习数、三大快捷入口、AI 规划的两步计划（先复习到期错题，再练薄弱知识点）、手动作业清单、近 7 天报告入口 |
| **答疑** | 拍照（VisionKit / 相机）、相册选择、手动输入、示例题；本机 Vision OCR 后先确认/修改题目；匹配内置题库或调用 AI 老师；分层提示、作答、判分、逐步解析、朗读解析、继续追问 |
| **练习** | 今日练习（到期复习 + 巩固题混合）、只复习到期错题、按学科专项练习（全科卡片）；一组练完给出正确率、用时、需巩固题目，可直接去错题本 |
| **错题本** | 自动收录、按状态（待复习 / 复习中 / 已掌握）与学科筛选、搜索题目/知识点/错因；错题卡片显示错因、掌握进度与下次复习时间；详情页支持重做、调整错因、移除错题、查看作答记录 |
| **检查作业** | 拍照/相册/手动录入一页作业，按题号拆分后逐题核对题干、填写答案，统一批改；内置题精确判题，其他题在连接 AI 后由 AI 批改；错题自动收录并给出初步归因 |
| **报告** | 近 7 天正确率、学习时长、连续学习天数、已掌握错题数；学习节奏柱状图、错因分布环形图、学科掌握条、薄弱知识点与本周小结；生成可分享的周报图片 |
| **家长周报** | 面向家长的一页简报：四项核心数据、值得肯定的地方、可以怎样支持孩子、现阶段关注点、本周小结；可分享文本，在本机生成，不自动发送 |
| **AI 老师** | DeepSeek 直连（Key 存本机钥匙串）或自定义 OpenAI 兼容代理（Key 可留空）；测试连接、保存启用、一键断开并清除密钥；AI 准备题目、批改主观题与自由追问 |
| **我的** | 学习档案编辑、AI 配置、本地每日提醒、导出 JSON 学习数据、载入演示数据、清空学习记录、重置全部数据、隐私说明、关于与声明 |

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

- **不内置任何 API Key**，仓库里也没有密钥或证书；`.env`、`Secrets.xcconfig` 等已加入 `.gitignore`。
- API Key 只写入本机 Keychain（`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`，不参与 iCloud 同步），不写入日志、导出文件或聊天记录。
- 切换服务会清空草稿里的 Key，必须重新填写，避免把 A 服务的密钥误发给 B 服务。
- 直连模式下，**题目文字、作答和追问**会发送到你配置的 AI 服务；题目图片本身不上传，只上传本机 OCR 后的文字。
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

**快速体验：** 首次启动完成 3 步引导（年级、每日目标、优先学科）后，进入 **我的 → 载入演示数据**，会生成一组近 7 天的学习记录，首页、错题本、练习、报告与家长周报立即有内容；也可以直接进「答疑」点示例题。

## 5. 测试与验证

```bash
# 1) 核心引擎测试（macOS，62 个测试）
swift test --package-path Packages/ZuoTiJiaCore

# 2) 核心引擎覆盖率
cd Packages/ZuoTiJiaCore
swift test --enable-code-coverage
xcrun llvm-cov report \
  .build/out/Products/Debug/ZuoTiJiaCoreTests.xctest/Contents/MacOS/ZuoTiJiaCoreTests \
  -instr-profile=.build/out/Products/Debug/codecov/default.profdata \
  -ignore-filename-regex='Tests|\.build'

# 3) App 单元测试（33 个测试；使用独立 scheme，不编译 UI 测试）
xcodebuild test -project ZuoTiJia.xcodeproj -scheme ZuoTiJia-Unit \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath .artifacts/DerivedData CODE_SIGNING_ALLOWED=NO

# 4) UI 测试（核心闭环、报告、家长周报、作业批改、本地引导、无障碍审计、截图）
xcodebuild test -project ZuoTiJia.xcodeproj -scheme ZuoTiJia \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath .artifacts/DerivedData \
  -only-testing:ZuoTiJiaUITests CODE_SIGNING_ALLOWED=NO
```

实测结果（2026-12-26，iPhone 17 / iOS 27.0 模拟器，Xcode 27）：

| 测试层 | 结果 |
| --- | --- |
| `ZuoTiJiaCore` 单元测试 | **62 通过，0 失败** |
| 核心引擎覆盖率（`llvm-cov`） | 行 **93.80%**、函数 **83.09%**、区域 **85.81%** |
| App 单元测试 `ZuoTiJiaTests` | **33 通过，0 失败**（数据层闭环、演示数据、导出、AI 设置、解题状态机、作业拆分、本地追问） |
| UI 测试 `ZuoTiJiaUITests` | **7 个测试通过**：引导 → 答错 → 归因 → 错题本 → 重做答对；演示数据 → 学习报告 → 家长周报；示例作业批改并自动收录 2 道错题；无 AI 时手动输入进入本地引导；生物学科专项练习两题全部答对并出现总结；引导页完整无障碍审计；首页点击区域/描述审计 |
| 截图 UI 测试 `ScreenshotUITests` | **3 个测试通过**，产出了 README 与 `docs/screenshots/` 中的全部截图 |
| 构建验证 | 模拟器 Debug 构建通过；`Release` / `generic/platform=iOS` 未签名构建 **BUILD SUCCEEDED**（带签名归档与上传需你的 Apple Developer 账号） |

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
│   └── Tests/ZuoTiJiaCoreTests/   # 62 个测试
├── ZuoTiJia/
│   ├── App/                       # ZuoTiJiaApp、RootView、MainTabView、AppModel、AppRouter
│   ├── DesignSystem/              # Theme、Components（卡片、按钮、进度环、FlowLayout、结果徽章…）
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
│       └── Profile/               # 我的、学习档案、AI 设置、隐私说明、关于
├── ZuoTiJiaTests/                 # App 单元测试（33 个）
├── ZuoTiJiaUITests/               # XCUITest 功能测试、无障碍审计、截图测试
├── Support/Info.plist             # 权限文案、启动屏、竖屏 iPhone、导出合规
├── ZuoTiJia/Resources/PrivacyInfo.xcprivacy
├── docs/                          # 架构、隐私政策、上架清单、测试记录、截图
├── .github/workflows/ci.yml       # CI：核心测试 + 模拟器构建 + App 单元测试（有模拟器时）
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

- **关键词**：清新、安静、有层次；深松石绿 + 暖白画布 + 晨光橙点缀；深色模式采用独立色板而不是简单反色。
- **视觉层次**：品牌渐变 Hero 卡片 + 大量留白 + 28pt 圆角卡片；关键数字使用圆体重量级字重；装饰弧线与暖光只出现在 Hero 区域，不干扰内容。
- **面向学生**：答错用暖橙与“弄懂这一步，就赚到了”等文案；解析顶部始终有掌握进度；提示一次给一条；不展示分数排名、不制造焦虑。
- **面向家长**：只呈现学习行为与可执行的陪伴建议，不给孩子贴标签。
- **无障碍**：语义色板（正文与背景对比度 ≥ 4.5:1，已通过引导页完整的 XCUITest 无障碍审计）；主要按钮 44–54pt；VoiceOver 标签、合并/忽略装饰元素；系统动画遵循“减少动态效果”偏好；首页三列 Hero 统计在超大 Dynamic Type 下会显得拥挤（见已知限制）。

## 8. 已知限制（诚实边界）

- **内置题库是原创示例库，不是猿辅导/作业帮量级的题库**：10 个学科共 17 道主问题 + 17 道变式；没有内置题时，离线只提供思考脚手架，不伪造标准答案。
- **整页检查不自动识别手写答案**：OCR 负责识别题目文字并按题号拆分（题号、`（1）`、`第 3 题` 等格式），答案需要学生在确认页逐题填写；手写公式、图形题、跨栏排版识别效果有限，需要人工核对。
- **AI 直连模式需要用户自己的 API Key 与余额**：AI 生成的讲解、批改和同类题仅供参考，可能有误；主观题批改采用“正确 / 需订正 / 需自查”的保守策略。
- **未实现真实云端后端**：没有账号系统、CloudKit 同步、远程家长查看；家长周报通过系统分享面板手动分享。生产环境若想让所有用户免配置使用 AI，需要自建代理并替换自定义 Base URL。
- **仅简体中文 iPhone 界面**：部署目标 iOS 17；在 Xcode 27 / iOS 27 模拟器上完成构建与测试，未在旧版系统与真机上逐一回归。
- **上架未执行**：仓库已准备隐私清单、权限文案、App Store 上架清单与发布说明，但没有 Apple Developer 团队签名、App Store Connect 记录与审核素材，也没有实际上传 App Store；中国区上架还涉及 ICP 备案、教育类 App 备案/资质等合规事项。见 [`docs/RELEASE.md`](docs/RELEASE.md)。

## 9. 隐私与数据

- 默认不登录、不收集账号或个人隐私，无广告、无统计分析、无追踪 SDK；
- 学习数据存在本机；AI 配置中只有 API Key 进入 Keychain，其余配置进入 UserDefaults；
- 拍照图片仅在本机用于 OCR 与确认页预览，不上传；
- 仅当你主动启用 AI 老师时，题目文字、作答与追问才会发送给你配置的 AI 服务；
- 支持导出 JSON、清空学习记录、重置全部数据；
- 完整隐私政策：[`docs/PRIVACY.md`](docs/PRIVACY.md)；App 内「我的 → 隐私与数据说明」有同步的中文说明。

## 10. 声明

- 本项目是独立产品，与猿辅导、作业帮、玄境 AI（XuanjingAI）等均无关联，也未使用其商标、素材或题库；产品结构参考了主流作业辅导 App 的完整闭环，界面与示例题均为原创。
- 如果你希望在此基础上商用或上架，请先自行完成适用的法规、隐私政策、内容安全与教育资质评估；AI 生成内容请结合课本和老师讲解核对。
- 仓库暂未附带开源许可证；如需以开源方式分发，请先补充合适的 LICENSE。

---

**做题家 v1.0.0** · 把不会的，练成会的。
