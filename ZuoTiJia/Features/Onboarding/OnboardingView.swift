import SwiftUI
import ZuoTiJiaCore

struct OnboardingView: View {
    @Environment(AppModel.self) private var app
    @State private var step = 0
    @State private var grade = 7
    @State private var selectedSubjects: Set<Subject> = Set(Subject.defaultSelection)
    @State private var dailyGoal = 15

    private let goals = [10, 15, 20, 30]

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: 0) {
                header
                ScrollView {
                    Group {
                        switch step {
                        case 0: welcomeStep
                        case 1: profileStep
                        default: subjectsStep
                        }
                    }
                    .id(step)
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
                }
                .scrollIndicators(.hidden)
                bottomBar
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 10) {
            IconButton(icon: "chevron.left", accessibilityLabel: "上一步", tint: AppTheme.ink, size: 44) {
                goBack()
            }
            .opacity(step > 0 ? 1 : 0)
            .disabled(step == 0)
            .accessibilityHidden(step == 0)
            .accessibilityIdentifier("onboarding.back")

            HStack(spacing: 8) {
                BrandMark(size: 28)
                Text("做题家")
                    .font(.display(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("做题家，第 \(step + 1) 步，共 3 步")
            Spacer()
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { index in
                    Rectangle()
                        .fill(index <= step ? AppTheme.ink : AppTheme.strokeStrong.opacity(0.6))
                        .frame(width: 18, height: 3)
                }
            }
            .animation(.snappy(duration: 0.3), value: step)
            .accessibilityHidden(true)
        }
        .padding(.horizontal, AppTheme.horizontalPadding)
        .padding(.top, 6)
        .padding(.bottom, 8)
    }

    // MARK: - Steps

    private var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 22) {
            coverCard
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 10) {
                Text(highlightedText("拍一道题，\n讲透一类题。", highlights: ["讲透一类题"]))
                    .font(.app(.largeTitle, weight: .heavy))
                    .foregroundStyle(AppTheme.ink)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("onboarding.title")
                Text("做题家是你的 AI 搜题老师：拍照识别题目，分步推导并独立验算；没听懂可以一直追问，做错的题自动收好，过几天再陪你复习。")
                    .font(.app(.body))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 0) {
                featureRow(number: "01", title: "拍照搜题", detail: "拍下或选图，先核对识别文字", icon: "camera.viewfinder")
                Hairline()
                featureRow(number: "02", title: "分步推导 + 独立验算", detail: "讲清每一步，解完再算一遍", icon: "checkmark.seal")
                Hairline()
                featureRow(number: "03", title: "举一反三", detail: "追问、同类题、错题间隔复习", icon: "arrow.triangle.branch")
            }
            .surfaceCard(padding: 4, radius: 16, shadow: false)

            Label("无需注册 · 学习数据只存在本机", systemImage: "lock")
                .font(.app(.footnote))
                .foregroundStyle(AppTheme.inkSecondary)
        }
    }

    private func featureRow(number: String, title: String, detail: String, icon: String) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Text(number)
                .font(.display(.caption, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(AppTheme.inkTertiary)
                .frame(width: 22, alignment: .leading)
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppTheme.brand)
                .frame(width: 30, height: 30)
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

    /// 封面：像一本摊开的练习册，而不是通用的渐变营销卡片。
    private var coverCard: some View {
        ZStack(alignment: .topLeading) {
            AppTheme.heroGradient
            SquareGrid(spacing: 22, color: Color.white.opacity(0.06))
            HeroContours()
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("AI 搜题 Agent · 拍照即讲")
                        .font(.app(.caption, weight: .semibold))
                        .tracking(0.8)
                        .foregroundStyle(.white.opacity(0.88))
                    Spacer()
                    Text("1/2 + 1/3 = ?")
                        .font(.display(.caption, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.72))
                }
                Spacer(minLength: 20)
                Text("拍一道题，\n分步讲透。")
                    .font(.display(.title, weight: .bold))
                    .foregroundStyle(.white)
                    .lineSpacing(4)
                Rectangle()
                    .fill(AppTheme.highlighter)
                    .frame(width: 64, height: 5)
                    .padding(.top, 12)
                Spacer(minLength: 20)
                HStack(spacing: 8) {
                    Text("今日小目标")
                        .font(.app(.caption2, weight: .semibold))
                        .foregroundStyle(AppTheme.highlighterInk)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(AppTheme.highlighter, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                    Text("弄懂一道题，讲透一类题")
                        .font(.app(.caption))
                        .foregroundStyle(.white.opacity(0.84))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .padding(20)
        }
        .frame(height: 270)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: AppTheme.shadow.opacity(0.18), radius: 14, x: 0, y: 8)
    }

    private var profileStep: some View {
        VStack(alignment: .leading, spacing: 26) {
            VStack(alignment: .leading, spacing: 8) {
                Eyebrow(text: "第 2 步 · 学习档案")
                Text("先认识一下你")
                    .font(.display(.largeTitle, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("用来匹配题目难度和每日计划，之后可以随时在「我的」里修改。")
                    .font(.app(.body))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "你现在几年级？", subtitle: "小学 1–6 · 初中 7–9 · 高中 10–12")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                    ForEach(1...12, id: \.self) { value in
                        gradeButton(value)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "每天想学多久？", subtitle: "短一点也没关系，持续比时长更重要。")
                HStack(spacing: 8) {
                    ForEach(goals, id: \.self) { goal in
                        goalButton(goal)
                    }
                }
            }
        }
    }

    private var subjectsStep: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 8) {
                Eyebrow(text: "第 3 步 · 学习内容")
                Text("想先练哪些学科？")
                    .font(.display(.largeTitle, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("可以多选。内置题库覆盖小学到初中全科；连接 AI 老师后，任意学科的题目都可以拍照搜题。")
                    .font(.app(.body))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    quickSubjectButton(title: "语数英", subjects: [.math, .chinese, .english], testID: "onboarding.quick.core")
                    quickSubjectButton(title: "全科", subjects: Subject.allCases, testID: "onboarding.quick.all")
                    Spacer()
                    Text("已选 \(selectedSubjects.count) 科")
                        .font(.app(.footnote, weight: .medium))
                        .foregroundStyle(AppTheme.inkSecondary)
                }
                FlowLayout(spacing: 8, lineSpacing: 8) {
                    ForEach(Subject.allCases) { subject in
                        SelectableChip(
                            title: subject.displayName,
                            icon: subject.symbolName,
                            isSelected: selectedSubjects.contains(subject),
                            testID: "onboarding.subject.\(subject.rawValue)"
                        ) {
                            toggleSubject(subject)
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "key")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(AppTheme.brand)
                        .frame(width: 34, height: 34)
                        .background(AppTheme.brandSoft, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    VStack(alignment: .leading, spacing: 5) {
                        Text("AI 老师，可选但很强")
                            .font(.display(.headline, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                        Text("现在就可以离线使用内置题库。之后在「我的 → AI 老师」里连接 DeepSeek 或自己的代理，就能拍照搜题、分步推导、独立验算，还能自由追问和生成同类题。")
                            .font(.app(.footnote))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .lineSpacing(2.5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                HStack(spacing: 8) {
                    Pill(text: "本地引导", icon: "iphone")
                    Pill(text: "DeepSeek", icon: "sparkles")
                    Pill(text: "自定义代理", icon: "link")
                }
            }
            .surfaceCard(padding: 16, radius: 16, shadow: false)

            Label("API Key 只保存在本机钥匙串，不会写进代码或上传到我们的服务器。", systemImage: "lock")
                .font(.app(.footnote))
                .foregroundStyle(AppTheme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Subviews

    private func gradeButton(_ value: Int) -> some View {
        let selected = grade == value
        return Button {
            grade = value
        } label: {
            Text(AppFormat.gradeLabel(value))
                .font(.app(.subheadline, weight: .semibold))
                .foregroundStyle(selected ? AppTheme.onInk : AppTheme.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(selected ? AppTheme.inkFill : AppTheme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(selected ? Color.clear : AppTheme.stroke, lineWidth: 1)
                )
        }
        .buttonStyle(PressableStyle(scale: 0.96))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("onboarding.grade.\(value)")
    }

    private func goalButton(_ value: Int) -> some View {
        let selected = dailyGoal == value
        return Button {
            dailyGoal = value
        } label: {
            VStack(spacing: 1) {
                Text("\(value)")
                    .font(.display(.title3, weight: .bold))
                Text("分钟")
                    .font(.app(.caption2, weight: .medium))
            }
            .foregroundStyle(selected ? AppTheme.onInk : AppTheme.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 62)
            .background(selected ? AppTheme.inkFill : AppTheme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(selected ? Color.clear : AppTheme.stroke, lineWidth: 1)
            )
        }
        .buttonStyle(PressableStyle(scale: 0.96))
        .accessibilityLabel("每天 \(value) 分钟")
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("onboarding.goal.\(value)")
    }

    private func quickSubjectButton(title: String, subjects: [Subject], testID: String) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.25)) {
                selectedSubjects = Set(subjects)
            }
        } label: {
            Text(title)
                .font(.app(.footnote, weight: .semibold))
                .foregroundStyle(AppTheme.brand)
                .padding(.horizontal, 14)
                .frame(height: 40)
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(AppTheme.brand.opacity(0.35), lineWidth: 1)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.95))
        .accessibilityIdentifier(testID)
    }

    private var bottomBar: some View {
        VStack(spacing: 8) {
            PrimaryButton(
                primaryTitle,
                icon: step == 2 ? "checkmark" : "arrow.right",
                isEnabled: canContinue,
                testID: step == 0 ? "onboarding.start" : (step == 1 ? "onboarding.next" : "onboarding.finish")
            ) {
                goNext()
            }
            if step == 1 {
                Text("每天 \(dailyGoal) 分钟 · \(AppFormat.gradeLabel(grade))")
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
        }
        .padding(.horizontal, AppTheme.horizontalPadding)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(
            LinearGradient(colors: [AppTheme.canvas.opacity(0), AppTheme.canvas, AppTheme.canvas], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
    }

    private var primaryTitle: String {
        switch step {
        case 0: "开始使用"
        case 1: "下一步"
        default: "进入做题家"
        }
    }

    private var canContinue: Bool {
        step != 2 || !selectedSubjects.isEmpty
    }

    // MARK: - Actions

    private func goNext() {
        switch step {
        case 0, 1:
            withAnimation(.snappy(duration: 0.35)) { step += 1 }
        default:
            finish()
        }
    }

    private func goBack() {
        guard step > 0 else { return }
        withAnimation(.snappy(duration: 0.35)) { step -= 1 }
    }

    private func toggleSubject(_ subject: Subject) {
        withAnimation(.snappy(duration: 0.2)) {
            if selectedSubjects.contains(subject) {
                selectedSubjects.remove(subject)
            } else {
                selectedSubjects.insert(subject)
            }
        }
    }

    private func finish() {
        let subjects = Subject.allCases.filter { selectedSubjects.contains($0) }
        app.store.completeOnboarding(
            displayName: "同学",
            grade: grade,
            dailyGoalMinutes: dailyGoal,
            preferredSubjects: subjects.isEmpty ? Subject.defaultSelection : subjects
        )
    }
}
