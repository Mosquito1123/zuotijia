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
                    VStack(alignment: .leading, spacing: 22) {
                        header
                        heroCard
                        stepsCard
                        samplesSection
                        aiCard
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 8)
                    .padding(.bottom, 32)
                }
                .scrollIndicators(.hidden)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("答疑")
                    .font(.app(.largeTitle, weight: .heavy))
                    .foregroundStyle(AppTheme.ink)
                Text("不只是给答案，是陪你想明白。")
                    .font(.app(.subheadline, weight: .medium))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            Spacer(minLength: 8)
            Button {
                app.router.selectedTab = .profile
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: app.isAIConnected ? "sparkles" : "iphone")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(app.isAIConnected ? AppTheme.brand : AppTheme.inkSecondary)
                    Text(app.isAIConnected ? "AI 已连接" : "本地引导")
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.ink)
                }
                .padding(.horizontal, 11)
                .frame(height: 44)
                .background(AppTheme.card, in: Capsule())
                .overlay(Capsule().strokeBorder(AppTheme.stroke, lineWidth: 1))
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
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 6) {
                    Image(systemName: "viewfinder")
                        .font(.system(size: 11, weight: .bold))
                    Text("拍题 / 输入 / 追问")
                        .font(.app(.caption, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.18), in: Capsule())

                Text("哪道题\n卡住了？")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)

                Text("拍下来或打出来。先给一点提示，自己试一步；需要时再看完整讲解，还能一直追问到懂。")
                    .font(.app(.subheadline))
                    .foregroundStyle(.white.opacity(0.86))
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)

                PrimaryButton("拍照或输入题目", icon: "plus.viewfinder", kind: .hero, testID: "tutor.entry") {
                    app.startTutor()
                }
                .padding(.top, 2)
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .shadow(color: AppTheme.shadow.opacity(0.22), radius: 20, x: 0, y: 12)
    }

    private var stepsCard: some View {
        HStack(alignment: .top, spacing: 0) {
            step(number: "1", icon: "camera.viewfinder", title: "拍下题目", detail: "确认文字")
            stepDivider
            step(number: "2", icon: "lightbulb.fill", title: "先试一步", detail: "分层提示")
            stepDivider
            step(number: "3", icon: "bubble.left.and.bubble.right.fill", title: "追问到懂", detail: "同类巩固")
        }
        .surfaceCard(padding: 16, radius: 24)
    }

    private func step(number: String, icon: String, title: String, detail: String) -> some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(AppTheme.brandSoft)
                    .frame(width: 38, height: 38)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.brand)
            }
            Text(title)
                .font(.app(.footnote, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(detail)
                .font(.app(.caption2))
                .foregroundStyle(AppTheme.inkSecondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private var stepDivider: some View {
        Rectangle()
            .fill(AppTheme.divider)
            .frame(width: 1, height: 40)
            .padding(.top, 14)
            .padding(.horizontal, 4)
    }

    private var samplesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "没有题目？试试示例", subtitle: "原创示例题，离线也能完整学习。")
            VStack(spacing: 12) {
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
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(app.isAIConnected ? AppTheme.brandFill : AppTheme.sunSoft)
                        .frame(width: 40, height: 40)
                    Image(systemName: app.isAIConnected ? "sparkles" : "wand.and.stars")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(app.isAIConnected ? AppTheme.onBrand : AppTheme.sunInk)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(app.isAIConnected ? "AI 老师已就位" : "想讲解任意题目？")
                        .font(.app(.headline, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                    Text(app.isAIConnected
                         ? "\(app.aiModeLabel)。拍任意题目，AI 老师会生成提示、步骤、错因分析和同类题。"
                         : "当前是本地引导模式：内置示例题可以完整学习，其他题目只给思考提示。连接 DeepSeek 或自己的代理后，就能讲解任意题目。")
                        .font(.app(.footnote))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if !app.isAIConnected {
                PrimaryButton("连接 AI 老师（可选）", icon: "key.fill", kind: .secondary, testID: "tutor.connectAI") {
                    app.router.selectedTab = .profile
                }
            }
        }
        .surfaceCard(padding: 18, radius: 24, fill: app.isAIConnected ? AppTheme.card : AppTheme.brandSoft)
    }
}

private struct SampleQuestionCard: View {
    let question: Question
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    SubjectBadge(subject: question.subject)
                    Pill(text: question.difficultyLabel, foreground: AppTheme.inkSecondary, background: AppTheme.canvas, fontSize: .caption2)
                    Spacer(minLength: 4)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AppTheme.brand)
                        .frame(width: 28, height: 28)
                        .background(AppTheme.brandSoft, in: Circle())
                }
                Text(question.stem)
                    .font(.app(.body, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if let point = question.knowledgePoints.first {
                    Text("知识点 · \(point)")
                        .font(.app(.caption))
                        .foregroundStyle(AppTheme.inkSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .surfaceCard(padding: 16, radius: 22)
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.985))
    }
}
