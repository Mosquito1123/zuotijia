import SwiftUI
import ZuoTiJiaCore

struct TutorLandingView: View {
    @Environment(AppModel.self) private var app

    private var samples: [Question] {
        ["math-fraction-add", "physics-speed", "chinese-idiom", "english-present-simple"]
            .compactMap { app.library.question(id: $0) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 26) {
                        header
                        heroCard
                        stepsCard
                        samplesSection
                        aiCard
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 10)
                    .padding(.bottom, 36)
                }
                .scrollIndicators(.hidden)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("答疑")
                    .font(.display(.largeTitle, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("不只是给答案，是陪你想明白。")
                    .font(.app(.footnote, weight: .medium))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            Spacer(minLength: 8)
            Button {
                app.router.selectedTab = .profile
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(app.isAIConnected ? AppTheme.brand : AppTheme.sun)
                        .frame(width: 7, height: 7)
                    Text(app.isAIConnected ? "AI 已连接" : "本地引导")
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .frame(height: 44)
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(AppTheme.stroke, lineWidth: 1)
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.95))
            .accessibilityLabel("当前模式：\(app.aiModeLabel)")
            .accessibilityIdentifier("tutor.aiStatus")
        }
    }

    private var heroCard: some View {
        ZStack(alignment: .topLeading) {
            AppTheme.heroGradient
            HeroContours()
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 6) {
                    Image(systemName: "viewfinder")
                        .font(.system(size: 11, weight: .bold))
                    Text("拍照搜题 / 分步解析 / 独立验算")
                        .font(.app(.caption, weight: .semibold))
                        .tracking(0.8)
                }
                .foregroundStyle(.white.opacity(0.92))

                Text("拍一下，\nAI 分步解。")
                    .font(.display(.largeTitle, weight: .bold))
                    .foregroundStyle(.white)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)

                Rectangle()
                    .fill(AppTheme.highlighter)
                    .frame(width: 76, height: 5)

                Text("拍下题目照片，本机先识别文字；AI 老师会梳理条件、分步推导，再做一次独立验算，还能一直追问到懂、出同类题。")
                    .font(.app(.subheadline))
                    .foregroundStyle(.white.opacity(0.84))
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                PrimaryButton("拍照搜题", icon: "camera.viewfinder", kind: .hero, testID: "tutor.entry") {
                    app.startTutor()
                }
                .padding(.top, 2)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: AppTheme.shadow.opacity(0.18), radius: 14, x: 0, y: 8)
    }

    private var stepsCard: some View {
        VStack(spacing: 0) {
            stepRow(number: "01", icon: "camera.viewfinder", title: "拍照识别", detail: "本机 OCR 先识别文字，可对照照片修改")
            Hairline()
            stepRow(number: "02", icon: "list.number", title: "分步推导", detail: "AI 拆解条件，一步步讲清为什么这么做")
            Hairline()
            stepRow(number: "03", icon: "checkmark.seal", title: "独立验算", detail: "换一个思路重新核对，尽量拦住算错的答案")
            Hairline()
            stepRow(number: "04", icon: "bubble.left.and.bubble.right", title: "追问到懂", detail: "没听懂就接着问，再做一道同类题")
        }
        .surfaceCard(padding: 4, radius: 16, shadow: false)
    }

    private func stepRow(number: String, icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Text(number)
                .font(.display(.footnote, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(AppTheme.inkTertiary)
                .frame(width: 26, alignment: .leading)
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AppTheme.brand)
                .frame(width: 32, height: 32)
                .background(AppTheme.brandSoft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                Text(detail)
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private var samplesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "没带题目？从题库选一道", subtitle: "内置全科题库，离线也能走完整个学习闭环。")
            VStack(spacing: 10) {
                ForEach(samples) { question in
                    SampleQuestionCard(question: question) {
                        app.startTutor(question: question)
                    }
                    .accessibilityIdentifier("sample.\(question.id)")
                }
            }
        }
    }

    private var aiCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Rectangle()
                .fill(app.isAIConnected ? AppTheme.brand : AppTheme.sun)
                .frame(width: 3)
            VStack(alignment: .leading, spacing: 10) {
                Text(app.isAIConnected ? "AI 搜题已就绪" : "连接 AI 老师，拍照就能分步解题")
                    .font(.display(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text(app.isAIConnected
                     ? "\(app.aiModeLabel)。拍任意题目，AI 会分步推导、独立验算，生成讲解、错因分析和同类题。"
                     : "当前是本地引导模式：内置题库可以完整学习，其他题目只给思考提示。连接 DeepSeek 或自己的代理后，任意题目都能拍照搜题、分步解析。")
                    .font(.app(.footnote))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineSpacing(2.5)
                    .fixedSize(horizontal: false, vertical: true)
                if !app.isAIConnected {
                    Button {
                        app.router.selectedTab = .profile
                    } label: {
                        HStack(spacing: 4) {
                            Text("连接 AI 老师（可选）")
                            Image(systemName: "arrow.right")
                                .font(.system(size: 10, weight: .bold))
                        }
                        .font(.app(.footnote, weight: .semibold))
                        .foregroundStyle(AppTheme.brand)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle(scale: 0.96))
                    .accessibilityIdentifier("tutor.connectAI")
                }
            }
        }
        .padding(.vertical, 16)
        .padding(.trailing, 16)
        .padding(.leading, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(AppTheme.stroke, lineWidth: 1)
        )
    }
}

private struct SampleQuestionCard: View {
    let question: Question
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                Rectangle()
                    .fill(question.subject.tint)
                    .frame(width: 3)
                    .padding(.vertical, 2)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        SubjectBadge(subject: question.subject)
                        Text(question.difficultyLabel)
                            .font(.app(.caption2, weight: .semibold))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                        Spacer(minLength: 4)
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(AppTheme.inkTertiary)
                    }
                    Text(question.stem)
                        .font(.display(.body, weight: .semibold))
                        .foregroundStyle(AppTheme.ink)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                    if let point = question.knowledgePoints.first {
                        Text("知识点 · \(point)")
                            .font(.app(.caption))
                            .foregroundStyle(AppTheme.inkSecondary)
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(AppTheme.stroke, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.985))
    }
}
