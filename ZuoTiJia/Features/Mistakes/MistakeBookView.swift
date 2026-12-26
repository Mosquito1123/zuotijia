import SwiftUI
import ZuoTiJiaCore

struct MistakeRoute: Hashable {
    let progressID: String
}

enum MistakeFilter: String, CaseIterable, Identifiable {
    case all
    case due
    case reviewing
    case mastered

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "全部"
        case .due: "待复习"
        case .reviewing: "复习中"
        case .mastered: "已掌握"
        }
    }

    func matches(_ entity: ProgressEntity, now: Date, calendar: Calendar = .current) -> Bool {
        switch self {
        case .all:
            return true
        case .due:
            return SpacedRepetitionScheduler.isDue(nextReviewAt: entity.nextReviewAt, now: now, calendar: calendar)
        case .reviewing:
            return entity.status == .reviewing
        case .mastered:
            return entity.status == .mastered
        }
    }
}

struct MistakeBookView: View {
    @Environment(AppModel.self) private var app
    @State private var filter: MistakeFilter = .all
    @State private var subjectFilter: Subject?
    @State private var searchText = ""

    private var now: Date { Date() }

    private var allEntities: [ProgressEntity] {
        app.store.progress.filter(\.inMistakeBook)
    }

    private var dueCount: Int {
        allEntities.filter { SpacedRepetitionScheduler.isDue(nextReviewAt: $0.nextReviewAt, now: now) }.count
    }

    private var reviewingCount: Int {
        allEntities.filter { $0.status == .reviewing }.count
    }

    private var masteredCount: Int {
        allEntities.filter { $0.status == .mastered }.count
    }

    private var availableSubjects: [Subject] {
        Subject.allCases.filter { subject in allEntities.contains { $0.subject == subject } }
    }

    private var filteredEntities: [ProgressEntity] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return allEntities.filter { entity in
            guard filter.matches(entity, now: now) else { return false }
            if let subjectFilter, entity.subject != subjectFilter { return false }
            if !query.isEmpty {
                let stem = entity.question?.stem.lowercased() ?? ""
                let points = (entity.question?.knowledgePoints ?? []).joined(separator: " ").lowercased()
                let note = entity.errorNote.lowercased()
                guard stem.contains(query) || points.contains(query) || note.contains(query) else { return false }
            }
            return true
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        header
                        statsRow
                        filterRow
                        if !allEntities.isEmpty {
                            searchField
                            subjectRow
                        }
                        content
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 8)
                    .padding(.bottom, 32)
                }
                .scrollIndicators(.hidden)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: MistakeRoute.self) { route in
                MistakeDetailView(progressID: route.progressID)
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("错题本")
                    .font(.app(.largeTitle, weight: .heavy))
                    .foregroundStyle(AppTheme.ink)
                Text(allEntities.isEmpty ? "错题会自动收进来，不用手抄。" : "共 \(allEntities.count) 道 · 待复习 \(dueCount) 道")
                    .font(.app(.subheadline, weight: .medium))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .accessibilityIdentifier("mistakes.subtitle")
            }
            Spacer(minLength: 8)
            if dueCount > 0 {
                Button {
                    app.launchReview()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 12, weight: .bold))
                        Text("复习 \(dueCount)")
                            .font(.app(.footnote, weight: .bold))
                    }
                    .foregroundStyle(AppTheme.onBrand)
                    .padding(.horizontal, 13)
                    .frame(height: 44)
                    .background(AppTheme.brandFill, in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(PressableStyle(scale: 0.95))
                .accessibilityLabel("开始复习 \(dueCount) 道到期错题")
                .accessibilityIdentifier("mistakes.reviewDue")
            }
        }
    }

    // MARK: - Stats

    private var statsRow: some View {
        HStack(spacing: 10) {
            statButton(title: "待复习", count: dueCount, icon: "clock.fill", tint: AppTheme.sunInk, soft: AppTheme.sunSoft, target: .due, testID: "mistakes.stat.due")
            statButton(title: "复习中", count: reviewingCount, icon: "arrow.triangle.2.circlepath", tint: AppTheme.sky, soft: AppTheme.skySoft, target: .reviewing, testID: "mistakes.stat.reviewing")
            statButton(title: "已掌握", count: masteredCount, icon: "checkmark.seal.fill", tint: AppTheme.brand, soft: AppTheme.brandSoft, target: .mastered, testID: "mistakes.stat.mastered")
        }
    }

    private func statButton(title: String, count: Int, icon: String, tint: Color, soft: Color, target: MistakeFilter, testID: String) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.2)) {
                filter = target
            }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(tint)
                        .frame(width: 30, height: 30)
                        .background(soft, in: Circle())
                    Spacer(minLength: 2)
                    if filter == target {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(AppTheme.brand)
                    }
                }
                Text("\(count)")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
                Text(title)
                    .font(.app(.caption, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(filter == target ? AppTheme.brand : AppTheme.stroke.opacity(0.9), lineWidth: filter == target ? 1.6 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.97))
        .accessibilityLabel("\(title) \(count) 道")
        .accessibilityAddTraits(filter == target ? .isSelected : [])
        .accessibilityIdentifier(testID)
    }

    private var filterRow: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(MistakeFilter.allCases) { item in
                    SelectableChip(
                        title: item.title,
                        isSelected: filter == item,
                        testID: "mistakes.filter.\(item.rawValue)"
                    ) {
                        withAnimation(.snappy(duration: 0.2)) {
                            filter = item
                        }
                    }
                }
            }
            .padding(.vertical, 2)
        }
        .scrollIndicators(.hidden)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppTheme.inkSecondary)
            TextField("搜索题目、知识点或错因", text: $searchText)
                .font(.app(.subheadline))
                .foregroundStyle(AppTheme.ink)
                .autocorrectionDisabled(true)
                .textInputAutocapitalization(.never)
                .accessibilityIdentifier("mistakes.search")
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppTheme.inkTertiary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("清空搜索")
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 46)
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(AppTheme.stroke, lineWidth: 1))
    }

    private var subjectRow: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                SelectableChip(title: "全部学科", isSelected: subjectFilter == nil, testID: "mistakes.subject.all") {
                    withAnimation(.snappy(duration: 0.2)) { subjectFilter = nil }
                }
                ForEach(availableSubjects) { subject in
                    SelectableChip(
                        title: subject.shortName,
                        icon: subject.symbolName,
                        isSelected: subjectFilter == subject,
                        testID: "mistakes.subject.\(subject.rawValue)"
                    ) {
                        withAnimation(.snappy(duration: 0.2)) {
                            subjectFilter = subjectFilter == subject ? nil : subject
                        }
                    }
                }
            }
            .padding(.vertical, 2)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        if allEntities.isEmpty {
            EmptyStateView(
                icon: "book.closed.fill",
                title: "还没有错题",
                message: "答错的题会自动收进来，标好错因，过几天再提醒你重做。先去问一道题吧。",
                actionTitle: "去答疑",
                action: { app.startTutor() },
                testID: "mistakes.emptyTutor"
            )
            .surfaceCard(padding: 6, radius: 26)
            .padding(.top, 4)
        } else if filteredEntities.isEmpty {
            EmptyStateView(
                icon: "magnifyingglass",
                title: "没有找到匹配的错题",
                message: "换一个筛选条件，或清空搜索关键词再试试。",
                actionTitle: "清除筛选",
                action: resetFilters,
                testID: "mistakes.clearFilters"
            )
            .surfaceCard(padding: 6, radius: 26)
            .padding(.top, 4)
        } else {
            LazyVStack(spacing: 12) {
                ForEach(filteredEntities) { entity in
                    NavigationLink(value: MistakeRoute(progressID: entity.id)) {
                        MistakeCard(entity: entity, now: now)
                    }
                    .buttonStyle(PressableStyle(scale: 0.985))
                    .accessibilityIdentifier("mistakes.card.\(entity.id)")
                }
            }
        }
    }

    private func resetFilters() {
        withAnimation(.snappy(duration: 0.2)) {
            filter = .all
            subjectFilter = nil
            searchText = ""
        }
    }
}

// MARK: - Mistake card

struct MistakeCard: View {
    let entity: ProgressEntity
    let now: Date

    private var isDue: Bool {
        SpacedRepetitionScheduler.isDue(nextReviewAt: entity.nextReviewAt, now: now)
    }

    private var statusText: String {
        if entity.status == .mastered { return isDue ? "今日巩固" : "已掌握" }
        if isDue { return "今天复习" }
        return AppFormat.dueLabel(entity.nextReviewAt, now: now)
    }

    private var statusColor: Color {
        if isDue { return AppTheme.sunInk }
        if entity.status == .mastered { return AppTheme.brand }
        return AppTheme.inkSecondary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                SubjectBadge(subject: entity.subject)
                if let errorType = entity.errorType {
                    ErrorTypeBadge(errorType: errorType, compact: true)
                }
                Spacer(minLength: 4)
                Text(entity.status.displayName)
                    .font(.app(.caption, weight: .semibold))
                    .foregroundStyle(entity.status == .mastered ? AppTheme.brand : AppTheme.inkSecondary)
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(AppTheme.inkTertiary)
            }

            Text(entity.question?.stem ?? "题目内容暂不可用")
                .font(.app(.subheadline, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(2)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                ProgressDots(
                    filled: min(entity.correctStreak, 3),
                    tint: entity.status == .mastered ? AppTheme.brand : AppTheme.sky
                )
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    Image(systemName: isDue ? "clock.fill" : (entity.status == .mastered ? "checkmark.seal.fill" : "calendar"))
                        .font(.system(size: 10, weight: .semibold))
                    Text(statusText)
                        .font(.app(.caption, weight: .semibold))
                }
                .foregroundStyle(statusColor)
            }
        }
        .surfaceCard(padding: 16, radius: 22)
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(entity.subject.displayName)，\(entity.errorType?.displayName ?? "未归因")，\(entity.question?.stem ?? "")，\(statusText)")
    }
}
