import PhotosUI
import SwiftUI
import UIKit
import ZuoTiJiaCore

struct HomeworkItemDraft: Identifiable, Equatable {
    let id: UUID
    var stem: String
    var answer: String

    init(id: UUID = UUID(), stem: String = "", answer: String = "") {
        self.id = id
        self.stem = stem
        self.answer = answer
    }
}

struct HomeworkDraft: Equatable {
    var subject: Subject
    var items: [HomeworkItemDraft]
}

enum HomeworkVerdict: String {
    case correct
    case incorrect
    case needsReview
    case ungraded

    var title: String {
        switch self {
        case .correct: "正确"
        case .incorrect: "需订正"
        case .needsReview: "需自查"
        case .ungraded: "未批改"
        }
    }

    var icon: String {
        switch self {
        case .correct: "checkmark"
        case .incorrect: "pencil"
        case .needsReview: "checkmark.seal.fill"
        case .ungraded: "questionmark"
        }
    }

    var tint: Color {
        switch self {
        case .correct: AppTheme.success
        case .incorrect: AppTheme.coralInk
        case .needsReview: AppTheme.sky
        case .ungraded: AppTheme.inkSecondary
        }
    }

    var soft: Color {
        switch self {
        case .correct: AppTheme.successSoft
        case .incorrect: AppTheme.coralSoft
        case .needsReview: AppTheme.skySoft
        case .ungraded: AppTheme.canvas
        }
    }
}

struct HomeworkResult: Identifiable {
    let id = UUID()
    let stem: String
    let studentAnswer: String
    let verdict: HomeworkVerdict
    let referenceAnswer: String
    let steps: [SolutionStep]
    let errorType: ErrorType?
    let feedback: String
    let sourceNote: String
}

enum HomeworkQuestionSplitter {
    private static let markerRegex = try! NSRegularExpression(
        pattern: #"(?m)^[ \t]*(?:(?:第[ \t]*)?(\d{1,2})[ \t]*[.、．)）]|第[ \t]*(\d{1,2})[ \t]*题[ \t]*[.、．:：]?|[（(](\d{1,2})[）)])[ \t]*"#
    )

    /// 将 OCR 文本按题号切分为多道题；没有题号时按空行分段，否则整体视为一题。
    static func split(_ raw: String) -> [String] {
        let text = raw.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let nsRange = NSRange(trimmed.startIndex..<trimmed.endIndex, in: trimmed)
        let matches = markerRegex.matches(in: trimmed, options: [], range: nsRange)
        if matches.count >= 2 {
            var blocks: [String] = []
            for (index, match) in matches.enumerated() {
                let start = match.range.location
                let end = index + 1 < matches.count ? matches[index + 1].range.location : nsRange.length
                let blockRange = NSRange(location: start, length: end - start)
                if let range = Range(blockRange, in: trimmed) {
                    let block = String(trimmed[range]).trimmingCharacters(in: .whitespacesAndNewlines)
                    if !block.isEmpty { blocks.append(block) }
                }
            }
            if !blocks.isEmpty { return Array(blocks.prefix(12)) }
        }

        let paragraphs = trimmed
            .components(separatedBy: "\n")
            .reduce(into: [String]()) { result, line in
                if line.trimmingCharacters(in: .whitespaces).isEmpty {
                    if !result.isEmpty, !(result.last ?? "").isEmpty { result.append("") }
                } else {
                    if result.isEmpty || result[result.count - 1].isEmpty {
                        result.append(line)
                    } else {
                        result[result.count - 1] += "\n" + line
                    }
                }
            }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if paragraphs.count > 1 { return Array(paragraphs.prefix(12)) }
        return [trimmed]
    }
}

struct HomeworkFlowView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let launch: HomeworkLaunch

    private enum Stage {
        case entry
        case setup
        case results
    }

    @State private var stage: Stage = .entry
    @State private var draft = HomeworkDraft(subject: .math, items: [])
    @State private var results: [HomeworkResult] = []
    @State private var isGrading = false
    @State private var gradingText = "正在批改…"
    @State private var errorMessage: String?

    @State private var showCamera = false
    @State private var showPhotoPicker = false
    @State private var pickedItem: PhotosPickerItem?
    @State private var isRecognizing = false
    @State private var cameraAvailable = CameraPicker.isCameraAvailable

    private var processing: Bool {
        isRecognizing || isGrading
    }

    private var processingText: String {
        isGrading ? gradingText : "正在识别作业…"
    }

    var body: some View {
        ZStack {
            AppBackground()
            switch stage {
            case .entry:
                entryContent
            case .setup:
                setupContent
            case .results:
                resultsContent
            }

            if processing {
                AppProcessingOverlay(text: processingText)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: processing)
        .animation(.easeInOut(duration: 0.25), value: stage)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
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

    // MARK: - Entry

    private var entryContent: some View {
        VStack(spacing: 0) {
            TopBar(
                title: "检查作业",
                subtitle: "拍一页，逐题确认后批改",
                leadingIcon: "xmark",
                leadingLabel: "关闭",
                onLeading: { dismiss() }
            )
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Eyebrow(text: "整页检查")
                        Text("整页作业，\n一起检查。")
                            .font(.display(.largeTitle, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                            .lineSpacing(2)
                        Text("先识别并按题号拆分，再由你核对题干、补上答案，最后统一批改。错题会自动收进错题本。")
                            .font(.app(.body))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .lineSpacing(2.5)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 12) {
                            Image(systemName: "doc.viewfinder")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(AppTheme.brand)
                                .frame(width: 36, height: 36)
                                .background(AppTheme.brandSoft, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("一页作业，一次拍全")
                                    .font(.app(.subheadline, weight: .bold))
                                    .foregroundStyle(AppTheme.ink)
                                Text("按题号换行，识别和拆分会更准确")
                                    .font(.app(.caption))
                                    .foregroundStyle(AppTheme.inkSecondary)
                            }
                        }

                        HStack(spacing: 10) {
                            PrimaryButton("拍照", icon: "camera", isEnabled: cameraAvailable, testID: "homework.camera") {
                                showCamera = true
                            }
                            PrimaryButton("从相册选", icon: "photo.on.rectangle", kind: .soft, testID: "homework.photo") {
                                showPhotoPicker = true
                            }
                        }

                        Button {
                            draft = HomeworkDraft(subject: .math, items: [HomeworkItemDraft()])
                            stage = .setup
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "keyboard")
                                    .font(.system(size: 14, weight: .semibold))
                                Text("手动录入题目")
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
                        .accessibilityIdentifier("homework.manual")

                        if !cameraAvailable {
                            Text("当前设备没有可用相机，可以用相册、手动录入，或直接试示例作业。")
                                .font(.app(.caption))
                                .foregroundStyle(AppTheme.inkSecondary)
                        }
                    }
                    .surfaceCard(padding: 18, radius: 16, shadow: false)

                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "没带作业？试试示例", subtitle: "3 道数学题，其中 2 道故意做错，体验批改与错题收录。")
                        PrimaryButton("用示例作业试试", icon: "doc.text", kind: .soft, testID: "homework.sample") {
                            loadSample()
                        }
                    }

                    InlineNotice(
                        text: app.isAIConnected
                            ? "已连接 \(app.aiModeLabel)：内置示例题会离线精确判题，其他题目交给 AI 老师批改，结果仅供参考；做错的题会自动收进错题本。"
                            : "本地引导模式：内置示例题库中的题目可以精确判题；其他题目会标记为「未批改」。连接 AI 老师后，可以批改任意题目。",
                        icon: app.isAIConnected ? "sparkles" : "iphone",
                        tone: app.isAIConnected ? .positive : .warm
                    )
                }
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.top, 4)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
        }
    }

    // MARK: - Setup

    private var validDraftCount: Int {
        draft.items.filter { !$0.stem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.count
    }

    private var setupContent: some View {
        VStack(spacing: 0) {
            TopBar(
                title: "确认作业",
                subtitle: "共 \(draft.items.count) 题 · 核对题干并补上你的答案",
                leadingIcon: "chevron.left",
                leadingLabel: "返回",
                onLeading: { stage = .entry }
            )
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    InlineNotice(
                        text: "识别结果可能不完整或有错字：请检查题干，并在每题下方填写你的答案（填空、选择或关键步骤）。留空会按未作答处理。",
                        icon: "checklist",
                        tone: .info
                    )

                    VStack(alignment: .leading, spacing: 8) {
                        Text("科目")
                            .font(.app(.subheadline, weight: .semibold))
                            .foregroundStyle(AppTheme.ink)
                        FlowLayout(spacing: 8, lineSpacing: 8) {
                            ForEach(Subject.allCases) { subject in
                                SelectableChip(
                                    title: subject.shortName,
                                    icon: subject.symbolName,
                                    isSelected: draft.subject == subject,
                                    testID: "homework.subject.\(subject.rawValue)"
                                ) {
                                    draft.subject = subject
                                }
                            }
                        }
                    }

                    ForEach($draft.items) { $item in
                        let index = draft.items.firstIndex(where: { $0.id == item.id }) ?? 0
                        HomeworkItemEditor(
                            index: index,
                            stem: $item.stem,
                            answer: $item.answer,
                            canDelete: draft.items.count > 1
                        ) {
                            removeItem(id: item.id)
                        }
                    }

                    Button {
                        draft.items.append(HomeworkItemDraft())
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: 14, weight: .bold))
                            Text("添加一题")
                                .font(.app(.subheadline, weight: .semibold))
                        }
                        .foregroundStyle(AppTheme.brand)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(AppTheme.brand.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle(scale: 0.98))
                    .accessibilityIdentifier("homework.addItem")

                    Text("批改会记录作答并更新学习报告；错题会自动收录并给出初步归因，你可以在错题本里调整。")
                        .font(.app(.caption))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)

            VStack(spacing: 0) {
                PrimaryButton(
                    "开始批改（\(validDraftCount) 题）",
                    icon: "checkmark.seal.fill",
                    isEnabled: validDraftCount > 0 && !isGrading,
                    testID: "homework.grade"
                ) {
                    Task { await gradeDraft() }
                }
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.top, 10)
                .padding(.bottom, 8)
            }
            .background(
                LinearGradient(colors: [AppTheme.canvas.opacity(0), AppTheme.canvas, AppTheme.canvas], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
        }
    }

    private func removeItem(id: UUID) {
        guard draft.items.count > 1 else { return }
        draft.items.removeAll { $0.id == id }
    }

    // MARK: - Results

    private var correctCount: Int { results.filter { $0.verdict == .correct }.count }
    private var incorrectCount: Int { results.filter { $0.verdict == .incorrect }.count }
    private var reviewCount: Int { results.filter { $0.verdict == .needsReview }.count }
    private var ungradedCount: Int { results.filter { $0.verdict == .ungraded }.count }
    private var gradedCount: Int { correctCount + incorrectCount }

    private var scoreHeadline: String {
        if gradedCount == 0 {
            return "共 \(results.count) 题，暂时没有可自动批改的题"
        }
        return "答对 \(correctCount) / \(gradedCount) 题"
    }

    private var resultsContent: some View {
        VStack(spacing: 0) {
            TopBar(
                title: "批改结果",
                subtitle: "\(draft.subject.displayName) · 共 \(results.count) 题",
                leadingIcon: "xmark",
                leadingLabel: "关闭",
                onLeading: { dismiss() }
            )
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            CorrectionStamp(
                                text: incorrectCount == 0 && ungradedCount == 0 && reviewCount == 0 ? "全对" : "批改完成",
                                tint: incorrectCount == 0 && ungradedCount == 0 && reviewCount == 0 ? AppTheme.success : AppTheme.brand,
                                background: incorrectCount == 0 && ungradedCount == 0 && reviewCount == 0 ? AppTheme.successSoft : AppTheme.brandSoft
                            )
                            Text("\(draft.subject.displayName) · 共 \(results.count) 题")
                                .font(.app(.footnote, weight: .medium))
                                .foregroundStyle(AppTheme.inkSecondary)
                            Spacer(minLength: 0)
                        }
                        Text(scoreHeadline)
                            .font(.display(.title, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("homework.score")
                        Text(scoreDetailText)
                            .font(.app(.footnote))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Hairline()
                        HStack(spacing: 12) {
                            StatCell(value: "\(correctCount)", label: "答对", tint: AppTheme.success)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            StatCell(value: "\(incorrectCount)", label: "需订正", tint: AppTheme.coralInk)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            if reviewCount > 0 {
                                StatCell(value: "\(reviewCount)", label: "需自查")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            if ungradedCount > 0 {
                                StatCell(value: "\(ungradedCount)", label: "未批改")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                    .surfaceCard(padding: 18, radius: 16, fill: AppTheme.card, shadow: false)
                    .overlay(alignment: .top) {
                        Rectangle()
                            .fill(AppTheme.brand)
                            .frame(height: 4)
                            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 16, topTrailingRadius: 16))
                    }

                    if incorrectCount > 0 {
                        InlineNotice(
                            text: "做错的 \(incorrectCount) 题已经自动收进错题本，并填好了初步错因。批改结果和归因仅供参考，可以在错题本里调整。",
                            icon: "book.closed.fill",
                            tone: .info
                        )
                        .accessibilityIdentifier("homework.incorrectNotice")
                    }

                    if ungradedCount > 0 || reviewCount > 0 {
                        InlineNotice(
                            text: ungradedText,
                            icon: app.isAIConnected ? "sparkles" : "iphone",
                            tone: .warm
                        )
                        .accessibilityIdentifier("homework.ungradedNotice")
                    }

                    ForEach(Array(results.enumerated()), id: \.element.id) { index, result in
                        resultCard(result, index: index)
                    }

                    PrimaryButton("完成", icon: "checkmark", testID: "homework.finish") {
                        dismiss()
                    }
                    if incorrectCount > 0 {
                        PrimaryButton("去错题本复习", icon: "book.closed.fill", kind: .soft, testID: "homework.goMistakes") {
                            app.router.selectedTab = .mistakes
                            dismiss()
                        }
                    }
                }
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.top, 4)
                .padding(.bottom, 34)
            }
            .scrollIndicators(.hidden)
        }
    }

    private var scoreDetailText: String {
        var parts: [String] = []
        if gradedCount > 0 {
            parts.append("需订正 \(incorrectCount) 题")
        }
        if reviewCount > 0 { parts.append("需自查 \(reviewCount) 题") }
        if ungradedCount > 0 { parts.append("未批改 \(ungradedCount) 题") }
        if parts.isEmpty { parts.append("全部答对") }
        return parts.joined(separator: " · ")
    }

    private var ungradedText: String {
        var parts: [String] = []
        if reviewCount > 0 {
            parts.append("有 \(reviewCount) 题需要对照解析自查，没有自动计分。")
        }
        if ungradedCount > 0 {
            parts.append(app.isAIConnected
                         ? "有 \(ungradedCount) 题这次没有批改成功，可以稍后重试，或回到首页用「拍照答疑」单题学习。"
                         : "有 \(ungradedCount) 题不在内置示例题库里，当前没有批改。连接 AI 老师后可以批改任意题目。")
        }
        return parts.joined(separator: " ")
    }

    private func resultCard(_ result: HomeworkResult, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Text(String(format: "%02d", index + 1))
                    .font(.display(.caption, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(result.verdict.tint)
                Text("第 \(index + 1) 题")
                    .font(.display(.subheadline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Spacer(minLength: 4)
                CorrectionStamp(text: result.verdict.title, tint: result.verdict.tint, background: result.verdict.soft)
            }

            Text(result.stem)
                .font(.display(.body, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(3)
                .lineLimit(4)
                .fixedSize(horizontal: false, vertical: true)

            if result.verdict != .ungraded {
                VStack(alignment: .leading, spacing: 8) {
                    answerLine(label: "你的答案", value: result.studentAnswer.isEmpty ? "未作答" : result.studentAnswer)
                    if !result.referenceAnswer.isEmpty {
                        answerLine(label: "参考答案", value: result.referenceAnswer)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            if let errorType = result.errorType {
                HStack(spacing: 8) {
                    Text("初步错因")
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.inkSecondary)
                    ErrorTypeBadge(errorType: errorType)
                }
            }

            if !result.feedback.isEmpty {
                Text(result.feedback)
                    .font(.app(.footnote))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !result.steps.isEmpty {
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(Array(result.steps.enumerated()), id: \.offset) { stepIndex, step in
                            HStack(alignment: .top, spacing: 8) {
                                Text("\(stepIndex + 1)")
                                    .font(.app(.caption, weight: .heavy))
                                    .foregroundStyle(AppTheme.brand)
                                    .frame(width: 22, height: 22)
                                    .background(AppTheme.brandSoft, in: Circle())
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(step.title)
                                        .font(.app(.footnote, weight: .bold))
                                        .foregroundStyle(AppTheme.ink)
                                    Text(step.detail)
                                        .font(.app(.footnote))
                                        .foregroundStyle(AppTheme.inkSecondary)
                                        .lineSpacing(2)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 0)
                            }
                        }
                    }
                    .padding(.top, 8)
                } label: {
                    Text("查看解析")
                        .font(.app(.footnote, weight: .semibold))
                        .foregroundStyle(AppTheme.brand)
                }
                .tint(AppTheme.brand)
                .accessibilityIdentifier("homework.steps.\(index)")
            }

            Text(result.sourceNote)
                .font(.app(.caption2, weight: .medium))
                .foregroundStyle(AppTheme.inkSecondary)
        }
        .notebookCard(padding: 16, radius: 14, margin: result.verdict.tint)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("homework.result.\(index)")
    }

    private func answerLine(label: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(label)
                .font(.app(.caption, weight: .semibold))
                .foregroundStyle(AppTheme.inkSecondary)
                .frame(width: 58, alignment: .leading)
            Text(value)
                .font(.app(.subheadline, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: - Capture

    private func loadSample() {
        let ids = ["math-fraction-add", "math-triangle-area", "math-linear-equation"]
        let answers = ["2/5", "12", "12"]
        var items: [HomeworkItemDraft] = []
        for (index, id) in ids.enumerated() {
            if let question = app.library.question(id: id) {
                items.append(HomeworkItemDraft(stem: question.stem, answer: answers[index]))
            }
        }
        guard !items.isEmpty else { return }
        draft = HomeworkDraft(subject: .math, items: items)
        results = []
        withAnimation(.snappy(duration: 0.25)) { stage = .setup }
    }

    private func process(_ image: UIImage) {
        isRecognizing = true
        errorMessage = nil
        Task {
            do {
                let text = try await OCRService.recognizeText(in: image)
                let blocks = HomeworkQuestionSplitter.split(text)
                guard !blocks.isEmpty else { throw OCRServiceError.noText }
                let subject = blocks.compactMap { app.library.match(text: $0)?.subject }.first ?? .math
                await MainActor.run {
                    isRecognizing = false
                    draft = HomeworkDraft(subject: subject, items: blocks.map { HomeworkItemDraft(stem: $0) })
                    results = []
                    withAnimation(.snappy(duration: 0.25)) { stage = .setup }
                }
            } catch {
                await MainActor.run {
                    isRecognizing = false
                    errorMessage = friendlyMessage(error)
                }
            }
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem) {
        isRecognizing = true
        errorMessage = nil
        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else {
                    throw OCRServiceError.invalidImage
                }
                let text = try await OCRService.recognizeText(in: image)
                let blocks = HomeworkQuestionSplitter.split(text)
                guard !blocks.isEmpty else { throw OCRServiceError.noText }
                let subject = blocks.compactMap { app.library.match(text: $0)?.subject }.first ?? .math
                await MainActor.run {
                    isRecognizing = false
                    pickedItem = nil
                    draft = HomeworkDraft(subject: subject, items: blocks.map { HomeworkItemDraft(stem: $0) })
                    results = []
                    withAnimation(.snappy(duration: 0.25)) { stage = .setup }
                }
            } catch {
                await MainActor.run {
                    isRecognizing = false
                    pickedItem = nil
                    errorMessage = friendlyMessage(error)
                }
            }
        }
    }

    // MARK: - Grading

    @MainActor
    private func gradeDraft() async {
        let items = draft.items
            .map { HomeworkItemDraft(id: $0.id, stem: $0.stem.trimmingCharacters(in: .whitespacesAndNewlines), answer: $0.answer.trimmingCharacters(in: .whitespacesAndNewlines)) }
            .filter { !$0.stem.isEmpty }
        guard !items.isEmpty, !isGrading else { return }
        isGrading = true
        isRecognizing = false
        let grade = app.store.profileSnapshot.grade
        let subject = draft.subject
        let provider = app.makeAIProvider()
        var newResults: [HomeworkResult] = []
        for (offset, item) in items.enumerated() {
            gradingText = "正在批改第 \(offset + 1) / \(items.count) 题…"
            let result = await gradeOne(item: item, index: offset + 1, subject: subject, grade: grade, provider: provider)
            newResults.append(result)
        }
        results = newResults
        isGrading = false
        stage = .results
    }

    private func gradeOne(
        item: HomeworkItemDraft,
        index: Int,
        subject: Subject,
        grade: Int,
        provider: (any TutorAIProviding)?
    ) async -> HomeworkResult {
        let matched = app.library.match(text: item.stem, subjectScope: subject)

        if let question = matched {
            let gradeResult = DeterministicGrader.grade(question: question, response: item.answer)
            switch gradeResult.correctness {
            case .correct:
                let tracked = app.store.progress(for: question.id) != nil
                _ = app.store.recordAttempt(
                    question: question,
                    isCorrect: true,
                    skipped: false,
                    usedHints: 0,
                    errorType: nil,
                    durationSeconds: 30,
                    source: .homeworkCheck,
                    isReview: tracked
                )
                _ = app.store.applyCorrectIfTracked(questionID: question.id)
                return HomeworkResult(
                    stem: item.stem,
                    studentAnswer: item.answer,
                    verdict: .correct,
                    referenceAnswer: question.answer,
                    steps: question.steps,
                    errorType: nil,
                    feedback: tracked ? "答对了，这道错题的复习进度已经向前推进。" : "答对了，步骤清楚。",
                    sourceNote: "内置示例题 · 自动判题"
                )

            case .incorrect:
                let skipped = item.answer.isEmpty
                let errorType = gradeResult.matchedMistake?.errorType ?? question.likelyErrorTypes.first ?? .method
                let note = gradeResult.matchedMistake?.message ?? "作业检查初步归因：\(errorType.displayName)。可以在错题本里调整。"
                let tracked = app.store.progress(for: question.id) != nil
                _ = app.store.recordAttempt(
                    question: question,
                    isCorrect: false,
                    skipped: skipped,
                    usedHints: 0,
                    errorType: errorType,
                    durationSeconds: 30,
                    source: .homeworkCheck,
                    isReview: tracked
                )
                _ = app.store.recordMistake(question: question, errorType: errorType, note: note)
                return HomeworkResult(
                    stem: item.stem,
                    studentAnswer: item.answer,
                    verdict: .incorrect,
                    referenceAnswer: question.answer,
                    steps: question.steps,
                    errorType: errorType,
                    feedback: note,
                    sourceNote: "内置示例题 · 自动判题"
                )

            case .needsReview:
                return HomeworkResult(
                    stem: item.stem,
                    studentAnswer: item.answer,
                    verdict: .needsReview,
                    referenceAnswer: question.answer,
                    steps: question.steps,
                    errorType: nil,
                    feedback: "这道题没有唯一客观答案，请对照参考答案和解析自查，本次不自动计分。",
                    sourceNote: "内置示例题 · 需自查"
                )
            }
        }

        guard let provider else {
            return HomeworkResult(
                stem: item.stem,
                studentAnswer: item.answer,
                verdict: .ungraded,
                referenceAnswer: "",
                steps: [],
                errorType: nil,
                feedback: "本地示例题库暂未收录这道题，当前没有批改。连接 AI 老师后可以批改任意题目，也可以回到首页用「拍照答疑」单题学习。",
                sourceNote: "未批改"
            )
        }

        do {
            let prepared = try await provider.prepare(TutorPrepareInput(questionText: item.stem, subject: subject, grade: grade))
            let question = prepared.makeQuestion(stem: item.stem, subject: subject, grade: grade)
            let evaluation = try await provider.evaluate(TutorEvaluateInput(
                question: question,
                studentAnswer: item.answer.isEmpty ? "（未作答）" : item.answer,
                grade: grade
            ))
            switch evaluation.correctness {
            case .correct:
                _ = app.store.recordAttempt(
                    question: question,
                    isCorrect: true,
                    skipped: false,
                    usedHints: 0,
                    errorType: nil,
                    durationSeconds: 30,
                    source: .homeworkCheck,
                    isReview: false
                )
                _ = app.store.applyCorrectIfTracked(questionID: question.id)
                return HomeworkResult(
                    stem: item.stem,
                    studentAnswer: item.answer,
                    verdict: .correct,
                    referenceAnswer: question.answer,
                    steps: question.steps,
                    errorType: nil,
                    feedback: evaluation.feedback.isEmpty ? "AI 老师判断答对了。" : evaluation.feedback,
                    sourceNote: "AI 批改 · 仅供参考"
                )

            case .incorrect:
                let errorType = evaluation.errorType ?? question.likelyErrorTypes.first ?? .method
                let explanation = evaluation.errorExplanation.trimmingCharacters(in: .whitespacesAndNewlines)
                let feedback = evaluation.feedback.trimmingCharacters(in: .whitespacesAndNewlines)
                let note = explanation.isEmpty ? (feedback.isEmpty ? "AI 老师判断需要订正。" : feedback) : explanation
                _ = app.store.recordAttempt(
                    question: question,
                    isCorrect: false,
                    skipped: item.answer.isEmpty,
                    usedHints: 0,
                    errorType: errorType,
                    durationSeconds: 30,
                    source: .homeworkCheck,
                    isReview: false
                )
                _ = app.store.recordMistake(question: question, errorType: errorType, note: note)
                let combined = [explanation, feedback].filter { !$0.isEmpty }.joined(separator: "\n")
                return HomeworkResult(
                    stem: item.stem,
                    studentAnswer: item.answer,
                    verdict: .incorrect,
                    referenceAnswer: question.answer,
                    steps: question.steps,
                    errorType: errorType,
                    feedback: combined.isEmpty ? note : combined,
                    sourceNote: "AI 批改 · 仅供参考"
                )

            case .needsReview:
                return HomeworkResult(
                    stem: item.stem,
                    studentAnswer: item.answer,
                    verdict: .needsReview,
                    referenceAnswer: question.answer,
                    steps: question.steps,
                    errorType: nil,
                    feedback: evaluation.feedback.isEmpty ? "AI 老师无法确定对错，请对照解析自查。" : evaluation.feedback,
                    sourceNote: "AI 批改 · 需自查"
                )
            }
        } catch {
            return HomeworkResult(
                stem: item.stem,
                studentAnswer: item.answer,
                verdict: .ungraded,
                referenceAnswer: "",
                steps: [],
                errorType: nil,
                feedback: "AI 批改暂时没有成功：\(friendlyMessage(error))。可以稍后重试。",
                sourceNote: "未批改"
            )
        }
    }
}

// MARK: - Item editor

private struct HomeworkItemEditor: View {
    let index: Int
    @Binding var stem: String
    @Binding var answer: String
    let canDelete: Bool
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text(String(format: "%02d", index + 1))
                    .font(.display(.caption, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.brand)
                Text("第 \(index + 1) 题")
                    .font(.app(.subheadline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Spacer(minLength: 4)
                if canDelete {
                    Button(role: .destructive) {
                        onDelete()
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(AppTheme.coral)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle(scale: 0.92))
                    .accessibilityLabel("删除第 \(index + 1) 题")
                }
            }
            .frame(minHeight: canDelete ? 36 : 20)

            VStack(alignment: .leading, spacing: 6) {
                Text("题目")
                    .font(.app(.caption, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
                ZStack(alignment: .topLeading) {
                    if stem.isEmpty {
                        Text("把题目写在这里…")
                            .font(.app(.subheadline))
                            .foregroundStyle(AppTheme.inkTertiary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 12)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $stem)
                        .font(.app(.subheadline))
                        .foregroundStyle(AppTheme.ink)
                        .scrollContentBackground(.hidden)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 5)
                        .frame(minHeight: 76)
                        .accessibilityIdentifier("homework.stem.\(index)")
                        .accessibilityLabel("第 \(index + 1) 题题目")
                }
                .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(AppTheme.stroke, lineWidth: 1))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("我的答案")
                    .font(.app(.caption, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
                TextField("填写你的答案，留空按未作答处理", text: $answer)
                    .font(.app(.subheadline, weight: .medium))
                    .foregroundStyle(AppTheme.ink)
                    .autocorrectionDisabled(true)
                    .textInputAutocapitalization(.never)
                    .padding(.horizontal, 12)
                    .frame(height: 46)
                    .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(AppTheme.stroke, lineWidth: 1))
                    .accessibilityIdentifier("homework.answer.\(index)")
                    .accessibilityLabel("第 \(index + 1) 题我的答案")
            }
        }
        .surfaceCard(padding: 14, radius: 14, shadow: false)
    }
}
