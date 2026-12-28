import SwiftUI
import ZuoTiJiaCore

struct TutorChatView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    let question: Question
    let referenceAnswer: String
    let isCorrect: Bool

    @State private var messages: [AIMessage] = []
    @State private var input = ""
    @State private var isReplying = false
    @State private var errorMessage: String?
    @State private var didLoad = false
    @State private var showClearConfirm = false
    @FocusState private var inputFocused: Bool

    private var quickQuestions: [String] {
        let fromQuestion = question.followUps.map(\.question).filter { !$0.isEmpty }
        let base = fromQuestion.isEmpty ? ["换一种更简单的方法讲", "这一步为什么这样做？", "能再举个例子吗？", "帮我出两道同类题"] : fromQuestion
        return Array(base.prefix(4))
    }

    private var trimmedInput: String {
        input.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var greeting: String {
        if app.isAIConnected {
            return "我是你的 AI 搜题老师小做。这道题的答案和步骤已经在上面了，你卡在哪一步？可以直接问我，也可以点下面的问题。"
        }
        return "我是小做，现在是本地引导模式。点下面的常见问题，我可以直接回答；想自由追问，可以到「我的 → AI 老师」连接 DeepSeek 或自己的代理。"
    }

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: 0) {
                header
                Hairline()
                conversation
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            composer
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .onAppear(perform: loadMessages)
        .onDisappear {
            inputFocused = false
        }
        .confirmationDialog("清空这段对话？", isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("清空对话", role: .destructive) { clearConversation() }
            Button("取消", role: .cancel) {}
        } message: {
            Text("只会删除这道题的追问记录，不会影响作答记录和错题本。")
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 10) {
            BrandMark(size: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text("AI 搜题 · 小做")
                    .font(.display(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("\(app.isAIConnected ? app.aiModeLabel : "本地引导") · \(question.subject.shortName)")
                    .font(.app(.caption, weight: .medium))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            Spacer(minLength: 8)
            IconButton(icon: "trash", accessibilityLabel: "清空对话", tint: AppTheme.inkSecondary, size: 44) {
                showClearConfirm = true
            }
            .disabled(messages.isEmpty || isReplying)
            .opacity(messages.isEmpty ? 0.4 : 1)
            .accessibilityIdentifier("chat.clear")
            IconButton(icon: "xmark", accessibilityLabel: "关闭", tint: AppTheme.ink, size: 44) {
                dismiss()
            }
            .accessibilityIdentifier("chat.close")
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    // MARK: - Conversation

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    assistantBubble(greeting, isGreeting: true)
                    ForEach(messages) { message in
                        if message.role == .user {
                            userBubble(message.content)
                        } else {
                            assistantBubble(message.content, isGreeting: false)
                        }
                    }
                    if isReplying {
                        typingBubble
                    }
                    Color.clear
                        .frame(height: 1)
                        .id("chatBottom")
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 12)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollIndicators(.hidden)
            .onAppear {
                DispatchQueue.main.async {
                    proxy.scrollTo("chatBottom", anchor: .bottom)
                }
            }
            .onChange(of: messages.count) { _, _ in
                scrollToBottom(proxy)
            }
            .onChange(of: isReplying) { _, _ in
                scrollToBottom(proxy)
            }
        }
    }

    private func assistantBubble(_ text: String, isGreeting: Bool) -> some View {
        HStack(alignment: .top, spacing: 8) {
            BrandMark(size: 26)
            VStack(alignment: .leading, spacing: 0) {
                Text("小做")
                    .font(.app(.caption2, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .padding(.bottom, 3)
                Text(markdown(text))
                    .font(.app(.subheadline))
                    .foregroundStyle(AppTheme.ink)
                    .lineSpacing(3)
                    .textSelection(.enabled)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 10)
            .background(AppTheme.card, in: UnevenRoundedRectangle(
                topLeadingRadius: 3,
                bottomLeadingRadius: 12,
                bottomTrailingRadius: 12,
                topTrailingRadius: 12,
                style: .continuous
            ))
            .overlay(
                UnevenRoundedRectangle(
                    topLeadingRadius: 3,
                    bottomLeadingRadius: 12,
                    bottomTrailingRadius: 12,
                    topTrailingRadius: 12,
                    style: .continuous
                )
                .strokeBorder(AppTheme.stroke, lineWidth: 1)
            )
            Spacer(minLength: 24)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(isGreeting ? "chat.greeting" : "chat.assistantMessage")
    }

    private func userBubble(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 0) {
            Spacer(minLength: 46)
            Text(text)
                .font(.app(.subheadline))
                .foregroundStyle(AppTheme.onBrand)
                .lineSpacing(2)
                .padding(.horizontal, 13)
                .padding(.vertical, 10)
                .background(AppTheme.brandFill, in: UnevenRoundedRectangle(
                    topLeadingRadius: 12,
                    bottomLeadingRadius: 12,
                    bottomTrailingRadius: 3,
                    topTrailingRadius: 12,
                    style: .continuous
                ))
                .textSelection(.enabled)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("我说：\(text)")
        .accessibilityIdentifier("chat.userMessage")
    }

    private var typingBubble: some View {
        HStack(alignment: .center, spacing: 8) {
            BrandMark(size: 26)
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                    .tint(AppTheme.brand)
                Text("小做正在组织语言…")
                    .font(.app(.footnote, weight: .medium))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 10)
            .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(AppTheme.stroke, lineWidth: 1))
            Spacer(minLength: 24)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("小做正在组织语言")
        .accessibilityIdentifier("chat.typing")
    }

    // MARK: - Composer

    private var composer: some View {
        VStack(spacing: 8) {
            if let errorMessage {
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppTheme.coral)
                    Text(errorMessage)
                        .font(.app(.caption))
                        .foregroundStyle(AppTheme.ink)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    Button("重试") {
                        retry()
                    }
                    .font(.app(.caption, weight: .bold))
                    .foregroundStyle(AppTheme.brand)
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityIdentifier("chat.retry")
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(AppTheme.coralSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .accessibilityIdentifier("chat.error")
            }

            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(Array(quickQuestions.enumerated()), id: \.offset) { index, question in
                        Button {
                            send(question)
                        } label: {
                            Text(question)
                                .font(.app(.footnote, weight: .semibold))
                                .foregroundStyle(AppTheme.brand)
                                .lineLimit(1)
                                .padding(.horizontal, 12)
                                .frame(height: 40)
                                .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .strokeBorder(AppTheme.brand.opacity(0.3), lineWidth: 1)
                                )
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(PressableStyle(scale: 0.96))
                        .disabled(isReplying)
                        .opacity(isReplying ? 0.5 : 1)
                        .accessibilityIdentifier("chat.chip.\(index)")
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)

            HStack(alignment: .bottom, spacing: 8) {
                TextField("接着问，例如：为什么先通分？", text: $input, axis: .vertical)
                    .font(.app(.subheadline))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1...4)
                    .focused($inputFocused)
                    .submitLabel(.send)
                    .onSubmit {
                        if !trimmedInput.isEmpty && !isReplying { send(trimmedInput) }
                    }
                    .padding(.horizontal, 13)
                    .padding(.vertical, 10)
                    .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(inputFocused ? AppTheme.brand : AppTheme.stroke, lineWidth: inputFocused ? 1.5 : 1)
                    )
                    .accessibilityIdentifier("chat.input")
                    .accessibilityLabel("输入追问")
                    .onChange(of: input) { _, _ in
                        if errorMessage != nil { errorMessage = nil }
                    }

                Button {
                    send(trimmedInput)
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundStyle(AppTheme.onBrand)
                        .frame(width: 44, height: 44)
                        .background(AppTheme.brandFill, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle(scale: 0.92))
                .disabled(trimmedInput.isEmpty || isReplying)
                .opacity((trimmedInput.isEmpty || isReplying) ? 0.4 : 1)
                .accessibilityLabel("发送")
                .accessibilityIdentifier("chat.send")
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
        .padding(.top, 8)
        .background(
            AppTheme.canvas
                .overlay(alignment: .top) { Hairline() }
                .ignoresSafeArea(edges: .bottom)
        )
    }

    // MARK: - Actions

    private func loadMessages() {
        guard !didLoad else { return }
        didLoad = true
        messages = app.store.messages(for: question.id)
    }

    private func clearConversation() {
        guard !isReplying else { return }
        app.store.clearChat(for: question.id)
        messages = []
        errorMessage = nil
    }

    private func send(_ raw: String) {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isReplying else { return }
        input = ""
        errorMessage = nil
        inputFocused = false
        let message = app.store.appendChatMessage(questionKey: question.id, role: .user, content: text)
        messages.append(message)
        requestReply(history: messages)
    }

    private func retry() {
        guard !isReplying, let last = messages.last, last.role == .user else { return }
        errorMessage = nil
        requestReply(history: messages)
    }

    private func requestReply(history: [AIMessage]) {
        isReplying = true
        let question = self.question
        let referenceAnswer = self.referenceAnswer
        let grade = app.store.profileSnapshot.grade
        let provider = app.makeAIProvider()
        Task { @MainActor in
            let result = await Self.reply(
                history: history,
                question: question,
                referenceAnswer: referenceAnswer,
                grade: grade,
                provider: provider
            )
            switch result {
            case .success(let content):
                let assistant = app.store.appendChatMessage(questionKey: question.id, role: .assistant, content: content)
                messages.append(assistant)
                errorMessage = nil
            case .failure(let error):
                errorMessage = "AI 老师暂时没回应：\(friendlyMessage(error))"
            }
            isReplying = false
        }
    }

    private func markdown(_ content: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: content, options: options)) ?? AttributedString(content)
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.25)) {
                proxy.scrollTo("chatBottom", anchor: .bottom)
            }
        }
    }

    // MARK: - Reply generation

    @MainActor
    private static func reply(
        history: [AIMessage],
        question: Question,
        referenceAnswer: String,
        grade: Int,
        provider: (any TutorAIProviding)?
    ) async -> Result<String, Error> {
        if let provider {
            do {
                let content = try await provider.chat(TutorChatInput(
                    question: question,
                    referenceAnswer: referenceAnswer.isEmpty ? nil : referenceAnswer,
                    grade: grade,
                    history: history
                ))
                return .success(content)
            } catch {
                return .failure(error)
            }
        }

        // 离线本地模式：优先回答教师预设的常见追问；自由提问诚实说明能力边界。
        try? await Task.sleep(nanoseconds: 320_000_000)
        let lastUser = history.last(where: { $0.role == .user })?.content ?? ""
        if let local = localFollowUpAnswer(for: lastUser, question: question) {
            return .success(local)
        }
        return .success("""
        我现在是本地引导模式，还不能自由回答这个问题。

        你可以点上面的常见问题，或者先试试：把题目里的已知条件用自己的话复述一遍，再想想第一步该做什么。

        想自由追问的话，可以在「我的 → AI 老师」里连接 DeepSeek 或自己的代理。
        """)
    }

    static func localFollowUpAnswer(for text: String, question: Question) -> String? {
        let query = normalize(text)
        guard !query.isEmpty else { return nil }
        let candidates = question.followUps.filter { !$0.answer.isEmpty }
        guard !candidates.isEmpty else { return nil }

        if let exact = candidates.first(where: {
            let target = normalize($0.question)
            return target == query || target.contains(query) || query.contains(target)
        }) {
            return exact.answer
        }

        // 允许学生用相近的说法提问：按字符二元组重合度选择最接近的预设回答。
        var best: (answer: String, score: Double)?
        for candidate in candidates {
            let score = bigramDice(query, normalize(candidate.question))
            if score >= 0.45, score > (best?.score ?? 0) {
                best = (candidate.answer, score)
            }
        }
        return best?.answer
    }

    private static func normalize(_ text: String) -> String {
        let lowered = text.lowercased()
        let ignored = CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters).union(.symbols)
        return String(String.UnicodeScalarView(lowered.unicodeScalars.filter { !ignored.contains($0) }))
    }

    private static func bigramDice(_ lhs: String, _ rhs: String) -> Double {
        func grams(_ text: String) -> Set<String> {
            let characters = Array(text)
            guard characters.count >= 2 else { return Set(characters.map(String.init)) }
            var result = Set<String>()
            for index in 0..<(characters.count - 1) {
                result.insert(String(characters[index...index + 1]))
            }
            return result
        }
        let left = grams(lhs)
        let right = grams(rhs)
        guard !left.isEmpty, !right.isEmpty else { return 0 }
        return Double(2 * left.intersection(right).count) / Double(left.count + right.count)
    }
}
