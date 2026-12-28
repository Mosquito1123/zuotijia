import SwiftUI
import ZuoTiJiaCore

struct PrivacyView: View {
    @Environment(\.dismiss) private var dismiss

    private let updatedAt = "2026 年 12 月"

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: 0) {
                TopBar(
                    title: "隐私与数据说明",
                    subtitle: "本地优先 · 不追踪 · 可删除",
                    leadingIcon: "chevron.left",
                    leadingLabel: "返回",
                    onLeading: { dismiss() }
                )
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        introCard
                        sectionCard(
                            icon: "iphone",
                            tint: AppTheme.brand,
                            soft: AppTheme.brandSoft,
                            title: "默认不联网收集",
                            paragraphs: [
                                "做题家无需注册账号，也不包含广告、统计分析或追踪 SDK。学习档案、作答记录、错题、作业清单和 AI 对话都保存在你的设备本地。",
                                "不主动收集真实姓名、学校、电话、住址等个人隐私；学习档案里的称呼由你自己决定，最多 16 个字。"
                            ]
                        )
                        sectionCard(
                            icon: "key",
                            tint: AppTheme.sky,
                            soft: AppTheme.skySoft,
                            title: "什么时候会联网",
                            paragraphs: [
                                "只有你在「我的 → AI 老师」里配置并启用 DeepSeek 或自定义代理后，App 才会把题目文字、解析草稿、你的作答和追问发送给你配置的 AI 服务，用来分步解析、独立验算、生成提示与错因分析、同类题和对话回复。",
                                "拍照识别（OCR）在本机完成，原始照片不会上传；内置题库的判题、复习调度、学习计划和报告都在本机计算，不需要联网。",
                                "第三方 AI 服务如何处理请求，适用该服务商自己的隐私政策与服务条款。你可以随时断开 AI 老师，恢复为完全离线的本地引导模式。"
                            ]
                        )
                        sectionCard(
                            icon: "lock",
                            tint: AppTheme.sky,
                            soft: AppTheme.skySoft,
                            title: "API Key 怎么保存",
                            paragraphs: [
                                "你填写的 API Key 只保存在本机钥匙串（Keychain），仅本机可用、不参与 iCloud 同步；不会写入代码、日志、学习数据导出文件或仓库。",
                                "点「断开并清除密钥」或「重置全部数据」会删除钥匙串中的 API Key。如果使用自己的代理，可以把服务端密钥放在代理里，App 中无需填写。"
                            ]
                        )
                        sectionCard(
                            icon: "bell",
                            tint: AppTheme.sunInk,
                            soft: AppTheme.sunSoft,
                            title: "学习提醒",
                            paragraphs: [
                                "每日学习提醒使用本地通知，默认关闭。只有你主动打开开关时才会申请通知权限，随时可以关闭或修改时间；提醒内容不包含任何学习数据。"
                            ]
                        )
                        sectionCard(
                            icon: "square.and.arrow.up",
                            tint: AppTheme.brand,
                            soft: AppTheme.brandSoft,
                            title: "你可以怎么管理数据",
                            paragraphs: [
                                "导出学习数据：生成 JSON 文件（包含学习档案、作答、错题、作业清单和 AI 对话，不包含 API Key），只有你主动分享时才会离开设备。",
                                "清空学习记录：删除作答、错题、作业清单和对话，保留学习档案与设置。",
                                "重置全部数据：删除全部学习数据、学习档案、AI 配置与提醒设置，并回到首次使用的引导页。",
                                "删除 App 会移除 App 沙盒内的本地数据；为确保钥匙串中的 API Key 被清除，请在删除前先执行「重置全部数据」。"
                            ]
                        )
                        sectionCard(
                            icon: "heart",
                            tint: AppTheme.coral,
                            soft: AppTheme.coralSoft,
                            title: "对学生的保护",
                            paragraphs: [
                                "不展示排名、不制造分数焦虑、不做诱导付费；错因归因用于帮助找到下一步行动，不给孩子贴标签。",
                                "AI 生成的解析、批改和同类题仅供参考，可能存在错误或遗漏，请结合课本、老师的讲解核对。遇到不确定的批改结果，以课堂知识为准。"
                            ]
                        )
                        InlineNotice(
                            text: "本说明是 App 内的简要版本。完整的隐私政策文本随仓库发布：github.com/Mosquito1123/zuotijia/blob/main/docs/PRIVACY.md。如对隐私有疑问，可以通过仓库的 Issues 联系我们。",
                            icon: "doc.text",
                            tone: .info
                        )
                        Text("最后更新：\(updatedAt)")
                            .font(.app(.caption))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 4)
                    .padding(.bottom, 34)
                }
                .scrollIndicators(.hidden)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private var introCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Eyebrow(text: "隐私承诺", tint: AppTheme.brand)
            Text("你的学习数据，\n由你掌握。")
                .font(.display(.title, weight: .bold))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(2)
            Text("做题家采用本地优先的设计：能在设备上完成的事，就不上传；需要 AI 能力时，由你决定连接哪个服务。")
                .font(.app(.subheadline))
                .foregroundStyle(AppTheme.inkSecondary)
                .lineSpacing(2.5)
                .fixedSize(horizontal: false, vertical: true)
        }
        .surfaceCard(padding: 18, radius: 16, fill: AppTheme.brandSoft.opacity(0.7), shadow: false)
    }

    private func sectionCard(icon: String, tint: Color, soft: Color, title: String, paragraphs: [String]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 32, height: 32)
                    .background(soft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text(title)
                    .font(.display(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Spacer(minLength: 0)
            }
            ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, paragraph in
                Text(paragraph)
                    .font(.app(.subheadline))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .surfaceCard(padding: 16, radius: 16, shadow: false)
    }
}

struct TermsView: View {
    @Environment(\.dismiss) private var dismiss

    private let updatedAt = "2026 年 12 月"

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: 0) {
                TopBar(
                    title: "使用条款",
                    subtitle: "服务边界 · AI 内容 · 未成年人使用",
                    leadingIcon: "chevron.left",
                    leadingLabel: "返回",
                    onLeading: { dismiss() }
                )
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 8) {
                            Eyebrow(text: "使用前请了解", tint: AppTheme.brand)
                            Text("做题家是一个\n学习辅助工具。")
                                .font(.display(.title, weight: .bold))
                                .foregroundStyle(AppTheme.ink)
                                .lineSpacing(2)
                            Text("使用本 App 即表示你同意以下约定。如果你是未成年人，请在监护人知情并同意的情况下使用。")
                                .font(.app(.subheadline))
                                .foregroundStyle(AppTheme.inkSecondary)
                                .lineSpacing(2.5)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .surfaceCard(padding: 18, radius: 16, fill: AppTheme.brandSoft.opacity(0.7), shadow: false)

                        termsCard(
                            icon: "book",
                            tint: AppTheme.brand,
                            soft: AppTheme.brandSoft,
                            title: "服务说明",
                            paragraphs: [
                                "做题家提供拍照搜题、分步解析与独立验算、作业检查、错因归因、间隔复习与学习报告等功能。内置题库、学习计划与报告都在本机计算。",
                                "当前版本不收取任何费用，也不含广告、自动续费或隐藏扣费。若未来增加付费功能，会在购买前明确说明价格、内容与取消方式，并由你主动确认。"
                            ]
                        )
                        termsCard(
                            icon: "exclamationmark.triangle",
                            tint: AppTheme.sunInk,
                            soft: AppTheme.sunSoft,
                            title: "AI 内容的边界",
                            paragraphs: [
                                "AI 老师生成的提示、讲解、批改、错因分析和同类题可能存在错误、遗漏或与课堂要求不一致的地方；即使经过独立验算，也不能保证 100% 正确。内容仅供学习参考，不构成标准答案，也不能替代教师教学。",
                                "遇到不确定的批改或讲解，请以课本、老师的讲解为准。不要把 AI 用于考试作弊或代替独立完成作业。"
                            ]
                        )
                        termsCard(
                            icon: "person",
                            tint: AppTheme.sky,
                            soft: AppTheme.skySoft,
                            title: "你的责任",
                            paragraphs: [
                                "妥善保管你填写的 API Key 与设备。使用自定义代理或第三方 AI 服务时，需要遵守该服务商的条款与所在地法律法规。",
                                "不要输入与学习无关的敏感个人信息（如身份证号、银行卡号、他人隐私）。"
                            ]
                        )
                        termsCard(
                            icon: "lock",
                            tint: AppTheme.sky,
                            soft: AppTheme.skySoft,
                            title: "数据与终止",
                            paragraphs: [
                                "你可以随时在「我的」中导出、清空或重置数据，或断开 AI 老师。删除 App 会移除 App 沙盒内的本地数据。",
                                "我们保留在合理范围内更新本条款与 App 功能的权利；重大变更会在 App 内说明。"
                            ]
                        )
                        termsCard(
                            icon: "heart",
                            tint: AppTheme.coral,
                            soft: AppTheme.coralSoft,
                            title: "给学生的提醒",
                            paragraphs: [
                                "做题家不展示排名、不制造分数焦虑。错题与正确率只是帮助你找到下一步的工具，不定义你的能力。",
                                "如果学习压力持续影响睡眠或情绪，请及时和家长、老师或专业人士沟通。"
                            ]
                        )
                        InlineNotice(
                            text: "如对本条款有疑问，可以通过仓库 Issues 联系我们：github.com/Mosquito1123/zuotijia/issues。",
                            icon: "envelope",
                            tone: .info
                        )
                        Text("最后更新：\(updatedAt)")
                            .font(.app(.caption))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 4)
                    .padding(.bottom, 34)
                }
                .scrollIndicators(.hidden)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private func termsCard(icon: String, tint: Color, soft: Color, title: String, paragraphs: [String]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 32, height: 32)
                    .background(soft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text(title)
                    .font(.display(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Spacer(minLength: 0)
            }
            ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, paragraph in
                Text(paragraph)
                    .font(.app(.subheadline))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .surfaceCard(padding: 16, radius: 16, shadow: false)
    }
}

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: 0) {
                TopBar(
                    title: "关于做题家",
                    subtitle: "v1.0.0",
                    leadingIcon: "chevron.left",
                    leadingLabel: "返回",
                    onLeading: { dismiss() }
                )
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        heroCard
                        principleCard
                        techCard
                        disclaimerCard
                        Link(destination: URL(string: "https://github.com/Mosquito1123/zuotijia")!) {
                            HStack(spacing: 12) {
                                Image(systemName: "chevron.left.forwardslash.chevron.right")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(AppTheme.ink)
                                    .frame(width: 34, height: 34)
                                    .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("开源仓库")
                                        .font(.app(.subheadline, weight: .semibold))
                                        .foregroundStyle(AppTheme.ink)
                                    Text("github.com/Mosquito1123/zuotijia")
                                        .font(.app(.caption))
                                        .foregroundStyle(AppTheme.inkSecondary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                }
                                Spacer(minLength: 6)
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(AppTheme.inkTertiary)
                            }
                            .surfaceCard(padding: 14, radius: 14, shadow: false)
                            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(PressableStyle(scale: 0.98))
                        .accessibilityIdentifier("about.repository")

                        Text("把不会的，练成会的。")
                            .font(.display(.footnote, weight: .semibold))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 2)
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 4)
                    .padding(.bottom, 34)
                }
                .scrollIndicators(.hidden)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private var heroCard: some View {
        VStack(spacing: 10) {
            BrandMark(size: 64)
            Text("做题家")
                .font(.display(.title, weight: .bold))
                .foregroundStyle(AppTheme.ink)
            Text("作业教练 · 先思考，再讲解，练到会")
                .font(.app(.subheadline, weight: .medium))
                .foregroundStyle(AppTheme.inkSecondary)
                .multilineTextAlignment(.center)
            HStack(spacing: 7) {
                Pill(text: "v1.0.0", icon: "app.badge", foreground: AppTheme.ink, background: AppTheme.canvas)
                Pill(text: "iPhone · iOS 17+", icon: "iphone", foreground: AppTheme.ink, background: AppTheme.canvas)
            }
        }
        .frame(maxWidth: .infinity)
        .surfaceCard(padding: 22, radius: 18, shadow: false)
    }

    private var principleCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("我们相信什么")
                .font(.display(.headline, weight: .bold))
                .foregroundStyle(AppTheme.ink)
            bullet("拍照搜题直接给分步解析，解完再做一次独立验算；练习模式仍然先给分层提示，让学生自己试一步。")
            bullet("错题不是失败记录，而是下一次复习的地图：自动收录、间隔复习、同类题巩固，直到真正掌握。")
            bullet("学习数据默认留在本机；不排名、不制造焦虑、不把“粗心”当成万能解释。")
            Text("产品结构参考了主流作业辅导 App 的完整闭环，界面和题目内容均为原创；与猿辅导、作业帮、玄境 AI 等产品无关联，也未使用其商标、素材或题库。")
                .font(.app(.caption))
                .foregroundStyle(AppTheme.inkSecondary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 2)
        }
        .surfaceCard(padding: 16, radius: 16, shadow: false)
    }

    private var techCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("技术与内容")
                .font(.display(.headline, weight: .bold))
                .foregroundStyle(AppTheme.ink)
            bullet("原生 SwiftUI + SwiftData，iOS 17 及以上；无第三方运行时依赖。")
            bullet("本地核心引擎负责判题、错因归因、间隔复习、今日计划与学习报告，离线也能完整闭环。")
            bullet("内置原创题库覆盖 10 个学科，每题配有提示、步骤和同类变式；拍照识别使用系统 Vision，在本机完成。连接 AI 老师后，任意题目都能分步解析、独立验算并生成同类题。")
            bullet("可选连接 DeepSeek 或任意 OpenAI 兼容代理；不内置任何 API Key，生产环境建议使用自有代理。")
        }
        .surfaceCard(padding: 16, radius: 16, shadow: false)
    }

    private var disclaimerCard: some View {
        InlineNotice(
            text: "AI 老师是学习助手，不是真人教师，也不能替代课堂教学。AI 生成的讲解、批改和同类题可能存在错误或遗漏，请结合课本与老师的要求核对；如发现明显错误，欢迎通过仓库 Issues 反馈。",
            icon: "exclamationmark.triangle",
            tone: .warm
        )
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: "checkmark")
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(AppTheme.brand)
                .frame(width: 18, height: 18)
                .background(AppTheme.brandSoft, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                .padding(.top, 2)
            Text(text)
                .font(.app(.subheadline))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(2.5)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}
