import XCTest
@testable import ZuoTiJiaCore

final class DeterministicGraderTests: XCTestCase {
    private let library = SeedLibrary.bundled

    private func question(_ id: String) -> Question {
        guard let value = library.question(id: id) else {
            XCTFail("Missing seed question \(id)")
            fatalError("Missing seed question \(id)")
        }
        return value
    }

    func testNumericParsingHandlesCommonStudentFormats() {
        XCTAssertEqual(DeterministicGrader.parseNumeric("60"), 60)
        XCTAssertEqual(DeterministicGrader.parseNumeric("x=6"), 6)
        XCTAssertEqual(DeterministicGrader.parseNumeric("x = -3.5"), -3.5)
        XCTAssertEqual(DeterministicGrader.parseNumeric("答案：5/6")!, 5.0 / 6.0, accuracy: 1e-9)
        XCTAssertEqual(DeterministicGrader.parseNumeric("６／５")!, 1.2, accuracy: 1e-9)
        XCTAssertEqual(DeterministicGrader.parseNumeric("速度是 60 千米/时"), 60)
        XCTAssertEqual(DeterministicGrader.parseNumeric("面积是12平方厘米"), 12)
        XCTAssertEqual(DeterministicGrader.parseNumeric("1,020"), 1020)
        XCTAssertEqual(DeterministicGrader.parseNumeric("30%"), 30)
        XCTAssertTrue(DeterministicGrader.parseNumericCandidates("30%").contains(0.3))
        XCTAssertEqual(DeterministicGrader.parseNumeric("负三分之二".replacingOccurrences(of: "三分之二", with: "2/3")), -2.0 / 3.0)
        XCTAssertNil(DeterministicGrader.parseNumeric("没有数字"))
        XCTAssertNil(DeterministicGrader.parseNumeric("3/0"))
    }

    func testNumericGradingAcceptsEquivalentAnswers() {
        let q = question("math-fraction-add")
        XCTAssertEqual(DeterministicGrader.grade(question: q, response: "5/6").correctness, .correct)
        XCTAssertEqual(DeterministicGrader.grade(question: q, response: "10/12").correctness, .correct)
        XCTAssertEqual(DeterministicGrader.grade(question: q, response: "x = 5/6").correctness, .correct)
        XCTAssertEqual(DeterministicGrader.grade(question: q, response: " 六分之五 ").correctness, .correct)
        XCTAssertEqual(DeterministicGrader.grade(question: q, response: "0.833").correctness, .incorrect)
        XCTAssertEqual(DeterministicGrader.grade(question: q, response: "").correctness, .incorrect)
    }

    func testNumericGradingRecognizesCommonMistake() {
        let fraction = question("math-fraction-add")
        let wrongFraction = DeterministicGrader.grade(question: fraction, response: "2/5")
        XCTAssertEqual(wrongFraction.correctness, .incorrect)
        XCTAssertEqual(wrongFraction.matchedMistake?.errorType, .concept)
        XCTAssertFalse(wrongFraction.matchedMistake?.message.isEmpty ?? true)

        let linear = question("math-linear-equation")
        XCTAssertEqual(DeterministicGrader.grade(question: linear, response: "x=6").correctness, .correct)
        XCTAssertEqual(DeterministicGrader.grade(question: linear, response: "6").correctness, .correct)
        let wrongLinear = DeterministicGrader.grade(question: linear, response: "12")
        XCTAssertEqual(wrongLinear.matchedMistake?.errorType, .method)

        // 常见错误答案在等价写法下也能被识别（2/5 = 0.4）。
        XCTAssertEqual(DeterministicGrader.grade(question: fraction, response: "0.4").matchedMistake?.errorType, .concept)
    }

    func testExactTextIgnoresCaseWhitespaceAndPunctuation() {
        let poem = question("chinese-poem")
        XCTAssertEqual(DeterministicGrader.grade(question: poem, response: "自缘身在最高层。").correctness, .correct)
        XCTAssertEqual(DeterministicGrader.grade(question: poem, response: " 自缘身在最高层 ").correctness, .correct)
        let wrong = DeterministicGrader.grade(question: poem, response: "只缘身在最高层")
        XCTAssertEqual(wrong.correctness, .incorrect)
        XCTAssertEqual(wrong.matchedMistake?.errorType, .memory)

        let english = question("english-fill-blank")
        XCTAssertEqual(DeterministicGrader.grade(question: english, response: " Finished! ").correctness, .correct)
        XCTAssertEqual(DeterministicGrader.grade(question: english, response: "finish").matchedMistake?.errorType, .concept)
    }

    func testSingleChoiceNormalizesFullWidthAndCase() {
        let q = question("english-present-simple")
        XCTAssertEqual(DeterministicGrader.grade(question: q, response: "B").correctness, .correct)
        XCTAssertEqual(DeterministicGrader.grade(question: q, response: " b. ").correctness, .correct)
        XCTAssertEqual(DeterministicGrader.grade(question: q, response: "Ｂ").correctness, .correct)
        let wrong = DeterministicGrader.grade(question: q, response: "A")
        XCTAssertEqual(wrong.correctness, .incorrect)
        XCTAssertEqual(wrong.matchedMistake?.errorType, .concept)
    }

    func testFreeResponseAlwaysNeedsReview() {
        let q = question("english-present-simple")
        let free = Question(
            id: "free",
            subject: .chinese,
            grade: 7,
            knowledgePoints: ["表达"],
            stem: "说说你的看法",
            answer: "参考",
            answerKind: .freeResponse
        )
        XCTAssertEqual(DeterministicGrader.grade(question: q, response: "B").correctness, .correct)
        XCTAssertEqual(DeterministicGrader.grade(question: free, response: "参考").correctness, .needsReview)
        let guide = LocalGuideBuilder.makeQuestion(text: "一道没法匹配的题", subject: .math, grade: 7)
        XCTAssertEqual(DeterministicGrader.grade(question: guide, response: "我的思路").correctness, .needsReview)
    }

    func testHintLadderRevealsOneAtATime() {
        let ladder = HintLadder(hints: ["一", " ", "二", "三"])
        XCTAssertEqual(ladder.total, 3)
        XCTAssertEqual(ladder.nextHint(revealed: 0), "一")
        XCTAssertEqual(ladder.nextHint(revealed: 2), "三")
        XCTAssertNil(ladder.nextHint(revealed: 3))
        XCTAssertNil(ladder.nextHint(revealed: -1))
        XCTAssertEqual(ladder.visibleHints(revealed: 0), [])
        XCTAssertEqual(ladder.visibleHints(revealed: 2), ["一", "二"])
        XCTAssertEqual(ladder.visibleHints(revealed: 99).count, 3)
        XCTAssertEqual(ladder.remaining(after: 1), 2)
        XCTAssertEqual(ladder.remaining(after: 9), 0)
    }

    func testErrorAttributorPrefersAIThenRuleThenFallback() {
        let q = question("math-fraction-add")
        let wrong = DeterministicGrader.grade(question: q, response: "2/5")

        let ai = AIEvaluation(
            correctness: .incorrect,
            errorType: .concept,
            errorExplanation: "AI 认为是没有理解分数单位。",
            feedback: "",
            confidence: 0.91
        )
        let aiSuggestion = ErrorAttributor.suggest(question: q, grade: wrong, ai: ai)
        XCTAssertEqual(aiSuggestion?.source, .ai)
        XCTAssertEqual(aiSuggestion?.errorType, .concept)
        XCTAssertEqual(aiSuggestion?.confidence, 0.91)
        XCTAssertEqual(aiSuggestion?.explanation, "AI 认为是没有理解分数单位。")

        let ruleSuggestion = ErrorAttributor.suggest(question: q, grade: wrong)
        XCTAssertEqual(ruleSuggestion?.source, .rule)
        XCTAssertEqual(ruleSuggestion?.errorType, .concept)
        XCTAssertGreaterThan(ruleSuggestion?.confidence ?? 0, 0.8)

        // 没有命中的数值错误，兜底提示检查计算。
        let mystery = DeterministicGrader.grade(question: q, response: "0.75")
        let fallback = ErrorAttributor.suggest(question: q, grade: mystery)
        XCTAssertEqual(fallback?.errorType, .calculation)
        XCTAssertEqual(fallback?.source, .rule)

        let skipped = DeterministicGrader.grade(question: q, response: "")
        XCTAssertEqual(ErrorAttributor.suggest(question: q, grade: skipped, skipped: true)?.errorType, .method)
        XCTAssertNil(ErrorAttributor.suggest(question: q, grade: GradeResult(correctness: .correct)))
    }
}
