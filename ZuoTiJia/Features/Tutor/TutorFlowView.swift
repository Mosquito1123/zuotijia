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
                    path.append(.solve(makeSolveLaunch(for: question, progressNote: "从示例开始")))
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
                path = [.solve(makeSolveLaunch(for: question, progressNote: "从示例开始"))]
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

    private func makeSolveLaunch(for question: Question, progressNote: String) -> SolveLaunch {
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
                        title: "答疑",
                        subtitle: "先思考，再讲解",
                        leadingIcon: "xmark",
                        leadingLabel: "关闭",
                        onLeading: onClose
                    )
                    .padding(.horizontal, -AppTheme.horizontalPadding)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("把卡住的那道题，\n交给我。")
                            .font(.display(.largeTitle, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                            .lineSpacing(2)
                        Text("拍下来、从相册选，或者直接打出来。识别后可以先核对文字，再开始。")
                            .font(.app(.body))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .lineSpacing(2.5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)

                    captureCard
                        .padding(.horizontal, AppTheme.horizontalPadding)

                    if !app.isAIConnected {
                        localModeCard
                            .padding(.horizontal, AppTheme.horizontalPadding)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "没想好问什么？试试示例", subtitle: "这些题目离线也能完整学习。")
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

    private var captureCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "camera.viewfinder")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.brand)
                    .frame(width: 36, height: 36)
                    .background(AppTheme.brandSoft, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("题目拍清楚，文字更准确")
                        .font(.app(.subheadline, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                    Text("尽量拍全题干和选项，避免反光")
                        .font(.app(.caption))
                        .foregroundStyle(AppTheme.inkSecondary)
                }
            }

            HStack(spacing: 10) {
                PrimaryButton("拍照", icon: "camera", isEnabled: cameraAvailable, testID: "tutor.camera") {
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
                Text("当前设备没有可用相机，可以用相册或手动输入。")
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
                Text("现在是本地引导模式")
                    .font(.app(.footnote, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("示例题可以完整学习；其他题目只会得到思考提示，不提供标准答案。")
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

// MARK: - Confirm

struct ConfirmQuestionView: View {
    @Environment(AppModel.self) private var app
    let draft: TutorDraft
    let onBack: () -> Void
    let onStart: (SolveLaunch) -> Void

    @State private var text: String
    @State private var subject: Subject
    @State private var isPreparing = false
    @State private var aiErrorMessage: String?
    @FocusState private var editorFocused: Bool

    init(draft: TutorDraft, onBack: @escaping () -> Void, onStart: @escaping (SolveLaunch) -> Void) {
        self.draft = draft
        self.onBack = onBack
        self.onStart = onStart
        _text = State(initialValue: draft.text)
        _subject = State(initialValue: draft.subject)
    }

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var matchedQuestion: Question? {
        guard !trimmedText.isEmpty else { return nil }
        return app.library.match(text: trimmedText)
    }

    private var primaryTitle: String {
        if matchedQuestion != nil { return "开始答疑" }
        if app.isAIConnected {
            return aiErrorMessage == nil ? "请老师读题" : "先用本地引导继续"
        }
        return "开始思考"
    }

    private var primaryIcon: String {
        if matchedQuestion != nil { return "arrow.right" }
        if app.isAIConnected && aiErrorMessage == nil { return "checkmark.seal" }
        return "arrow.right"
    }

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    TopBar(
                        title: "确认题目",
                        subtitle: "识别可能有误，确认后再开始",
                        leadingIcon: "chevron.left",
                        leadingLabel: "返回",
                        onLeading: onBack
                    )
                    .padding(.horizontal, -AppTheme.horizontalPadding)

                    titleBlock
                    imagePreview
                    editorCard
                    subjectSection
                    modeNotice
                    if let aiErrorMessage {
                        InlineNotice(text: "AI 老师暂时没回应：\(aiErrorMessage)", tone: .danger)
                    }
                    PrimaryButton(
                        primaryTitle,
                        icon: primaryIcon,
                        isEnabled: !trimmedText.isEmpty,
                        isLoading: isPreparing,
                        testID: "confirm.start"
                    ) {
                        start()
                    }
                    .padding(.top, 2)
                }
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.top, 2)
                .padding(.bottom, 34)
            }
            .scrollIndicators(.hidden)

            if isPreparing {
                AppProcessingOverlay(text: "AI 老师正在读题…")
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isPreparing)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .onChange(of: text) { _, _ in
            if aiErrorMessage != nil { aiErrorMessage = nil }
        }
        .onChange(of: subject) { _, _ in
            if aiErrorMessage != nil { aiErrorMessage = nil }
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Eyebrow(text: "开始之前")
            Text("先核对一下题目")
                .font(.display(.title, weight: .bold))
                .foregroundStyle(AppTheme.ink)
            Text("识别不完整或看错了，可以直接在下面修改。")
                .font(.app(.subheadline))
                .foregroundStyle(AppTheme.inkSecondary)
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
                    .frame(maxHeight: 170)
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
                    .frame(minHeight: 160)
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

    private var subjectSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("科目")
                .font(.app(.subheadline, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
            FlowLayout(spacing: 8, lineSpacing: 8) {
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
        }
    }

    @ViewBuilder
    private var modeNotice: some View {
        if matchedQuestion != nil {
            InlineNotice(
                text: "已匹配到内置示例题，可以离线完整学习：分层提示、解析、判题和同类题都可用。",
                icon: "checkmark.seal",
                tone: .positive
            )
            .accessibilityIdentifier("confirm.matchedNotice")
        } else if aiErrorMessage == nil && app.isAIConnected {
            InlineNotice(
                text: "将由 \(app.aiModeLabel) 读题并生成提示与解析，可能需要几秒钟。题目文字会发送到你配置的 AI 服务。",
                icon: "exclamationmark.triangle",
                tone: .info
            )
        } else if aiErrorMessage == nil {
            InlineNotice(
                text: "本地引导模式：只提供思考提示，不提供标准答案。连接 AI 老师后可以讲解任意题目；内置示例题仍可完整学习。",
                icon: "iphone",
                tone: .warm
            )
        }
    }

    private func start() {
        let query = trimmedText
        guard !query.isEmpty else { return }
        editorFocused = false

        if let matched = matchedQuestion {
            begin(with: matched, modeTitle: "答疑")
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
        let grade = app.store.profileSnapshot.grade
        let selectedSubject = subject
        let imageContext: String? = draft.imageData == nil ? nil : "题目来自一张图片，已在本机识别为上方文字。"
        Task {
            do {
                let prepared = try await provider.prepare(
                    TutorPrepareInput(questionText: query, subject: selectedSubject, grade: grade, imageContext: imageContext)
                )
                let question = prepared.makeQuestion(stem: query, subject: selectedSubject, grade: grade)
                await MainActor.run {
                    isPreparing = false
                    onStart(SolveLaunch(
                        question: question,
                        source: .tutor,
                        isReview: app.store.progress(for: question.id) != nil,
                        modeTitle: "AI 答疑",
                        allowsVariant: true
                    ))
                }
            } catch {
                await MainActor.run {
                    isPreparing = false
                    aiErrorMessage = friendlyMessage(error)
                }
            }
        }
    }

    private func begin(with question: Question, modeTitle: String) {
        onStart(SolveLaunch(
            question: question,
            source: .tutor,
            isReview: app.store.progress(for: question.id) != nil,
            modeTitle: modeTitle,
            allowsVariant: true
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
