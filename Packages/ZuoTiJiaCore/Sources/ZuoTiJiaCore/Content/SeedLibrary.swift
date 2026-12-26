import Foundation

public enum SeedLibraryError: Error, LocalizedError {
    case missingResource
    case invalidPayload

    public var errorDescription: String? {
        switch self {
        case .missingResource: "找不到内置示例题库。"
        case .invalidPayload: "示例题库格式无法解析。"
        }
    }
}

/// 离线优先的原创示例题库：覆盖全科目录，数学题量稍多，每题都带有提示、步骤和变式。
public struct SeedLibrary: Equatable, Sendable {
    public let questions: [Question]

    public init(questions: [Question]) {
        self.questions = questions
    }

    public static let bundled: SeedLibrary = {
        do {
            return try loadBundled()
        } catch {
            assertionFailure("内置题库加载失败：\(error)")
            return SeedLibrary(questions: [])
        }
    }()

    public static func loadBundled() throws -> SeedLibrary {
        guard let url = Bundle.module.url(forResource: "seed_library", withExtension: "json") else {
            throw SeedLibraryError.missingResource
        }
        let data = try Data(contentsOf: url)
        return try decode(data)
    }

    public static func decode(_ data: Data) throws -> SeedLibrary {
        struct Payload: Decodable {
            let version: Int
            let questions: [Question]
        }
        do {
            let payload = try JSONDecoder().decode(Payload.self, from: data)
            return SeedLibrary(questions: payload.questions)
        } catch {
            throw SeedLibraryError.invalidPayload
        }
    }

    public var mainQuestions: [Question] {
        questions.filter { $0.origin == .curated }
    }

    public func question(id: String) -> Question? {
        questions.first { $0.id == id }
    }

    public func questions(for subject: Subject) -> [Question] {
        questions.filter { $0.subject == subject }
    }

    /// 返回同一母题下的其他变式（不包含传入的当前题目）。
    public func variants(for question: Question) -> [Question] {
        questions.filter { $0.parentID == question.rootID && $0.id != question.id }
    }

    public func variants(for questionID: String) -> [Question] {
        questions.filter { $0.parentID == questionID && $0.id != questionID }
    }

    /// 按薄弱知识点、年级贴合度排序的推荐题目。
    public func recommendedQuestions(
        subject: Subject,
        knowledgePoints: [String],
        grade: Int,
        excluding: Set<String> = [],
        limit: Int = 5
    ) -> [Question] {
        guard limit > 0 else { return [] }
        let targetPoints = Set(knowledgePoints.filter { !$0.isEmpty })
        let candidates = questions.filter { $0.subject == subject && !excluding.contains($0.id) }
        let sorted = candidates.sorted { lhs, rhs in
            let leftOverlap = targetPoints.isEmpty ? 0 : Set(lhs.knowledgePoints).intersection(targetPoints).count
            let rightOverlap = targetPoints.isEmpty ? 0 : Set(rhs.knowledgePoints).intersection(targetPoints).count
            if leftOverlap != rightOverlap { return leftOverlap > rightOverlap }
            let leftVariant = lhs.origin == .curatedVariant
            let rightVariant = rhs.origin == .curatedVariant
            if leftVariant != rightVariant { return !leftVariant }
            let leftDistance = abs(lhs.grade - grade)
            let rightDistance = abs(rhs.grade - grade)
            if leftDistance != rightDistance { return leftDistance < rightDistance }
            return lhs.id < rhs.id
        }
        return Array(sorted.prefix(limit))
    }

    /// 学科专项练习：按年级贴合度优先，其次主问题、变式。
    public func practiceQuestions(subject: Subject, grade: Int, limit: Int = 5) -> [Question] {
        let candidates = questions.filter { $0.subject == subject }
        let sorted = candidates.sorted { lhs, rhs in
            let leftVariant = lhs.origin == .curatedVariant
            let rightVariant = rhs.origin == .curatedVariant
            if leftVariant != rightVariant { return !leftVariant }
            let leftDistance = abs(lhs.grade - grade)
            let rightDistance = abs(rhs.grade - grade)
            if leftDistance != rightDistance { return leftDistance < rightDistance }
            return lhs.id < rhs.id
        }
        return Array(sorted.prefix(max(0, limit)))
    }

    /// 将 OCR/手动输入的题目与内置题库做字符二元组相似度匹配。
    public func match(text: String, subjectScope: Subject? = nil, threshold: Double = 0.42) -> Question? {
        let query = SeedLibrary.compact(text)
        guard query.count >= 6 else { return nil }
        var best: (question: Question, score: Double)?
        for question in questions where question.origin == .curated {
            let target = SeedLibrary.compact(question.stem)
            guard !target.isEmpty else { continue }
            var score: Double
            if query == target {
                score = 1.0
            } else if target.count >= 8 && (query.contains(target) || target.contains(query)) {
                score = 0.96
            } else {
                score = SeedLibrary.bigramDice(query, target)
            }
            if let subjectScope, question.subject == subjectScope {
                score += 0.04
            }
            if let current = best {
                if score > current.score { best = (question, score) }
            } else {
                best = (question, score)
            }
        }
        guard let best, best.score >= threshold else { return nil }
        return best.question
    }

    static func compact(_ text: String) -> String {
        var value = text.lowercased()
        value = value.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? value
        let ignored = CharacterSet.whitespacesAndNewlines
            .union(.punctuationCharacters)
            .union(.symbols)
        return String(String.UnicodeScalarView(value.unicodeScalars.filter { !ignored.contains($0) }))
    }

    static func bigramDice(_ lhs: String, _ rhs: String) -> Double {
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
        let overlap = left.intersection(right).count
        return Double(2 * overlap) / Double(left.count + right.count)
    }
}

/// 未配置 AI、题库也未命中时的离线引导题：只给思考脚手架，不伪造标准答案。
public enum LocalGuideBuilder {
    public static let genericHints: [String] = [
        "先把题目读两遍，圈出已知条件、单位和最后要求的问题。",
        "想一想：这道题和你学过的哪个知识点或例题最像？把想到的公式写在草稿纸上。",
        "先只写出第一步，不用急着算到最后。写完检查：这一步用到的条件对吗？"
    ]

    public static func makeQuestion(text: String, subject: Subject, grade: Int) -> Question {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let followUps: [FollowUp] = [
            FollowUp(
                question: "从哪里开始想？",
                answer: "先别急着算。把题目读两遍，用笔圈出已知条件、单位和所求问题，再用自己的话复述一遍。很多卡住的感觉，其实是因为条件还没有整理清楚。"
            ),
            FollowUp(
                question: "怎么找到解题方法？",
                answer: "问自己：这道题像课本里的哪道例题？它考查的是概念、公式，还是画图？把联想到的知识点写在旁边，然后从最直接的那一步开始写。"
            ),
            FollowUp(
                question: "算完怎么检查？",
                answer: "把答案代回题目，看看单位、范围和题意是否都对得上；再检查符号、进位和每一步的依据。如果还是不确定，可以在「我的 → AI 老师」里连接 DeepSeek，再来自由追问。"
            )
        ]
        return Question(
            id: "local-\(UUID().uuidString.lowercased())",
            subject: subject,
            grade: grade,
            difficulty: 2,
            knowledgePoints: ["自主思考"],
            stem: clean,
            options: [],
            answer: "",
            acceptedAnswers: [],
            answerKind: .freeResponse,
            hints: genericHints,
            steps: [
                SolutionStep(title: "读题圈条件", detail: "把已知条件、单位和问题分别圈出来，用自己的话复述一遍。"),
                SolutionStep(title: "找到知识点", detail: "想一想这道题和课本里的哪个概念、公式或例题最像，把公式写在草稿纸上。"),
                SolutionStep(title: "先写第一步", detail: "不急着算到最后，先写出第一步并检查它是否符合题意。")
            ],
            likelyErrorTypes: ErrorType.allCases,
            followUps: followUps,
            rubric: [],
            estimatedMinutes: 5,
            origin: .localGuide,
            parentID: nil,
            sourceLabel: "本地引导"
        )
    }
}
