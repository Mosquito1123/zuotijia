import PhotosUI
import SwiftUI
import UIKit
import ZuoTiJiaCore

struct TutorDraft: Hashable {
    var text: String
    var subject: Subject
    var imageData: Data?
}

struct TutorFlowView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let launch: TutorLaunch

    @State private var path: [TutorRoute] = []
    @State private var didHandleInitial = false

    enum TutorRoute: Hashable {
        case confirm(TutorDraft)
        case solve(SolveLaunch)
    }

    var body: some View {
        NavigationStack(path: $path) {
            TutorEntryView(
                onClose: { dismiss() },
                onDraft: { draft in path.append(.confirm(draft)) },
                onSample: { question in
                    path.append(.solve(makeSolveLaunch(for: question)))
                }
            )
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: TutorRoute.self) { route in
                switch route {
                case .confirm(let draft):
                    ConfirmQuestionView(
                        draft: draft,
                        onBack: { if !path.isEmpty { path.removeLast() } },
                        onStart: { solveLaunch in
                            path.append(.solve(solveLaunch))
                        }
                    )
                    .toolbar(.hidden, for: .navigationBar)
                    .navigationBarBackButtonHidden(true)

                case .solve(let solveLaunch):
                    SolveScreen(
                        launch: solveLaunch,
                        headerProgress: nil,
                        onClose: { dismiss() },
                        onFinish: { _ in dismiss() }
                    )
                    .toolbar(.hidden, for: .navigationBar)
                    .navigationBarBackButtonHidden(true)
                    .navigationBarTitleDisplayMode(.inline)
                }
            }
        }
        .onAppear(perform: handleInitialPrefill)
    }

    private func handleInitialPrefill() {
        guard !didHandleInitial else { return }
        didHandleInitial = true
        switch launch.prefill {
        case .question(let question):
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                path = [.solve(makeSolveLaunch(for: question))]
            }
        case .text(let text, let subject):
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                path = [.confirm(TutorDraft(text: text, subject: subject, imageData: nil))]
            }
        case .none:
            break
        }
    }

    private func makeSolveLaunch(for question: Question) -> SolveLaunch {
        SolveLaunch(
            question: question,
            source: .tutor,
            isReview: app.store.progress(for: question.id) != nil,
            modeTitle: "答疑",
            allowsVariant: true,
            finishTitle: "完成"
        )
    }
}

// MARK: - Entry

struct TutorEntryView: View {
    @Environment(AppModel.self) private var app
    let onClose: () -> Void
    let onDraft: (TutorDraft) -> Void
    let onSample: (Question) -> Void

    @State private var showCamera = false
    @State private var showPhotoPicker = false
    @State private var pickedItem: PhotosPickerItem?
    @State private var isProcessing = false
    @State private var processingText = "正在识别题目…"
    @State private var errorMessage: String?
    @State private var cameraAvailable = CameraPicker.isCameraAvailable

    private var entrySamples: [Question] {
        ["math-fraction-add", "chinese-poem", "english-present-simple"]
            .compactMap { app.library.question(id: $0) }
    }

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    TopBar(
                        title: "拍照搜题",
                        subtitle: "AI 识别 · 分步推导 · 独立验算",
                        leadingIcon: "xmark",
                        leadingLabel: "关闭",
                        onLeading: onClose
                    )
                    .padding(.horizontal, -AppTheme.horizontalPadding)

                    scanHero
                        .padding(.horizontal, AppTheme.horizontalPadding)

                    agentSteps
                        .padding(.horizontal, AppTheme.horizontalPadding)

                    captureCard
                        .padding(.horizontal, AppTheme.horizontalPadding)

                    if !app.isAIConnected {
                        localModeCard
                            .padding(.horizontal, AppTheme.horizontalPadding)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "没带题目？直接从题库选", subtitle: "内置全科题库，离线也能完整学习。")
                        VStack(spacing: 10) {
                            ForEach(entrySamples) { question in
                                EntrySampleRow(question: question) {
                                    onSample(question)
                                }
                                .accessibilityIdentifier("entry.sample.\(question.id)")
                            }
                        }
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                }
                .padding(.top, 2)
                .padding(.bottom, 34)
            }
            .scrollIndicators(.hidden)

            if isProcessing {
                AppProcessingOverlay(text: processingText)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isProcessing)
        .toolbar(.hidden, for: .navigationBar)
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker(
                onImage: { image in
                    showCamera = false
                    process(image)
                },
                onCancel: { showCamera = false }
            )
            .ignoresSafeArea()
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $pickedItem, matching: .images)
        .onChange(of: pickedItem) { _, newValue in
            guard let newValue else { return }
            loadPhoto(newValue)
        }
        .alert("出了点小问题", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("好", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
        .onAppear {
            cameraAvailable = CameraPicker.isCameraAvailable
        }
    }

    private var scanHero: some View {
        ZStack(alignment: .topLeading) {
            AppTheme.heroGradient
            HeroContours()
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 6) {
                    Image(systemName: "viewfinder")
                        .font(.system(size: 11, weight: .bold))
                    Text("AI 搜题 Agent")
                        .font(.app(.caption, weight: .semibold))
                        .tracking(0.8)
                }
                .foregroundStyle(.white.opacity(0.92))

                Text("拍一道题，\n分步讲透。")
                    .font(.display(.largeTitle, weight: .bold))
                    .foregroundStyle(.white)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)

                Rectangle()
                    .fill(AppTheme.highlighter)
                    .frame(width: 76, height: 5)

                Text("拍下或选一张题目照片：本机先识别文字，再由 AI 独立推导、二次验算，给出答案、步骤和同类题。")
                    .font(.app(.subheadline))
                    .foregroundStyle(.white.opacity(0.84))
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                PrimaryButton("拍照搜题", icon: "camera.viewfinder", kind: .hero, testID: "tutor.scanCTA") {
                    if cameraAvailable {
                        showCamera = true
                    } else {
                        showPhotoPicker = true
                    }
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

    private var agentSteps: some View {
        HStack(spacing: 0) {
            agentStep(icon: "text.viewfinder", title: "识别题目", detail: "本机 OCR")
            stepDivider
            agentStep(icon: "list.number", title: "分步推导", detail: "讲清每一步")
            stepDivider
            agentStep(icon: "checkmark.seal", title: "独立验算", detail: "二次复核")
            stepDivider
            agentStep(icon: "arrow.triangle.branch", title: "举一反三", detail: "追问 + 同类题")
        }
        .surfaceCard(padding: 14, radius: 16, shadow: false)
    }

    private func agentStep(icon: String, title: String, detail: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppTheme.brand)
                .frame(width: 30, height: 30)
                .background(AppTheme.brandSoft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            Text(title)
                .font(.app(.caption, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(detail)
                .font(.app(.caption2))
                .foregroundStyle(AppTheme.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }

    private var stepDivider: some View {
        Rectangle()
            .fill(AppTheme.divider)
            .frame(width: 1, height: 34)
            .padding(.horizontal, 2)
    }

    private var captureCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "camera.viewfinder")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.brand)
                    .frame(width: 36, height: 36)
                    .background(AppTheme.brandSoft, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("拍清楚题干和选项")
                        .font(.app(.subheadline, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                    Text("尽量拍全、拍正，避免反光和阴影")
                        .font(.app(.caption))
                        .foregroundStyle(AppTheme.inkSecondary)
                }
            }

            HStack(spacing: 10) {
                PrimaryButton("拍照搜题", icon: "camera", isEnabled: cameraAvailable, testID: "tutor.camera") {
                    showCamera = true
                }
                PrimaryButton("从相册选", icon: "photo.on.rectangle", kind: .soft, testID: "tutor.photo") {
                    showPhotoPicker = true
                }
            }

            Button {
                onDraft(TutorDraft(text: "", subject: .math, imageData: nil))
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "keyboard")
                        .font(.system(size: 14, weight: .semibold))
                    Text("手动输入题目")
                        .font(.app(.subheadline, weight: .semibold))
                }
                .foregroundStyle(AppTheme.brand)
                .frame(maxWidth: .infinity, minHeight: 48)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(AppTheme.brand.opacity(0.35), lineWidth: 1)
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.98))
            .accessibilityIdentifier("tutor.type")

            if !cameraAvailable {
                Text("当前设备没有可用相机，可以从相册选图或手动输入题目。")
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
        }
        .surfaceCard(padding: 18, radius: 16, shadow: false)
    }

    private var localModeCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Rectangle().fill(AppTheme.sun).frame(width: 3)
            VStack(alignment: .leading, spacing: 4) {
                Text("连接 AI 老师后，拍照就能得到分步解析")
                    .font(.app(.footnote, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("当前是本地引导模式：内置题库的题目可以完整学习；其他题目只给思考提示。连接 DeepSeek 或自己的代理后，AI 会识别题目、讲解步骤、独立验算并生成同类题。")
                    .font(.app(.footnote))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    app.router.activeFlow = nil
                    app.router.selectedTab = .profile
                } label: {
                    HStack(spacing: 4) {
                        Text("去连接 AI 老师")
                        Image(systemName: "arrow.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .font(.app(.footnote, weight: .semibold))
                    .foregroundStyle(AppTheme.brand)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle(scale: 0.96))
                .accessibilityIdentifier("tutor.entry.connectAI")
            }
        }
        .padding(.vertical, 14)
        .padding(.trailing, 14)
        .padding(.leading, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(AppTheme.stroke, lineWidth: 1)
        )
    }

    private func process(_ image: UIImage) {
        isProcessing = true
        processingText = "正在识别题目…"
        errorMessage = nil
        Task {
            do {
                let text = try await OCRService.recognizeText(in: image)
                let jpeg = OCRService.jpegData(for: image)
                let subject = app.library.match(text: text)?.subject ?? .math
                await MainActor.run {
                    isProcessing = false
                    onDraft(TutorDraft(text: text, subject: subject, imageData: jpeg))
                }
            } catch {
                await MainActor.run {
                    isProcessing = false
                    errorMessage = friendlyMessage(error)
                }
            }
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem) {
        isProcessing = true
        processingText = "正在识别题目…"
        errorMessage = nil
        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else {
                    throw OCRServiceError.invalidImage
                }
                let text = try await OCRService.recognizeText(in: image)
                let jpeg = OCRService.jpegData(for: image)
                let subject = app.library.match(text: text)?.subject ?? .math
                await MainActor.run {
                    isProcessing = false
                    pickedItem = nil
                    onDraft(TutorDraft(text: text, subject: subject, imageData: jpeg))
                }
            } catch {
                await MainActor.run {
                    isProcessing = false
                    pickedItem = nil
                    errorMessage = friendlyMessage(error)
                }
            }
        }
    }
}

private struct EntrySampleRow: View {
    let question: Question
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                SubjectBadge(subject: question.subject, showName: false)
                VStack(alignment: .leading, spacing: 3) {
                    Text(question.stem)
                        .font(.display(.subheadline, weight: .semibold))
                        .foregroundStyle(AppTheme.ink)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .lineSpacing(2)
                    Text("\(question.subject.displayName) · \(question.knowledgePoints.first ?? "综合")")
                        .font(.app(.caption))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(AppTheme.inkTertiary)
            }
            .notebookCard(padding: 13, radius: 14, margin: question.subject.tint)
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }
}

// MARK: - Agent progress

enum AgentStage: Int, CaseIterable {
    case reading = 0
    case solving = 1
    case verifying = 2
    case formatting = 3

    var title: String {
        switch self {
        case .reading: "识别题目与条件"
        case .solving: "分步推导"
        case .verifying: "独立验算"
        case .formatting: "整理讲解与同类题"
        }
    }
}

struct AgentProgressOverlay: View {
    let stage: AgentStage

    var body: some View {
        ZStack {
            AppTheme.scrim.opacity(0.30)
                .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 10) {
                    BrandMark(size: 34)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("AI 搜题 Agent")
                            .font(.display(.headline, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                        Text("分步解题，并独立验算")
                            .font(.app(.caption))
                            .foregroundStyle(AppTheme.inkSecondary)
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(AgentStage.allCases, id: \.rawValue) { item in
                        HStack(spacing: 10) {
                            Group {
                                if item.rawValue < stage.rawValue {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .heavy))
                                        .foregroundStyle(AppTheme.onBrand)
                                } else if item == stage {
                                    ProgressView()
                                        .controlSize(.mini)
                                        .tint(AppTheme.brand)
                                } else {
                                    Circle()
                                        .fill(AppTheme.strokeStrong.opacity(0.6))
                                        .frame(width: 5, height: 5)
                                }
                            }
                            .frame(width: 22, height: 22)
                            .background(
                                item.rawValue <= stage.rawValue ? AppTheme.brandSoft : AppTheme.canvas,
                                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                            )

                            Text(item.title)
                                .font(.app(.subheadline, weight: item == stage ? .bold : .medium))
                                .foregroundStyle(item.rawValue <= stage.rawValue ? AppTheme.ink : AppTheme.inkTertiary)
                            Spacer(minLength: 0)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("AI 搜题进行中：\(stage.title)")
                .accessibilityIdentifier("agent.progress")
            }
            .padding(20)
            .frame(maxWidth: 320, alignment: .leading)
            .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(AppTheme.stroke, lineWidth: 1)
            )
            .shadow(color: AppTheme.shadow.opacity(0.2), radius: 18, x: 0, y: 10)
        }
    }
}

// MARK: - Confirm

struct ConfirmQuestionView: View {
    @Environment(AppModel.self) private var app
    let draft: TutorDraft
    let onBack: () -> Void
    let onStart: (SolveLaunch) -> Void

    @State private var text: String
    @State private var subject: Subject
    @State private var isPreparing = false
    @State private var agentStage: AgentStage = .reading
    @State private var aiErrorMessage: String?
    /// 拍照搜题默认直接看分步解析；手动输入默认先自己做一遍。
    @State private var directSolution: Bool
    @State private var detectedBlocks: [String] = []
    @State private var didEditText = false
    @FocusState private var editorFocused: Bool

    init(draft: TutorDraft, onBack: @escaping () -> Void, onStart: @escaping (SolveLaunch) -> Void) {
        self.draft = draft
        self.onBack = onBack
        self.onStart = onStart
        let blocks = HomeworkQuestionSplitter.split(draft.text)
        let multiple = blocks.count > 1
        let initialText = multiple ? (blocks.first ?? draft.text) : draft.text
        _text = State(initialValue: initialText)
        _subject = State(initialValue: draft.subject)
        _directSolution = State(initialValue: draft.imageData != nil)
        _detectedBlocks = State(initialValue: multiple ? blocks : [])
    }

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var matchedQuestion: Question? {
        guard !trimmedText.isEmpty else { return nil }
        return app.library.match(text: trimmedText)
    }

    private var needsAI: Bool {
        matchedQuestion == nil && app.isAIConnected
    }

    private var primaryTitle: String {
        if matchedQuestion != nil {
            return directSolution ? "直接看分步解析" : "开始做题"
        }
        if app.isAIConnected {
            if aiErrorMessage != nil {
                return "先用本地引导继续"
            }
            return directSolution ? "AI 搜题解析" : "让 AI 老师读题"
        }
        return "开始思考"
    }

    private var primaryIcon: String {
        if directSolution && (matchedQuestion != nil || (app.isAIConnected && aiErrorMessage == nil)) {
            return "text.viewfinder"
        }
        if matchedQuestion != nil { return "arrow.right" }
        if app.isAIConnected && aiErrorMessage == nil { return "checkmark.seal" }
        return "arrow.right"
    }

    private var directToggleTitle: String {
        directSolution ? "先自己做一遍" : "直接看完整解析"
    }

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    TopBar(
                        title: "确认题目",
                        subtitle: "识别可能有误，确认后再搜题",
                        leadingIcon: "chevron.left",
                        leadingLabel: "返回",
                        onLeading: onBack
                    )
                    .padding(.horizontal, -AppTheme.horizontalPadding)

                    titleBlock
                    imagePreview
                    editorCard
                    if detectedBlocks.count > 1 && !didEditText {
                        blockPicker
                    }
                    subjectSection
                    if let aiErrorMessage {
                        InlineNotice(text: "AI 老师暂时没回应：\(aiErrorMessage)", tone: .danger)
                    }
                    startButtons
                        .padding(.top, 2)
                    modeNotice
                }
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.top, 2)
                .padding(.bottom, 34)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.immediately)

            if isPreparing {
                AgentProgressOverlay(stage: agentStage)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isPreparing)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .onChange(of: text) { _, _ in
            if aiErrorMessage != nil { aiErrorMessage = nil }
            if !detectedBlocks.contains(text) { didEditText = true }
        }
        .onChange(of: subject) { _, _ in
            if aiErrorMessage != nil { aiErrorMessage = nil }
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 5) {
            Eyebrow(text: directSolution ? "拍照搜题" : "开始之前")
            Text("先核对一下题目")
                .font(.display(.title, weight: .bold))
                .foregroundStyle(AppTheme.ink)
            Text("识别不准可直接修改；确认后 AI 分步解析并独立验算。")
                .font(.app(.footnote))
                .foregroundStyle(AppTheme.inkSecondary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var imagePreview: some View {
        if let data = draft.imageData, let image = UIImage(data: data) {
            VStack(alignment: .leading, spacing: 8) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .frame(maxHeight: 190)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(AppTheme.stroke, lineWidth: 1)
                    )
                Text("识别自上方照片，可对照检查")
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
        }
    }

    private var editorCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("题目内容")
                .font(.app(.subheadline, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text("把题目写在这里，例如：计算 1/2 + 1/3 = ？")
                        .font(.app(.body))
                        .foregroundStyle(AppTheme.inkTertiary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 16)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $text)
                    .font(.app(.body))
                    .foregroundStyle(AppTheme.ink)
                    .scrollContentBackground(.hidden)
                    .focused($editorFocused)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 8)
                    .frame(minHeight: 112)
                    .accessibilityIdentifier("confirm.textEditor")
                    .accessibilityLabel("题目内容")
            }
            .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(editorFocused ? AppTheme.brand : AppTheme.stroke, lineWidth: editorFocused ? 1.5 : 1)
            )
            Text("提示：文字越完整，讲解越准确。")
                .font(.app(.caption))
                .foregroundStyle(AppTheme.inkSecondary)
        }
    }

    private var blockPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("照片里有 \(detectedBlocks.count) 道题，选择要搜的那一道：")
                .font(.app(.footnote, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(Array(detectedBlocks.enumerated()), id: \.offset) { index, block in
                        let selected = trimmedText == block.trimmingCharacters(in: .whitespacesAndNewlines)
                        Button {
                            editorFocused = false
                            text = block
                        } label: {
                            Text("第 \(index + 1) 题")
                                .font(.app(.footnote, weight: .semibold))
                                .foregroundStyle(selected ? AppTheme.onInk : AppTheme.ink)
                                .padding(.horizontal, 12)
                                .frame(height: 40)
                                .background(selected ? AppTheme.inkFill : AppTheme.card, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .strokeBorder(selected ? Color.clear : AppTheme.stroke, lineWidth: 1)
                                )
                        }
                        .buttonStyle(PressableStyle(scale: 0.96))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .accessibilityIdentifier("confirm.block.\(index)")
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    private var subjectSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("科目")
                .font(.app(.subheadline, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(Subject.allCases) { item in
                        SelectableChip(
                            title: item.shortName,
                            icon: item.symbolName,
                            isSelected: subject == item,
                            testID: "confirm.subject.\(item.rawValue)"
                        ) {
                            subject = item
                        }
                    }
                }
                .padding(.vertical, 2)
            }
            .scrollIndicators(.hidden)
        }
    }

    @ViewBuilder
    private var modeNotice: some View {
        if matchedQuestion != nil {
            InlineNotice(
                text: directSolution
                    ? "已匹配到内置题库，可直接查看分步解析、答案和同类题。"
                    : "已匹配到内置题库，可以离线做题：分层提示、判题、解析和同类题都可用。",
                icon: "checkmark.seal",
                tone: .positive
            )
            .accessibilityIdentifier("confirm.matchedNotice")
        } else if aiErrorMessage == nil && app.isAIConnected {
            InlineNotice(
                text: directSolution
                    ? "AI 会先梳理条件并分步推导，再做一次独立验算，最后给出讲解和同类题。题目文字会发送到你配置的 AI 服务。"
                    : "AI 读题后会先给出提示和答案，等你作答后再批改、归因并生成同类题。题目文字会发送到你配置的 AI 服务。",
                icon: "exclamationmark.triangle",
                tone: .info
            )
        } else if aiErrorMessage == nil {
            InlineNotice(
                text: "本地引导模式：只提供思考提示，不提供标准答案。连接 AI 老师后就能拍照搜题、分步讲解和独立验算；内置题库的题目仍可完整学习。",
                icon: "iphone",
                tone: .warm
            )
        }
    }

    private var startButtons: some View {
        VStack(spacing: 4) {
            PrimaryButton(
                primaryTitle,
                icon: primaryIcon,
                isEnabled: !trimmedText.isEmpty,
                isLoading: isPreparing,
                testID: "confirm.start"
            ) {
                start()
            }

            if matchedQuestion != nil || (app.isAIConnected && aiErrorMessage == nil) {
                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        directSolution.toggle()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: directSolution ? "pencil.line" : "text.viewfinder")
                            .font(.system(size: 12, weight: .semibold))
                        Text(directToggleTitle)
                            .font(.app(.footnote, weight: .semibold))
                    }
                    .foregroundStyle(AppTheme.brand)
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle(scale: 0.97))
                .accessibilityIdentifier("confirm.directToggle")
            }
        }
    }

    private func start() {
        let query = trimmedText
        guard !query.isEmpty else { return }
        editorFocused = false

        if let matched = matchedQuestion {
            if directSolution {
                begin(with: matched, modeTitle: "搜题解析", direct: true, agentNote: "来自内置题库，直接展示分步解析。")
            } else {
                begin(with: matched, modeTitle: "答疑", direct: false)
            }
            return
        }
        if aiErrorMessage == nil, let provider = app.makeAIProvider() {
            prepareWithAI(provider: provider, query: query)
            return
        }
        let guide = LocalGuideBuilder.makeQuestion(text: query, subject: subject, grade: app.store.profileSnapshot.grade)
        begin(with: guide, modeTitle: "本地引导")
    }

    private func prepareWithAI(provider: any TutorAIProviding, query: String) {
        isPreparing = true
        aiErrorMessage = nil
        agentStage = .reading
        let grade = app.store.profileSnapshot.grade
        let selectedSubject = subject
        let wantsDirect = directSolution
        let imageContext: String? = draft.imageData == nil ? nil : "题目来自一张拍照图片，已在本机用 OCR 识别为上方文字；请留意数字、符号和上下标可能识别有误。"
        Task {
            do {
                let prepared = try await provider.prepare(
                    TutorPrepareInput(questionText: query, subject: selectedSubject, grade: grade, imageContext: imageContext)
                )
                var question = prepared.makeQuestion(stem: query, subject: selectedSubject, grade: grade)

                await MainActor.run { agentStage = .solving }
                await MainActor.run { agentStage = .verifying }
                var verification: AIVerification?
                var verificationFailed = false
                do {
                    verification = try await provider.verify(
                        TutorVerifyInput(question: question, grade: grade, originalText: query)
                    )
                } catch {
                    verificationFailed = true
                }

                await MainActor.run { agentStage = .formatting }
                var agentNote = prepared.feedback.trimmingCharacters(in: .whitespacesAndNewlines)
                if let verification {
                    question = question.applying(verification)
                    switch verification.verdict {
                    case .verified:
                        let summary = verification.summary.isEmpty ? "独立验算通过。" : verification.summary
                        agentNote = "\(summary)（已独立验算 · 置信度 \(Int((verification.confidence * 100).rounded()))%）"
                    case .revise:
                        let summary = verification.summary.isEmpty ? "已根据独立验算修正答案与步骤。" : verification.summary
                        agentNote = "\(summary)（已修正并复核 · 置信度 \(Int((verification.confidence * 100).rounded()))%）"
                    case .needsClarification:
                        let ask = verification.clarificationQuestion.isEmpty ? "题目识别可能不完整，请核对题干是否缺少条件。" : verification.clarificationQuestion
                        agentNote = "需要确认：\(ask)"
                    }
                } else if verificationFailed {
                    agentNote = "独立验算暂未完成，请结合课本核对答案与步骤。"
                }

                await MainActor.run {
                    let launch = SolveLaunch(
                        question: question,
                        source: .tutor,
                        isReview: app.store.progress(for: question.id) != nil,
                        modeTitle: wantsDirect ? "AI 搜题" : "AI 答疑",
                        allowsVariant: true,
                        finishTitle: "完成",
                        startInExplanation: wantsDirect,
                        agentNote: agentNote.isEmpty ? nil : agentNote
                    )
                    isPreparing = false
                    onStart(launch)
                }
            } catch {
                await MainActor.run {
                    isPreparing = false
                    aiErrorMessage = friendlyMessage(error)
                }
            }
        }
    }

    private func begin(with question: Question, modeTitle: String, direct: Bool = false, agentNote: String? = nil) {
        onStart(SolveLaunch(
            question: question,
            source: .tutor,
            isReview: app.store.progress(for: question.id) != nil,
            modeTitle: modeTitle,
            allowsVariant: true,
            startInExplanation: direct && !question.isLocalGuide && !question.answer.isEmpty,
            agentNote: agentNote
        ))
    }
}

// MARK: - Shared helpers

func friendlyMessage(_ error: Error) -> String {
    if let localized = error as? LocalizedError, let description = localized.errorDescription, !description.isEmpty {
        return description
    }
    return error.localizedDescription
}

struct AppProcessingOverlay: View {
    let text: String

    var body: some View {
        ZStack {
            AppTheme.scrim.opacity(0.24)
                .ignoresSafeArea()
            VStack(spacing: 12) {
                ProgressView()
                    .controlSize(.large)
                    .tint(AppTheme.brand)
                Text(text)
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 22)
            .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(AppTheme.stroke, lineWidth: 1)
            )
            .shadow(color: AppTheme.shadow.opacity(0.18), radius: 16, x: 0, y: 8)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(text)
    }
}
