import Foundation

public struct GradeResult: Equatable, Sendable {
    public let correctness: Correctness
    public let matchedMistake: CommonMistake?
    public let normalizedResponse: String

    public init(correctness: Correctness, matchedMistake: CommonMistake? = nil, normalizedResponse: String = "") {
        self.correctness = correctness
        self.matchedMistake = matchedMistake
        self.normalizedResponse = normalizedResponse
    }
}

/// 本地确定性判题：客观题与可计算题绝不交给概率模型“猜对错”。
public enum DeterministicGrader {
    private static let numberRegex = try! NSRegularExpression(
        pattern: #"[-+]?(?:(?:\d+(?:\.\d+)?)\s*/\s*[-+]?(?:\d+(?:\.\d+)?)|(?:\d+(?:\.\d+)?)|(?:\.\d+))"#
    )

    public static func grade(question: Question, response: String) -> GradeResult {
        let trimmed = response.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = normalize(trimmed)

        if question.answerKind == .freeResponse {
            return GradeResult(correctness: .needsReview, normalizedResponse: normalized)
        }

        guard !trimmed.isEmpty else {
            return GradeResult(correctness: .incorrect, normalizedResponse: "")
        }

        switch question.answerKind {
        case .numeric:
            let candidates = parseNumericCandidates(trimmed)
            let expectedTexts = [question.answer] + question.acceptedAnswers
            let expectedValues = expectedTexts.flatMap { parseNumericCandidates($0) }
            let expectedTextSet = Set(expectedTexts.map(normalize).filter { !$0.isEmpty })
            let numericMatch = candidates.contains { candidate in
                expectedValues.contains { abs(candidate - $0) <= tolerance(for: $0) }
            }
            if numericMatch || (!normalized.isEmpty && expectedTextSet.contains(normalized)) {
                return GradeResult(correctness: .correct, normalizedResponse: normalized)
            }
            if let mistake = matchedMistake(in: question, response: trimmed, normalized: normalized) {
                return GradeResult(correctness: .incorrect, matchedMistake: mistake, normalizedResponse: normalized)
            }
            return GradeResult(correctness: .incorrect, normalizedResponse: normalized)

        case .singleChoice, .exactText:
            let expectedTextSet = Set(([question.answer] + question.acceptedAnswers).map(normalize).filter { !$0.isEmpty })
            if expectedTextSet.contains(normalized) {
                return GradeResult(correctness: .correct, normalizedResponse: normalized)
            }
            if let mistake = matchedMistake(in: question, response: trimmed, normalized: normalized) {
                return GradeResult(correctness: .incorrect, matchedMistake: mistake, normalizedResponse: normalized)
            }
            return GradeResult(correctness: .incorrect, normalizedResponse: normalized)

        case .freeResponse:
            return GradeResult(correctness: .needsReview, normalizedResponse: normalized)
        }
    }

    /// 文本比较：全角转半角、忽略大小写、空白与标点符号。
    public static func normalize(_ text: String) -> String {
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        value = value.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? value
        value = value.lowercased()
        let ignored = CharacterSet.whitespacesAndNewlines
            .union(.punctuationCharacters)
            .union(.symbols)
        let scalars = value.unicodeScalars.filter { !ignored.contains($0) }
        return String(String.UnicodeScalarView(scalars))
    }

    /// 数值答案的直接值；若数字后紧跟百分号，会同时返回除以 100 的等价形式。
    public static func parseNumericCandidates(_ text: String) -> [Double] {
        let form = numericForm(text)
        guard !form.isEmpty else { return [] }
        let nsRange = NSRange(form.startIndex..<form.endIndex, in: form)
        var candidates: [Double] = []
        for match in numberRegex.matches(in: form, options: [], range: nsRange) {
            guard let range = Range(match.range, in: form) else { continue }
            let token = String(form[range]).replacingOccurrences(of: " ", with: "")
            let value: Double?
            if token.contains("/") {
                let parts = token.split(separator: "/", maxSplits: 1).map(String.init)
                if parts.count == 2, let numerator = Double(parts[0]), let denominator = Double(parts[1]), denominator != 0 {
                    value = numerator / denominator
                } else {
                    value = nil
                }
            } else {
                value = Double(token)
            }
            guard let value, value.isFinite else { continue }
            candidates.append(value)
            let upper = match.range.upperBound
            if upper < nsRange.length {
                let nextIndex = form.index(form.startIndex, offsetBy: upper)
                if form[nextIndex] == "%" {
                    candidates.append(value / 100.0)
                }
            }
        }
        return candidates
    }

    public static func parseNumeric(_ text: String) -> Double? {
        parseNumericCandidates(text).first
    }

    private static func numericForm(_ text: String) -> String {
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        value = value.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? value
        value = value.replacingOccurrences(of: "负", with: "-")
        value = value.replacingOccurrences(of: "−", with: "-")
        if let equals = value.range(of: "=", options: .backwards) {
            value = String(value[equals.upperBound...])
        }
        value = value.replacingOccurrences(of: ",", with: "")
        value = value.replacingOccurrences(of: " ", with: "")
        return value
    }

    private static func matchedMistake(in question: Question, response: String, normalized: String) -> CommonMistake? {
        for mistake in question.commonMistakes {
            if question.answerKind == .numeric {
                let responseValues = parseNumericCandidates(response)
                let mistakeValues = parseNumericCandidates(mistake.answer)
                let numericEqual = responseValues.contains { candidate in
                    mistakeValues.contains { abs(candidate - $0) <= tolerance(for: $0) }
                }
                if numericEqual { return mistake }
            }
            let mistakeNormalized = normalize(mistake.answer)
            if !mistakeNormalized.isEmpty && mistakeNormalized == normalized {
                return mistake
            }
        }
        return nil
    }

    private static func tolerance(for expected: Double) -> Double {
        max(1e-6, abs(expected) * 1e-6)
    }
}

/// 分层提示：一次只给一步，避免“一键看答案”。
public struct HintLadder: Equatable, Sendable {
    public let hints: [String]

    public init(hints: [String]) {
        self.hints = hints.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    public var total: Int { hints.count }

    public func nextHint(revealed: Int) -> String? {
        guard revealed >= 0, revealed < hints.count else { return nil }
        return hints[revealed]
    }

    public func visibleHints(revealed: Int) -> [String] {
        guard revealed > 0 else { return [] }
        return Array(hints.prefix(min(revealed, hints.count)))
    }

    public func remaining(after revealed: Int) -> Int {
        max(0, hints.count - max(0, revealed))
    }
}

public struct AttributionSuggestion: Equatable, Sendable {
    public enum Source: String, Sendable {
        case ai
        case rule
        case student
    }

    public let errorType: ErrorType
    public let confidence: Double
    public let explanation: String
    public let source: Source

    public init(errorType: ErrorType, confidence: Double, explanation: String, source: Source) {
        self.errorType = errorType
        self.confidence = confidence
        self.explanation = explanation
        self.source = source
    }
}

/// 本地错因归因规则；AI 给出的归因只作为“建议”，学生始终可以修改。
public enum ErrorAttributor {
    public static func suggest(
        question: Question,
        grade: GradeResult,
        skipped: Bool = false,
        ai: AIEvaluation? = nil
    ) -> AttributionSuggestion? {
        guard grade.correctness == .incorrect else { return nil }
        if let ai, let type = ai.errorType {
            let text = ai.errorExplanation.isEmpty ? ai.feedback : ai.errorExplanation
            return AttributionSuggestion(
                errorType: type,
                confidence: clamp(ai.confidence > 0 ? ai.confidence : 0.7),
                explanation: text.isEmpty ? "AI 老师结合你的作答判断，主要卡在「\(type.displayName)」。" : text,
                source: .ai
            )
        }
        if let mistake = grade.matchedMistake {
            return AttributionSuggestion(
                errorType: mistake.errorType,
                confidence: 0.86,
                explanation: mistake.message,
                source: .rule
            )
        }
        if skipped || grade.normalizedResponse.isEmpty {
            return AttributionSuggestion(
                errorType: .method,
                confidence: 0.5,
                explanation: "这道题暂时没有思路，先从理解题意和找到第一步入手。",
                source: .rule
            )
        }
        if question.answerKind == .numeric {
            return AttributionSuggestion(
                errorType: .calculation,
                confidence: 0.45,
                explanation: "答案数值有偏差，先回头检查每一步运算，尤其是符号、通分和单位。",
                source: .rule
            )
        }
        let fallback = question.likelyErrorTypes.first ?? .concept
        return AttributionSuggestion(
            errorType: fallback,
            confidence: 0.45,
            explanation: "先回想自己做到哪一步开始不确定，再选择最贴近的错因。",
            source: .rule
        )
    }

    private static func clamp(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }
}
