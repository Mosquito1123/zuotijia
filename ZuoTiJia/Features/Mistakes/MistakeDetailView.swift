import SwiftUI
import ZuoTiJiaCore

struct MistakeDetailView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let progressID: String

    @State private var showRedo = false
    @State private var showEditCause = false
    @State private var showRemoveConfirm = false
    @State private var lastOutcome: SolveOutcome?

    private var now: Date { Date() }

    private var entity: ProgressEntity? {
        app.store.progress(for: progressID)
    }

    var body: some View {
        ZStack {
            AppBackground()
            if let entity {
                detailContent(entity)
            } else {
                missingView
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $showEditCause) {
            if let entity {
                EditCauseSheet(
                    initialErrorType: entity.errorType ?? .method,
                    initialNote: entity.errorNote
                ) { type, note in
                    app.store.setErrorType(progressID: entity.id, errorType: type, note: note)
                    showEditCause = false
                }
            }
        }
        .confirmationDialog("移除这道错题？", isPresented: $showRemoveConfirm, titleVisibility: .visible) {
            Button("移除错题", role: .destructive) {
                app.store.removeProgress(id: progressID)
                dismiss()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("移除后不再安排复习，已有的作答记录仍会保留在学习报告中。")
        }
        .fullScreenCover(isPresented: $showRedo) {
            redoCover
        }
    }

    // MARK: - Detail

    private func detailContent(_ entity: ProgressEntity) -> some View {
        VStack(spacing: 0) {
            TopBar(
                title: "错题详情",
                subtitle: "\(entity.subject.displayName) · \(entity.question?.knowledgePoints.first ?? "错题复习")",
                leadingIcon: "chevron.left",
                leadingLabel: "返回",
                trailing: AnyView(menuButton),
                onLeading: { dismiss() }
            )

            if let lastOutcome {
                InlineNotice(
                    text: lastOutcome.isCorrect
                        ? "这次重做答对了，复习计划已经更新。"
                        : "这次又卡住了，别急，再对照解析把关键一步想清楚。",
                    icon: lastOutcome.isCorrect ? "checkmark.seal" : "lightbulb",
                    tone: lastOutcome.isCorrect ? .positive : .warm
                )
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.bottom, 8)
                .accessibilityIdentifier("mistake.lastOutcome")
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    statusCard(entity)

                    if let question = entity.question {
                        questionCard(question)
                    } else {
                        InlineNotice(text: "题目内容读取失败，暂时无法重做。", tone: .danger)
                    }

                    causeCard(entity)

                    if let points = entity.question?.knowledgePoints, !points.isEmpty {
                        knowledgeCard(points)
                    }

                    attemptsCard(app.store.attempts(for: entity.id))

                    Text("错题不是失败记录，是下一次复习的地图。")
                        .font(.display(.footnote, weight: .medium))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 6)
                }
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.top, 4)
                .padding(.bottom, 110)
            }
            .scrollIndicators(.hidden)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                PrimaryButton(
                    "重做这道题",
                    icon: "arrow.clockwise",
                    isEnabled: entity.question != nil,
                    testID: "mistake.redo"
                ) {
                    lastOutcome = nil
                    showRedo = true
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

    private var menuButton: some View {
        Menu {
            Button {
                showEditCause = true
            } label: {
                Label("调整错因", systemImage: "pencil")
            }
            Button(role: .destructive) {
                showRemoveConfirm = true
            } label: {
                Label("移除错题", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(AppTheme.ink)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("更多操作")
        .accessibilityIdentifier("mistake.menu")
    }

    private func statusCard(_ entity: ProgressEntity) -> some View {
        let due = SpacedRepetitionScheduler.isDue(nextReviewAt: entity.nextReviewAt, now: now)
        let tint: Color
        let soft: Color
        let icon: String
        let headline: String
        let detail: String
        switch entity.status {
        case .learning:
            tint = AppTheme.sunInk
            soft = AppTheme.sunSoft
            icon = "lightbulb"
            headline = "待巩固"
            detail = "先弄懂错因，明天重做一次。"
        case .reviewing:
            tint = AppTheme.brand
            soft = AppTheme.brandSoft
            icon = "arrow.triangle.2.circlepath"
            headline = "复习中"
            let streak = min(max(entity.correctStreak, 0), 3)
            detail = "已经答对 \(streak) 次，再答对 \(max(0, 3 - streak)) 次就掌握。"
        case .mastered:
            tint = AppTheme.success
            soft = AppTheme.successSoft
            icon = "checkmark.seal"
            headline = "已掌握"
            detail = "连续答对 3 次，之后按更长间隔巩固。"
        }

        let reviewText: String
        if let next = entity.nextReviewAt {
            if due {
                reviewText = entity.status == .mastered ? "今天巩固" : "今天该复习了"
            } else {
                reviewText = "\(AppFormat.dueLabel(next, now: now))（\(AppFormat.monthDay(next))）"
            }
        } else {
            reviewText = "暂无安排"
        }

        let streak = min(max(entity.correctStreak, 0), 3)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("掌握状态")
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.inkSecondary)
                    Text(headline)
                        .font(.display(.title2, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                        .accessibilityIdentifier("mistake.statusHeadline")
                    Text(detail)
                        .font(.app(.footnote))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 46, height: 46)
                    .background(soft, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            }
            Hairline()
            HStack(spacing: 8) {
                ProgressDots(filled: streak, tint: tint)
                Text("掌握进度 \(streak) / 3")
                    .font(.app(.footnote, weight: .medium))
                    .foregroundStyle(AppTheme.inkSecondary)
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    Image(systemName: due ? "clock" : "calendar")
                        .font(.system(size: 11, weight: .semibold))
                    Text(reviewText)
                        .font(.app(.footnote, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .foregroundStyle(AppTheme.ink)
            }
        }
        .surfaceCard(padding: 18, radius: 16, fill: soft.opacity(0.75), shadow: false)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(tint.opacity(0.22), lineWidth: 1)
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("mistake.statusCard")
    }

    private func questionCard(_ question: Question) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                SubjectBadge(subject: question.subject)
                Text(question.difficultyLabel)
                    .font(.app(.caption2, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                if question.isAIGenerated {
                    Text("AI 内容")
                        .font(.app(.caption2, weight: .semibold))
                        .foregroundStyle(AppTheme.sky)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(AppTheme.skySoft, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
                Spacer(minLength: 4)
                if let firstPoint = question.knowledgePoints.first {
                    Text(firstPoint)
                        .font(.app(.caption))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .lineLimit(1)
                }
            }
            Text(question.stem)
                .font(.display(.body, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            if !question.options.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(question.options) { option in
                        HStack(alignment: .top, spacing: 8) {
                            Text("\(option.id).")
                                .font(.app(.subheadline, weight: .bold))
                                .foregroundStyle(AppTheme.inkSecondary)
                                .frame(width: 22, alignment: .leading)
                            Text(option.text)
                                .font(.app(.subheadline))
                                .foregroundStyle(AppTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .notebookCard(padding: 16, radius: 16, margin: question.subject.tint)
    }

    private func causeCard(_ entity: ProgressEntity) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("我的错因")
                    .font(.display(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Spacer(minLength: 4)
                if let errorType = entity.errorType {
                    ErrorTypeBadge(errorType: errorType)
                } else {
                    Pill(text: "未归因", foreground: AppTheme.inkSecondary, background: AppTheme.canvas)
                }
            }
            if let errorType = entity.errorType {
                Text(errorType.suggestion)
                    .font(.app(.footnote))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineSpacing(2.5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !entity.errorNote.isEmpty {
                Text("“\(entity.errorNote)”")
                    .font(.app(.subheadline))
                    .foregroundStyle(AppTheme.ink)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 12)
                    .overlay(alignment: .leading) {
                        Rectangle().fill(AppTheme.highlighter).frame(width: 3)
                    }
            }
            Button {
                showEditCause = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "pencil")
                        .font(.system(size: 11, weight: .bold))
                    Text("调整错因")
                        .font(.app(.footnote, weight: .semibold))
                    Image(systemName: "arrow.right")
                        .font(.system(size: 9, weight: .bold))
                }
                .foregroundStyle(AppTheme.brand)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.96))
            .accessibilityIdentifier("mistake.editCause")
        }
        .surfaceCard(padding: 16, radius: 16, shadow: false)
    }

    private func knowledgeCard(_ points: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("相关知识点")
                .font(.app(.subheadline, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
            FlowLayout(spacing: 8, lineSpacing: 8) {
                ForEach(points, id: \.self) { point in
                    Pill(text: point, icon: "tag", foreground: AppTheme.ink, background: AppTheme.canvas)
                }
            }
        }
        .surfaceCard(padding: 16, radius: 16, shadow: false)
    }

    private func attemptsCard(_ attempts: [AttemptEntity]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("作答记录")
                    .font(.display(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Spacer()
                Text("共 \(attempts.count) 次")
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            if attempts.isEmpty {
                Text("还没有作答记录。")
                    .font(.app(.footnote))
                    .foregroundStyle(AppTheme.inkSecondary)
            } else {
                let shown = Array(attempts.prefix(6))
                ForEach(Array(shown.enumerated()), id: \.element.id) { index, attempt in
                    attemptRow(attempt)
                    if index < shown.count - 1 {
                        Hairline()
                    }
                }
                if attempts.count > shown.count {
                    Text("仅显示最近 \(shown.count) 次作答")
                        .font(.app(.caption2))
                        .foregroundStyle(AppTheme.inkSecondary)
                }
            }
        }
        .surfaceCard(padding: 16, radius: 16, shadow: false)
    }

    private func attemptRow(_ attempt: AttemptEntity) -> some View {
        let title: String
        if attempt.isCorrect {
            title = "答对了"
        } else if attempt.skipped {
            title = "直接看了思路"
        } else if let type = attempt.errorType {
            title = "答错了 · \(type.displayName)"
        } else {
            title = "答错了"
        }
        let source = AttemptSource(rawValue: attempt.sourceRaw) ?? .tutor
        return HStack(alignment: .top, spacing: 8) {
            Image(systemName: attempt.isCorrect ? "checkmark" : (attempt.skipped ? "book" : "pencil"))
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(attempt.isCorrect ? AppTheme.success : AppTheme.coral)
                .frame(width: 24, height: 24)
                .background((attempt.isCorrect ? AppTheme.successSoft : AppTheme.coralSoft), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                Text("\(AppFormat.monthDay(attempt.timestamp)) \(AppFormat.time(attempt.timestamp)) · \(source.displayName) · \(AppFormat.duration(attempt.durationSeconds))")
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 4)
            if attempt.usedHints > 0 {
                Text("提示×\(attempt.usedHints)")
                    .font(.app(.caption2, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .padding(.top, 2)
            }
        }
    }

    private var missingView: some View {
        VStack(spacing: 0) {
            TopBar(
                title: "错题详情",
                leadingIcon: "chevron.left",
                leadingLabel: "返回",
                onLeading: { dismiss() }
            )
            EmptyStateView(
                icon: "checkmark.circle",
                title: "这道错题已移除",
                message: "它已经不在错题本里了，已有的作答记录仍会保留在学习报告中。",
                actionTitle: "返回错题本",
                action: { dismiss() }
            )
            .surfaceCard(padding: 8, radius: 16, shadow: false)
            .padding(.horizontal, AppTheme.horizontalPadding)
            Spacer(minLength: 0)
        }
    }

    // MARK: - Redo cover

    @ViewBuilder
    private var redoCover: some View {
        if let entity = app.store.progress(for: progressID), let question = entity.question {
            SolveScreen(
                launch: SolveLaunch(
                    question: question,
                    source: .review,
                    isReview: true,
                    modeTitle: "错题重做",
                    allowsVariant: true,
                    finishTitle: "完成"
                ),
                headerProgress: nil,
                onClose: { showRedo = false },
                onFinish: { outcome in
                    lastOutcome = outcome
                    showRedo = false
                }
            )
        } else {
            ZStack {
                AppBackground()
                EmptyStateView(icon: "exclamationmark.triangle", title: "题目暂时打不开", message: "请返回错题本重试。", actionTitle: "关闭", action: { showRedo = false })
            }
        }
    }
}

// MARK: - Edit cause sheet

private struct EditCauseSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (ErrorType, String) -> Void
    @State private var errorType: ErrorType
    @State private var note: String
    @FocusState private var noteFocused: Bool

    init(initialErrorType: ErrorType, initialNote: String, onSave: @escaping (ErrorType, String) -> Void) {
        self.onSave = onSave
        _errorType = State(initialValue: initialErrorType)
        _note = State(initialValue: initialNote)
    }

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: 0) {
                TopBar(
                    title: "调整错因",
                    subtitle: "让复习更有针对性",
                    leadingIcon: "xmark",
                    leadingLabel: "关闭",
                    onLeading: { dismiss() }
                )
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("这次主要卡在哪里？")
                            .font(.display(.title3, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            ForEach(ErrorType.allCases) { type in
                                AttributionTypeCard(errorType: type, isSelected: errorType == type) {
                                    withAnimation(.snappy(duration: 0.2)) {
                                        errorType = type
                                    }
                                }
                                .accessibilityIdentifier("cause.type.\(type.rawValue)")
                            }
                        }
                        VStack(alignment: .leading, spacing: 8) {
                            Text("补充说明（可选）")
                                .font(.app(.subheadline, weight: .semibold))
                                .foregroundStyle(AppTheme.ink)
                            TextField("记下自己当时的想法，复习时更有用", text: $note)
                                .font(.app(.subheadline))
                                .foregroundStyle(AppTheme.ink)
                                .focused($noteFocused)
                                .padding(.horizontal, 14)
                                .frame(height: 50)
                                .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(noteFocused ? AppTheme.brand : AppTheme.stroke, lineWidth: noteFocused ? 1.5 : 1)
                                )
                                .accessibilityIdentifier("cause.note")
                        }
                        PrimaryButton("保存修改", icon: "checkmark", testID: "cause.save") {
                            onSave(errorType, note)
                        }
                        .padding(.top, 2)
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 6)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}
