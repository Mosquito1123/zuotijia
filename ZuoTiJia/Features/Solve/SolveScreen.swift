import SwiftUI
import UIKit
import ZuoTiJiaCore

struct SolveScreen: View {
    @Environment(AppModel.self) private var app
    @State private var model: SolveModel
    let headerProgress: String?
    let onClose: () -> Void
    let onFinish: (SolveOutcome) -> Void

    @State private var showChat = false
    @FocusState private var answerFocused: Bool
    @FocusState private var noteFocused: Bool

    init(
        launch: SolveLaunch,
        headerProgress: String? = nil,
        onClose: @escaping () -> Void,
        onFinish: @escaping (SolveOutcome) -> Void
    ) {
        self.headerProgress = headerProgress
        self.onClose = onClose
        self.onFinish = onFinish
        _model = State(initialValue: SolveModel(launch: launch, library: SeedLibrary.bundled))
    }

    var body: some View {
        ZStack {
            AppBackground()
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Color.clear
                            .frame(height: 0)
                            .id("solveTop")
                        topBar
                        content
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.bottom, 36)
                }
                .scrollDismissesKeyboard(.interactively)
                .scrollIndicators(.hidden)
                .onChange(of: model.phase) { _, _ in
                    scrollToTop(proxy)
                }
                .onChange(of: model.question.id) { _, _ in
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    scrollToTop(proxy)
                }
                .onChange(of: model.revealedHints) { _, _ in
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
            }

            if model.isPreparingVariant {
                AppProcessingOverlay(text: "AI 老师正在出同类题…")
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.isPreparingVariant)
        .sheet(isPresented: $showChat) {
            TutorChatView(
                question: model.question,
                referenceAnswer: model.question.answer,
                isCorrect: model.outcome?.isCorrect ?? false
            )
        }
        .onDisappear {
            app.speech.stop()
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("完成") {
                    answerFocused = false
                    noteFocused = false
                }
                .font(.app(.subheadline, weight: .semibold))
                .accessibilityIdentifier("solve.keyboardDone")
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: 12) {
            IconButton(icon: "xmark", accessibilityLabel: "关闭", tint: AppTheme.ink, background: AppTheme.card, size: 44) {
                app.speech.stop()
                onClose()
            }
            .accessibilityIdentifier("solve.close")

            VStack(alignment: .leading, spacing: 1) {
                Text(model.launch.modeTitle)
                    .font(.app(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
                Text("\(model.question.subject.displayName) · \(model.question.difficultyLabel)")
                    .font(.app(.caption, weight: .medium))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            if let headerProgress {
                Pill(text: headerProgress, icon: "list.number", foreground: AppTheme.ink, background: AppTheme.card)
            } else {
                modePill
            }
        }
    }

    private var modePill: some View {
        let text: String
        let icon: String
        if model.question.isLocalGuide {
            text = "本地引导"
            icon = "iphone"
        } else if model.question.isAIGenerated {
            text = "AI 内容"
            icon = "sparkles"
        } else if model.question.origin == .curatedVariant {
            text = "同类题"
            icon = "arrow.triangle.branch"
        } else {
            text = "原创示例"
            icon = "checkmark.seal.fill"
        }
        return Pill(text: text, icon: icon, foreground: AppTheme.ink, background: AppTheme.card)
    }

    // MARK: - Routing by phase

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .answering:
            answeringContent
        case .attributing:
            attributionContent
        case .selfAssess:
            selfAssessContent
        case .explanation:
            explanationContent
        }
    }

    // MARK: - Answering

    private var submitTitle: String {
        if model.inputMode == .freeResponse {
            if model.question.isAIGenerated && !model.question.answer.isEmpty && app.isAIConnected {
                return model.isSubmitting ? "AI 老师正在看…" : "提交给 AI 老师"
            }
            return "写好了，继续"
        }
        return "提交答案"
    }

    private var answerPlaceholder: String {
        switch model.question.answerKind {
        case .numeric: return "例如：5/6 或 x=6"
        case .exactText: return "在这里写下答案"
        default: return "写下你的答案或关键步骤…"
        }
    }

    private var answerHint: String? {
        switch model.inputMode {
        case .singleChoice: return nil
        case .freeResponse: return "可以只写关键步骤"
        case .text:
            if model.question.answerKind == .numeric { return "只写数值，不用带单位" }
            return "注意拼写和标点"
        }
    }

    @ViewBuilder
    private var answeringContent: some View {
        SolveQuestionCard(
            question: model.question,
            isVariant: model.question.origin == .curatedVariant || model.question.origin == .aiGenerated
        )

        if model.question.isLocalGuide {
            InlineNotice(
                text: "本地引导模式：这道题没有标准答案。先按提示写下你的思路，提交后可以自查，或收进错题本。连接 AI 老师后可以获得完整讲解。",
                icon: "iphone",
                tone: .warm
            )
            .accessibilityIdentifier("solve.localGuideNotice")
        } else if model.question.isAIGenerated {
            InlineNotice(
                text: "AI 生成内容，请结合课堂知识核对；解题步骤仅供参考。",
                icon: "sparkles",
                tone: .warm
            )
        }

        if model.inputMode == .singleChoice {
            VStack(spacing: 10) {
                ForEach(model.question.options) { option in
                    ChoiceOptionRow(option: option, isSelected: model.selectedOptionID == option.id) {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.snappy(duration: 0.2)) {
                            model.selectOption(option.id)
                        }
                    }
                }
            }
        }

        if !model.visibleHints.isEmpty {
            VStack(spacing: 8) {
                ForEach(Array(model.visibleHints.enumerated()), id: \.offset) { index, hint in
                    HintBubble(index: index, text: hint)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }

        if model.inputMode != .singleChoice {
            answerInput
        }

        if model.hasMoreHints {
            PrimaryButton(
                "给我一点提示（\(model.revealedHints)/\(model.hintLadder.total)）",
                icon: "lightbulb.fill",
                kind: .secondary,
                testID: "solve.hint"
            ) {
                answerFocused = false
                withAnimation(.snappy(duration: 0.3)) {
                    _ = model.revealNextHint()
                }
            }
        } else if model.hintLadder.total > 0 {
            HStack(spacing: 6) {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(AppTheme.sun)
                Text("提示已经全部给出，试着自己写出下一步。")
                    .font(.app(.footnote))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }

        PrimaryButton(
            submitTitle,
            icon: model.question.isAIGenerated && app.isAIConnected ? "sparkles" : "arrow.up.circle.fill",
            isEnabled: model.canSubmit,
            isLoading: model.isSubmitting,
            testID: "solve.submit"
        ) {
            submit()
        }

        Button {
            answerFocused = false
            withAnimation(.snappy(duration: 0.25)) {
                model.skipAndExplain()
            }
        } label: {
            Text("不会，直接看解析思路")
                .font(.app(.subheadline, weight: .semibold))
                .foregroundStyle(AppTheme.brand)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.97))
        .accessibilityIdentifier("solve.skip")

        Text("直接看解析也会先请你确认卡在哪里，并把这道题收进错题本。")
            .font(.app(.caption))
            .foregroundStyle(AppTheme.inkSecondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }

    private var answerInput: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Text("你的答案")
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                Spacer(minLength: 4)
                if let answerHint {
                    Text(answerHint)
                        .font(.app(.caption))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .lineLimit(1)
                }
            }

            if model.inputMode == .freeResponse {
                ZStack(alignment: .topLeading) {
                    if model.response.isEmpty {
                        Text(answerPlaceholder)
                            .font(.app(.body))
                            .foregroundStyle(AppTheme.inkTertiary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 18)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $model.response)
                        .font(.app(.body))
                        .foregroundStyle(AppTheme.ink)
                        .scrollContentBackground(.hidden)
                        .focused($answerFocused)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 10)
                        .frame(minHeight: 124)
                        .accessibilityIdentifier("solve.answerField")
                        .accessibilityLabel("你的答案")
                }
                .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(answerFocused ? AppTheme.brand : AppTheme.stroke, lineWidth: answerFocused ? 1.5 : 1)
                )
            } else {
                HStack(spacing: 8) {
                    TextField(answerPlaceholder, text: $model.response)
                        .font(.app(.body, weight: .medium))
                        .foregroundStyle(AppTheme.ink)
                        .keyboardType(model.question.answerKind == .numeric ? .numbersAndPunctuation : .default)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .submitLabel(.done)
                        .focused($answerFocused)
                        .onSubmit {
                            if model.canSubmit { submit() }
                        }
                        .accessibilityIdentifier("solve.answerField")
                        .accessibilityLabel("你的答案")
                    if !model.response.isEmpty {
                        Button {
                            model.response = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(AppTheme.inkTertiary)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("清空答案")
                    }
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 56)
                .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(answerFocused ? AppTheme.brand : AppTheme.stroke, lineWidth: answerFocused ? 1.5 : 1)
                )
            }
        }
        .padding(.top, 2)
    }

    private func submit() {
        answerFocused = false
        Task {
            await model.submit(app: app)
            if model.phase == .explanation {
                UINotificationFeedbackGenerator().notificationOccurred(model.isCorrectOutcome ? .success : .warning)
            }
        }
    }

    // MARK: - Attribution

    private var attributionContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                ResultMedal(
                    icon: model.wasSkipped ? "lightbulb.fill" : "scope",
                    tint: AppTheme.sunInk,
                    soft: AppTheme.sunSoft,
                    size: 60
                )
                VStack(alignment: .leading, spacing: 4) {
                    Text(model.wasSkipped ? "先别急着看解析" : "差一点，再找找原因")
                        .font(.app(.title2, weight: .heavy))
                        .foregroundStyle(AppTheme.ink)
                    Text(model.wasSkipped
                         ? "看解析前，花 5 秒想想卡在哪里，记得更牢。"
                         : "选一个最贴近的原因。确认后会收进错题本，之后帮你复习。")
                        .font(.app(.footnote))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }

            if !model.wasSkipped {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "pencil.circle.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(AppTheme.sun)
                        .padding(.top, 1)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("你的答案")
                            .font(.app(.caption, weight: .semibold))
                            .foregroundStyle(AppTheme.inkSecondary)
                        Text(model.effectiveResponse.trimmingCharacters(in: .whitespacesAndNewlines))
                            .font(.app(.body, weight: .semibold))
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .surfaceCard(padding: 16, radius: 22)
            }

            if let suggestion = model.suggestion {
                InlineNotice(
                    text: "\(model.suggestionLabel ?? "建议")：\(suggestion.explanation)",
                    icon: "lightbulb.fill",
                    tone: .warm
                )
                .accessibilityIdentifier("attribution.suggestion")
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("你觉得主要卡在哪一步？")
                    .font(.app(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("没有标准答案，选最像的一个就好，之后可以随时改。")
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(ErrorType.allCases) { type in
                        AttributionTypeCard(errorType: type, isSelected: model.selectedErrorType == type) {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            withAnimation(.snappy(duration: 0.2)) {
                                model.selectedErrorType = type
                            }
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("补充说明（可选）")
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                TextField("例如：通分时只加了分子", text: $model.errorNote)
                    .font(.app(.subheadline))
                    .foregroundStyle(AppTheme.ink)
                    .focused($noteFocused)
                    .padding(.horizontal, 16)
                    .frame(height: 50)
                    .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(noteFocused ? AppTheme.brand : AppTheme.stroke, lineWidth: noteFocused ? 1.5 : 1)
                    )
                    .accessibilityIdentifier("attribution.note")
            }

            PrimaryButton(
                model.wasSkipped ? "收进错题本，看解析" : "确认错因，看解析",
                icon: "checkmark",
                testID: "attribution.confirm"
            ) {
                noteFocused = false
                answerFocused = false
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
                model.confirmAttribution(app: app)
            }

            Text("确认后会记录这次作答，并按 1、3、7、14、30 天的节奏安排复习。")
                .font(.app(.caption))
                .foregroundStyle(AppTheme.inkSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Self assessment

    private var selfAssessContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                ResultMedal(icon: "checkmark.seal.fill", tint: AppTheme.sky, soft: AppTheme.skySoft, size: 60)
                VStack(alignment: .leading, spacing: 4) {
                    Text("做完了，先自查一下")
                        .font(.app(.title2, weight: .heavy))
                        .foregroundStyle(AppTheme.ink)
                    Text(model.question.isLocalGuide
                         ? "本地引导不提供标准答案。先对照下面的思路，诚实判断自己是否真的做出来了。"
                         : "这道题没有唯一客观答案，请对照要点，诚实判断。")
                        .font(.app(.footnote))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }

            if let note = model.evaluationNote, !note.isEmpty {
                InlineNotice(text: note, icon: "sparkles", tone: .info)
                    .accessibilityIdentifier("selfAssess.note")
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("自查要点")
                    .font(.app(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                ForEach(Array(model.selfAssessChecklist.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(AppTheme.brand)
                            .padding(.top, 1)
                        Text(item)
                            .font(.app(.subheadline))
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                }
            }
            .surfaceCard(padding: 18, radius: 24)

            PrimaryButton("我做对了", icon: "checkmark", testID: "selfAssess.correct") {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                model.confirmSelfAssess(understood: true, app: app)
            }
            PrimaryButton("还不太会，帮我分析错因", icon: "scope", kind: .soft, testID: "selfAssess.wrong") {
                model.confirmSelfAssess(understood: false, app: app)
            }
            Text("选「我做对了」会记为答对；选「还不太会」会进入错题本并安排复习。")
                .font(.app(.caption))
                .foregroundStyle(AppTheme.inkSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Explanation

    private var trackedProgress: ProgressEntity? {
        app.store.progress(for: model.question.id)
    }

    private var currentErrorType: ErrorType? {
        trackedProgress?.errorType ?? model.selectedErrorType
    }

    private var variantAvailable: Bool {
        guard model.launch.allowsVariant else { return false }
        if app.library.questions.contains(where: { $0.parentID == model.rootQuestionID && $0.id != model.question.id }) {
            return true
        }
        return app.isAIConnected && !model.question.answer.isEmpty
    }

    @ViewBuilder
    private var explanationContent: some View {
        explanationBanner

        if model.isIncorrectOutcome, let note = model.aiEvaluation?.feedback, !note.isEmpty {
            InlineNotice(text: "AI 老师点评：\(note)", icon: "sparkles", tone: .info)
                .accessibilityIdentifier("solve.aiFeedback")
        }

        AnswerReviewCard(
            question: model.question,
            userAnswer: model.effectiveResponse.trimmingCharacters(in: .whitespacesAndNewlines),
            referenceAnswer: model.question.answer,
            isCorrect: model.isCorrectOutcome,
            wasSkipped: model.wasSkipped,
            selectedErrorType: model.isIncorrectOutcome ? currentErrorType : nil
        )

        if model.question.isAIGenerated {
            InlineNotice(text: "AI 生成内容，请结合课堂知识核对；解析仅供参考。", icon: "sparkles", tone: .warm)
        } else if model.question.isLocalGuide {
            InlineNotice(text: "这只是思考脚手架，不是标准答案。连接 AI 老师后可以获得完整讲解。", icon: "iphone", tone: .warm)
        }

        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                title: model.question.isLocalGuide ? "可以这样开始想" : "解题思路",
                subtitle: "把每一步想清楚，比只记答案更重要。"
            )
            StepTimelineView(steps: model.question.steps)
        }

        if !model.question.knowledgePoints.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("知识点")
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                FlowLayout(spacing: 8, lineSpacing: 8) {
                    ForEach(model.question.knowledgePoints, id: \.self) { point in
                        Pill(text: point, icon: "tag.fill", foreground: AppTheme.ink, background: AppTheme.card)
                    }
                }
            }
        }

        HStack(spacing: 10) {
            PrimaryButton(
                app.speech.isSpeaking ? "停止朗读" : "朗读解析",
                icon: app.speech.isSpeaking ? "stop.fill" : "speaker.wave.2.fill",
                kind: .soft,
                testID: "solve.speak"
            ) {
                app.speech.toggle(model.explanationTextForSpeech)
            }
            PrimaryButton("追问 AI 老师", icon: "bubble.left.and.bubble.right.fill", kind: .secondary, testID: "solve.chat") {
                answerFocused = false
                noteFocused = false
                showChat = true
            }
        }
        .padding(.top, 2)

        if let error = model.variantError, !error.isEmpty {
            InlineNotice(text: error, tone: .danger)
                .accessibilityIdentifier("solve.variantError")
        }

        explanationActions
    }

    private var explanationBanner: some View {
        let correct = model.isCorrectOutcome
        let title: String
        if correct {
            title = model.outcome?.wasTracked == true ? "复习答对了！" : "答对了！"
        } else {
            title = model.wasSkipped ? "看懂了，就是收获" : "弄懂这一步，就赚到了"
        }
        let fill = correct
            ? Color(light: 0xEDF6F1, dark: 0x122E26)
            : Color(light: 0xFFF7EA, dark: 0x2C2415)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                ResultMedal(
                    icon: correct ? "checkmark" : "lightbulb.fill",
                    tint: correct ? AppTheme.brand : AppTheme.sunInk,
                    soft: correct ? AppTheme.brandSoft : AppTheme.sunSoft,
                    size: 62
                )
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.app(.title2, weight: .heavy))
                        .foregroundStyle(AppTheme.ink)
                    if let message = model.statusMessage {
                        Text(message)
                            .font(.app(.footnote))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("solve.statusMessage")
                    }
                }
                Spacer(minLength: 0)
            }
            if let entity = trackedProgress {
                MasteryProgressRow(status: entity.status, streak: entity.correctStreak)
                    .accessibilityIdentifier("solve.masteryRow")
            }
        }
        .surfaceCard(padding: 16, radius: 24, fill: fill)
    }

    @ViewBuilder
    private var explanationActions: some View {
        let allowsVariant = model.launch.allowsVariant
        let canVariant = variantAvailable
        if model.isIncorrectOutcome && allowsVariant {
            if canVariant {
                PrimaryButton("练一道同类题", icon: "arrow.triangle.branch", isLoading: model.isPreparingVariant, testID: "solve.variant") {
                    loadVariant()
                }
                PrimaryButton(model.launch.finishTitle, kind: .soft, testID: "solve.finish") {
                    finish()
                }
            } else {
                PrimaryButton(model.launch.finishTitle, icon: "checkmark", testID: "solve.finish") {
                    finish()
                }
            }
        } else if model.isCorrectOutcome && allowsVariant && canVariant {
            PrimaryButton(model.launch.finishTitle, icon: "checkmark", testID: "solve.finish") {
                finish()
            }
            PrimaryButton("再练一道同类题", icon: "arrow.triangle.branch", kind: .soft, isLoading: model.isPreparingVariant, testID: "solve.variant") {
                loadVariant()
            }
        } else {
            PrimaryButton(model.launch.finishTitle, icon: "checkmark", testID: "solve.finish") {
                finish()
            }
        }
    }

    private func loadVariant() {
        answerFocused = false
        noteFocused = false
        app.speech.stop()
        Task {
            await model.loadVariant(app: app)
        }
    }

    private func finish() {
        answerFocused = false
        noteFocused = false
        app.speech.stop()
        let result = model.outcome ?? SolveOutcome(
            questionID: model.question.id,
            isCorrect: model.isCorrectOutcome,
            skipped: model.wasSkipped,
            wasTracked: model.wasTrackedAtStart
        )
        onFinish(result)
    }

    private func scrollToTop(_ proxy: ScrollViewProxy) {
        DispatchQueue.main.async {
            withAnimation(.snappy(duration: 0.35)) {
                proxy.scrollTo("solveTop", anchor: .top)
            }
        }
    }
}
