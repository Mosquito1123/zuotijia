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
                    .padding(.top, 6)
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
            Button {
                goBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                    .frame(width: 44, height: 44)
                    .background(AppTheme.card, in: Circle())
                    .overlay(Circle().strokeBorder(AppTheme.stroke, lineWidth: 1))
                    .contentShape(Circle())
            }
            .buttonStyle(PressableStyle(scale: 0.92))
            .opacity(step > 0 ? 1 : 0)
            .disabled(step == 0)
            .accessibilityHidden(step == 0)
            .accessibilityLabel("上一步")
            .accessibilityIdentifier("onboarding.back")

            HStack(spacing: 8) {
                BrandMark(size: 30)
                Text("做题家")
                    .font(.app(.headline, weight: .heavy))
                    .foregroundStyle(AppTheme.ink)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("做题家，第 \(step + 1) 步，共 3 步")
            Spacer()
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(index == step ? AppTheme.brand : AppTheme.strokeStrong)
                        .frame(width: index == step ? 22 : 8, height: 6)
                }
            }
            .animation(.snappy(duration: 0.3), value: step)
            .accessibilityHidden(true)
        }
        .padding(.horizontal, AppTheme.horizontalPadding)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    // MARK: - Steps

    private var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            WelcomeIllustration()
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 12) {
                Text("不只是答案，\n是下一次\(Text("自己做对").foregroundStyle(AppTheme.brand))。")
                    .font(.app(.largeTitle, weight: .heavy))
                    .foregroundStyle(AppTheme.ink)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("onboarding.title")
                Text("做题家是你的 AI 作业教练：先给一点提示，再一步步讲懂；做错的题自动收好，过几天再陪你复习。")
                    .font(.app(.body))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            FlowLayout(spacing: 8, lineSpacing: 8) {
                Pill(text: "启发式讲解", icon: "lightbulb.fill")
                Pill(text: "错因归因", icon: "scope")
                Pill(text: "间隔复习", icon: "clock.arrow.circlepath")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Label("无需注册 · 学习数据只存在本机", systemImage: "lock.fill")
                .font(.app(.footnote))
                .foregroundStyle(AppTheme.inkSecondary)
                .padding(.top, 2)
        }
    }

    private var profileStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text("先认识一下你")
                    .font(.app(.largeTitle, weight: .heavy))
                    .foregroundStyle(AppTheme.ink)
                Text("用来匹配题目难度和每日计划，之后可以随时在「我的」里修改。")
                    .font(.app(.body))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "你现在几年级？", subtitle: "小学 1–6 · 初中 7–9 · 高中 10–12")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                    ForEach(1...12, id: \.self) { value in
                        gradeButton(value)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 14) {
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
                Text("想先练哪些学科？")
                    .font(.app(.largeTitle, weight: .heavy))
                    .foregroundStyle(AppTheme.ink)
                Text("可以多选。内置题库覆盖全科示例，数学题量最多；连接 AI 老师后，任意学科的题目都能问。")
                    .font(.app(.body))
                    .foregroundStyle(AppTheme.inkSecondary)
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
                    ZStack {
                        Circle()
                            .fill(AppTheme.brandFill)
                            .frame(width: 42, height: 42)
                        Image(systemName: "sparkles")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(AppTheme.onBrand)
                    }
                    VStack(alignment: .leading, spacing: 5) {
                        Text("AI 老师，可选但很强")
                            .font(.app(.headline, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                        Text("现在就可以离线使用内置题库和思考引导。之后在「我的 → AI 老师」里连接 DeepSeek 或自己的代理，就能讲解任意题目、自由追问、生成同类题。")
                            .font(.app(.footnote))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                HStack(spacing: 8) {
                    Pill(text: "本地引导", icon: "iphone")
                    Pill(text: "DeepSeek", icon: "sparkles")
                    Pill(text: "自定义代理", icon: "link")
                }
            }
            .surfaceCard(padding: 18, fill: AppTheme.card)

            Label("API Key 只保存在本机钥匙串，不会写进代码或上传到我们的服务器。", systemImage: "key.fill")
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
                .foregroundStyle(selected ? AppTheme.onBrand : AppTheme.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(selected ? AppTheme.brandFill : AppTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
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
                    .font(.app(.title3, weight: .heavy))
                Text("分钟")
                    .font(.app(.caption2, weight: .medium))
            }
            .foregroundStyle(selected ? AppTheme.onBrand : AppTheme.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 64)
            .background(selected ? AppTheme.brandFill : AppTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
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
                .frame(height: 44)
                .background(AppTheme.brandSoft, in: Capsule())
                .contentShape(Capsule())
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

// MARK: - Welcome illustration

private struct WelcomeIllustration: View {
    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack {
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(AppTheme.heroGradient)
                HeroContours()

                // 小目标
                HStack(spacing: 6) {
                    Image(systemName: "target")
                    Text("今日小目标 · 弄懂一类题")
                }
                .font(.app(.caption, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.black.opacity(0.18), in: Capsule())
                .position(x: 126, y: 38)

                // 题目卡
                VStack(alignment: .leading, spacing: 8) {
                    Text("先想一想")
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.brandInk)
                    Text("1/2 + 1/3 = ?")
                        .font(.app(.title, weight: .heavy))
                        .foregroundStyle(AppTheme.ink)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                    Text("分母不同，能直接相加吗？")
                        .font(.app(.caption))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .lineLimit(1)
                }
                .padding(16)
                .frame(width: 220, alignment: .leading)
                .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: AppTheme.shadow.opacity(0.18), radius: 16, x: 0, y: 10)
                .position(x: width - 128, y: 112)

                // 提示气泡
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(AppTheme.sunSoft)
                            .frame(width: 34, height: 34)
                        Image(systemName: "lightbulb.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(AppTheme.sunInk)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("提示 1")
                            .font(.app(.caption2, weight: .semibold))
                            .foregroundStyle(AppTheme.inkSecondary)
                        Text("先通分，再只把分子相加")
                            .font(.app(.footnote, weight: .semibold))
                            .foregroundStyle(AppTheme.ink)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .frame(width: 236)
                .background(Color.white.opacity(0.96), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: AppTheme.shadow.opacity(0.18), radius: 14, x: 0, y: 8)
                .position(x: 132, y: 222)

                // 答案徽章
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color(light: 0x2DB79A, dark: 0x8CEBD2))
                    Text("5/6")
                        .font(.app(.headline, weight: .heavy))
                }
                .foregroundStyle(AppTheme.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(AppTheme.card, in: Capsule())
                .shadow(color: AppTheme.shadow.opacity(0.14), radius: 10, x: 0, y: 5)
                .position(x: width - 60, y: 236)
            }
            .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
        }
        .frame(height: 286)
    }
}
