# 上架与发布清单（iOS / App Store）

当前状态：**未签名归档已在本机成功（`ARCHIVE SUCCEEDED`）；带签名归档并上传 TestFlight / App Store Connect 尚未执行**。上传需要使用你自己的 Apple Developer 账号与签名团队；本仓库不包含证书、描述文件或团队 ID。

**2026-12-28 核对的上架阻塞项**

- 已用本机 Personal Team（`VJKBSB2H54`）的 `-allowProvisioningDeviceRegistration` 自动登记并完成 iPhone XR（iOS 18.7.12）的签名构建与安装；首次启动仍需在设备上「设置 → 通用 → VPN 与设备管理」信任开发者证书。公司团队证书不代表本 App 已获授权，未擅自使用。
- 本机没有可用的真实 DeepSeek API Key；AI 全链路已用本地 mock LLM 验证，真实 DeepSeek 用例如需执行请放 `.secrets/deepseek.key`（已忽略）。
- 没有 App Store Connect API Key / Transporter 凭据，无法在本机创建 App 记录、归档签名或上传 TestFlight。
- `docs/PRIVACY.md` 与 `docs/TERMS.md` 的公开 URL 与审核备注已就绪；实际提交前请把隐私政策与使用条款地址替换为你正式运营的 URL（可使用 GitHub blob 链接作为起步）。
- 中国区 ICP 备案、教育 App 备案/资质与生成式 AI 合规属于运营主体合规事项，需你或专业顾问确认，不能由代码测试替代。

## 1. 发布前必做

- [ ] 在 `project.yml`（以及重新生成的 `ZuoTiJia.xcodeproj`）中把 `DEVELOPMENT_TEAM` 设为你的 Team ID，把 `PRODUCT_BUNDLE_IDENTIFIER` 改成你在 App Store Connect 注册的 Bundle ID（当前为 `com.mosquito1123.zuotijia`）。
- [ ] 在 App Store Connect 创建 App 记录（名称、主语言简体中文、Bundle ID、SKU）。
- [ ] 准备可公开访问的**隐私政策 URL**：可直接使用  
  `https://github.com/Mosquito1123/zuotijia/blob/main/docs/PRIVACY.md`  
  使用条款：`https://github.com/Mosquito1123/zuotijia/blob/main/docs/TERMS.md`。  
  如面向中国大陆区上架，建议同时放到自有域名并完成备案。
- [ ] 准备**技术支持 URL**：`https://github.com/Mosquito1123/zuotijia/issues`（或你的支持页面）。
- [ ] 在 Xcode 选择 `Any iOS Device (arm64)` → Product → Archive；Organizer 中校验并上传到 TestFlight。
- [ ] 确认 App 图标、启动背景、版本号（`MARKETING_VERSION=1.0.0`，`CURRENT_PROJECT_VERSION=1`）与 `Support/Info.plist` 权限文案为最终版本。
- [ ] 在真机上回归：相机拍题、相册选图、OCR、本地提醒、DeepSeek / 代理连接、分享周报图片、导出 JSON、通知权限流程。
- [ ] 若要面向中国大陆区发布：完成 ICP 备案、教育类 App 备案/资质判断、生成式 AI 服务合规评估（如接入第三方大模型面向公众提供服务）、未成年人保护与内容安全评估。**此类要求请在提交前咨询专业合规意见。**

## 2. 构建与归档命令

```bash
xcodegen generate

# 归档（需要先配置签名团队）
xcodebuild -project ZuoTiJia.xcodeproj -scheme ZuoTiJia \
  -destination 'generic/platform=iOS' \
  -archivePath build/ZuoTiJia.xcarchive \
  -allowProvisioningUpdates archive

# 导出（按需创建 ExportOptions.plist，method 可为 app-store-connect / development）
xcodebuild -exportArchive \
  -archivePath build/ZuoTiJia.xcarchive \
  -exportPath build/export \
  -exportOptionsPlist ExportOptions.plist \
  -allowProvisioningUpdates
```

模拟器构建（无需签名）：

```bash
xcodebuild -project ZuoTiJia.xcodeproj -scheme ZuoTiJia \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath .build/DerivedData build CODE_SIGNING_ALLOWED=NO
```

## 3. App Store Connect 信息草稿

### 3.1 基本信息

| 字段 | 建议值 |
| --- | --- |
| App 名称（30 字符内） | 做题家 - AI 作业辅导 |
| 副标题（30 字符内） | 拍一道题，分步讲透 |
| 主分类 | 教育 |
| 次分类 | 效率（可选） |
| 年龄分级 | 建议至少 12+，按 App Store Connect 问卷如实填写；AI 对话仅围绕学习，但仍可能生成不可预期内容，上架时应有内容审核/举报与屏蔽机制或明确限制 |
| 价格 | 免费（无 App 内购买） |
| 主要语言 | 简体中文 |
| 支持设备 | iPhone（竖屏）；iOS 17.0 及以上 |

**推广文本（170 字符内）**

> 不直接给答案的 AI 作业教练：分层提示、错因归因、错题间隔复习、同类题练到会。全科示例题离线可用，连接 DeepSeek 或自己的代理后任意题目都能问。

**描述（草稿）**

> 做题家是一款本地优先的 AI 作业辅导 App，适合小学高年级到初中的学生，也方便家长了解学习情况。
>
> 【先思考，再看懂】  
> 拍一道题，AI 分步讲透：本机识别文字，AI 分步推导并独立验算，给出答案、解析和同类题；没听懂还能继续追问。也可以切换“先自己做一遍”，走提示、作答、错因归因和错题复习。
>
> 【错题不是终点】  
> 答错或直接看解析前，先确认卡在哪里：概念不清、方法不会、计算失误、审题遗漏、步骤不完整、记忆模糊。错题自动进入错题本，按 1、3、7、14、30 天的节奏复习；连续答对 3 次标记为已掌握，再练同类题巩固。
>
> 【整页作业一起检查】  
> 拍一页作业，按题号拆分后逐题核对题干并填写答案，再统一批改。错题自动收录，并给出初步错因。
>
> 【看得见的进步】  
> 学习报告展示正确率、学习节奏、学科掌握与错因分布；家长周报整理值得肯定的地方和具体的陪伴建议，可一键分享。
>
> 【本地优先，AI 可选】  
> 无需注册账号，不收集个人信息，无广告、无统计追踪。内置全科示例题库与思考引导离线可用；在「我的 → AI 老师」填入自己的 DeepSeek API Key 或自有代理地址后，可对任意题目拍照搜题、分步解析、独立验算、追问与生成同类题；同时支持整页作业检查和学习报告。API Key 只保存在本机钥匙串，照片不上传，只上传本机识别后的文字。
>
> 温馨提示：AI 生成内容仅供参考，请结合课本与老师讲解核对；学习数据默认只保存在本机。

**关键词（100 字符内）**

> 搜题,拍题,AI解题,分步解析,作业检查,错题本,学习报告,复习,听写,口算,初中,小学

### 3.2 截图

使用 iPhone 6.9 英寸（Xcode 27 可用 iPhone 17 Pro Max 模拟器）或 6.5 英寸设备截图，至少 3 张、最多 10 张。`docs/screenshots/` 中的截图来自 iPhone 17（6.3 英寸，1206×2622），可放入 6.3 英寸槽位或重新用 6.9 英寸模拟器截取：

1. 首页：今日专注 + 今日计划
2. 答疑：题目 + 分层提示
3. 归因：差一点，再找找原因
4. 讲解：解题思路 + 参考答案 + 同类题
5. 错题本：自动收录、错因、掌握进度
6. 学习报告：学习节奏 + 错因分布
7. 家长周报：给家长的一周学习简报
8. 检查作业：批改结果
9. 追问：AI 老师对话（搜题解析后可直接围绕当前题目追问）
10. 引导页

本地截图测试会把图片作为 XCTAttachment 保存在 `.xcresult` 中，可用以下命令导出：

```bash
xcrun xcresulttool export attachments --path .artifacts/shotsA.xcresult --output-path .artifacts/attachmentsA
```

### 3.3 App 隐私（App Privacy）建议答案

- **数据收集**：`Data Not Collected`。本 App 不包含分析、广告、崩溃追踪 SDK，不设账号，不向开发者服务器传输数据。
- **追踪**：`NO`；无追踪域名。
- **需注意的边界**：如果用户主动启用 DeepSeek / 自定义代理，题目文字、作答与追问会直接发送给该第三方 AI 服务。请在审核备注中如实说明这一可选功能，并根据你的实际运营模式与法律意见确认 App Privacy 与隐私政策是否需要额外披露。若希望所有用户免配置使用 AI，建议自建代理后端，由后端保管服务端密钥，并在隐私政策中补充后端处理说明。
- **隐私清单**：`ZuoTiJia/Resources/PrivacyInfo.xcprivacy` 已声明无追踪、不收集数据，并声明 `UserDefaults` 的 `CA92.1` 用途；构建时已打包进 App。

### 3.4 审核备注（App Review Notes）草稿

> 1. 本 App 无需登录或账号即可体验全部离线功能。进入后完成 3 步引导，可在「我的 → 载入演示数据」快速生成近 7 天的示例学习记录（也可直接使用“答疑”中的示例题）。
> 2. 相机权限仅用于拍摄题目/作业进行本机 OCR；模拟器没有相机时按钮会禁用，可使用“从相册选”“手动输入题目”或示例作业。
> 3. AI 搜题为可选增强：在「我的 → AI 老师」中填写用户自己的 DeepSeek API Key 或自定义 OpenAI 兼容代理后启用；拍照搜题会先调用模型分步解析，再做一次独立验算（两步都会把题目文字与解析草稿发送给所配置的 AI 服务）。未配置时 App 使用本地引导模式与内置示例题库，不发送任何网络请求。AI 内容可能出错，即使经过独立验算也不能保证 100% 正确，App 内已明确提示仅供参考。审核时如需测试 AI 功能，可在备注中提供测试 Key 或代理地址（请勿把生产密钥硬编码进 App）。
> 4. 通知权限仅在用户主动打开“每日学习提醒”开关时申请，用于本地每日提醒。
> 5. 无 App 内购买、无广告、无账号删除需求；用户可在“我的”中导出或删除全部数据。

## 4. 配置与合规核对

| 项目 | 状态 | 说明 |
| --- | --- | --- |
| App 图标 1024×1024 | ✅ | `ZuoTiJia/Resources/Assets.xcassets/AppIcon.appiconset` |
| 启动屏 | ✅ | `UILaunchScreen` + `LaunchBackground` 颜色（适配深色） |
| 相机权限文案 | ✅ | `NSCameraUsageDescription`（中文、说明仅本机识别与主动选择） |
| 相册权限文案 | 不需要 | 使用 `PhotosPicker`，无需相册读取权限 |
| 麦克风/语音识别权限 | 不需要 | 仅用系统 TTS 朗读解析，不录音 |
| 通知权限 | 运行时申请 | 仅用户打开提醒开关时申请 |
| 出口合规 | ✅ | `ITSAppUsesNonExemptEncryption = false`（仅标准 HTTPS） |
| 隐私清单 | ✅ | `PrivacyInfo.xcprivacy` |
| ATS | ✅ | 不放开公网 HTTP；`NSAllowsLocalNetworking = true` 仅用于本地网络（本机 mock LLM / 本地代理调试），公网 AI 仍要求 HTTPS |
| 硬编码密钥 | ✅ 无 | 仓库无 `.env`/`xcuserdata`；`.gitignore` 覆盖常见密钥文件 |
| 第三方 SDK | ✅ 无 | 无运行时第三方依赖 |
| App Store 隐私政策 URL | ⬜ 待你配置 | 可使用 `docs/PRIVACY.md` 的 GitHub 链接 |
| 签名 / 归档 / 上传 | ⬜ 待你执行 | 需要 Apple Developer 账号与团队 |
| 真机回归 | ⬜ 建议执行 | 相机、通知、真实 AI Key、分享面板 |
| 中国区备案与资质 | ⬜ 如适用 | ICP、教育 App 备案、生成式 AI 合规等 |

## 5. 版本记录

### 1.0.0（1）

- 首个版本：三步引导、拍照搜题 Agent（本机 OCR → AI 分步推导 → 独立验算 → 直接解析/同类题/追问）、AI 直接解析与“先自己做一遍”切换、分层提示、确定性判题、错因归因、同类变式、错题本与间隔复习、练习中心、整页作业检查、学习报告与可分享周报图片、家长周报、AI 老师（DeepSeek / 自定义代理）、每日本地提醒、学习数据导出/清空/重置、使用条款与隐私说明、深色模式与无障碍优化。
- 内置全科原创示例题库：10 个学科、17 道主问题 + 17 道变式。
