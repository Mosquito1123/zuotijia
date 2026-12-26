import XCTest
@testable import ZuoTiJiaCore

final class SeedLibraryTests: XCTestCase {
    private let library = SeedLibrary.bundled

    func testBundledLibraryLoadsWithFullSubjectCoverage() throws {
        let library = try SeedLibrary.loadBundled()
        XCTAssertEqual(library.questions.count, 34)
        XCTAssertEqual(library.mainQuestions.count, 17)
        for subject in Subject.allCases {
            let mains = library.mainQuestions.filter { $0.subject == subject }
            let variants = library.questions.filter { $0.subject == subject && $0.origin == .curatedVariant }
            XCTAssertFalse(mains.isEmpty, "\(subject) 缺少主问题")
            XCTAssertEqual(variants.count, mains.count, "\(subject) 的主问题与变式数量应一致")
        }
    }

    func testEveryQuestionIsWellFormed() throws {
        let library = try SeedLibrary.loadBundled()
        let ids = library.questions.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count, "题目 ID 必须唯一")
        let idSet = Set(ids)

        for question in library.questions {
            XCTAssertTrue((1...12).contains(question.grade), question.id)
            XCTAssertTrue((1...3).contains(question.difficulty), question.id)
            XCTAssertFalse(question.stem.isEmpty, question.id)
            XCTAssertFalse(question.knowledgePoints.isEmpty, question.id)
            XCTAssertEqual(question.hints.count, 3, "\(question.id) 应有 3 条提示")
            XCTAssertTrue(question.hints.allSatisfy { !$0.isEmpty }, question.id)
            XCTAssertGreaterThanOrEqual(question.steps.count, 2, question.id)
            XCTAssertTrue(question.steps.allSatisfy { !$0.title.isEmpty && !$0.detail.isEmpty }, question.id)
            XCTAssertFalse(question.likelyErrorTypes.isEmpty, question.id)
            XCTAssertTrue(question.acceptedAnswers.contains(question.answer), question.id)
            XCTAssertTrue((1...15).contains(question.estimatedMinutes), question.id)
            XCTAssertEqual(question.origin, question.parentID == nil ? .curated : .curatedVariant, question.id)

            if let parent = question.parentID {
                XCTAssertTrue(idSet.contains(parent), "\(question.id) 的母题不存在")
                XCTAssertNotEqual(parent, question.id)
            }
            if let firstHint = question.hints.first {
                XCTAssertFalse(firstHint == question.answer, "提示不应直接泄露答案：\(question.id)")
            }

            switch question.answerKind {
            case .singleChoice:
                let optionIDs = Set(question.options.map(\.id))
                XCTAssertGreaterThanOrEqual(question.options.count, 2, question.id)
                XCTAssertTrue(optionIDs.contains(question.answer), "\(question.id) 的答案不在选项中")
                XCTAssertTrue(question.acceptedAnswers.allSatisfy { optionIDs.contains($0) }, question.id)
            case .numeric:
                XCTAssertNotNil(DeterministicGrader.parseNumeric(question.answer), "\(question.id) 的数值答案无法解析")
                XCTAssertTrue(question.options.isEmpty, question.id)
            case .exactText, .freeResponse:
                XCTAssertTrue(question.options.isEmpty, question.id)
            }

            for mistake in question.commonMistakes {
                XCTAssertNotEqual(DeterministicGrader.normalize(mistake.answer), DeterministicGrader.normalize(question.answer), "\(question.id) 的常见错误不应等于正确答案")
                XCTAssertFalse(mistake.message.isEmpty, question.id)
                if question.answerKind == .singleChoice {
                    XCTAssertTrue(question.options.map(\.id).contains(mistake.answer), question.id)
                }
            }
            for followUp in question.followUps {
                XCTAssertFalse(followUp.question.isEmpty, question.id)
            }
        }
    }

    func testEveryMainQuestionHasAtLeastOneUsableVariant() {
        for main in library.mainQuestions {
            let variants = library.variants(for: main)
            XCTAssertFalse(variants.isEmpty, "\(main.id) 缺少同类变式")
            for variant in variants {
                XCTAssertEqual(variant.parentID, main.id)
                XCTAssertEqual(variant.subject, main.subject)
            }
            let variant = variants[0]
            XCTAssertEqual(library.variants(for: variant).isEmpty, true, "当前只有一层变式")
        }
    }

    func testMatchingFindsSeededQuestionFromNoisyOCRText() {
        XCTAssertEqual(library.match(text: "计算：1/2 + 1/3 = ？")?.id, "math-fraction-add")
        XCTAssertEqual(library.match(text: "1. 计算 1/2+1/3=?")?.id, "math-fraction-add")
        XCTAssertEqual(library.match(text: "解方程: 2x+5=17, x=?")?.id, "math-linear-equation")
        XCTAssertNil(library.match(text: "请以‘我的周末’为题写一篇作文，不少于 500 字。"))
        XCTAssertNil(library.match(text: "短"))
        XCTAssertNil(library.match(text: ""))
    }

    func testSubjectScopeBreaksTies() {
        // 同一道题只存在于数学题库，带数学范围时仍能匹配。
        XCTAssertEqual(library.match(text: "解方程：2x + 5 = 17，x = ？", subjectScope: .math)?.id, "math-linear-equation")
    }

    func testRecommendedQuestionsPrioritizeKnowledgePointsAndExclusions() {
        let targeted = library.recommendedQuestions(
            subject: .math,
            knowledgePoints: ["异分母分数加法"],
            grade: 5,
            excluding: [],
            limit: 3
        )
        XCTAssertEqual(Array(targeted.prefix(2).map(\.id)), ["math-fraction-add", "math-fraction-add-v1"])
        XCTAssertEqual(targeted.count, 3)

        let excludingFraction = library.recommendedQuestions(
            subject: .math,
            knowledgePoints: ["异分母分数加法"],
            grade: 5,
            excluding: ["math-fraction-add"],
            limit: 2
        )
        XCTAssertEqual(excludingFraction.first?.id, "math-fraction-add-v1")
        XCTAssertFalse(excludingFraction.contains { $0.id == "math-fraction-add" })

        let allExcluded = Set(library.questions.filter { $0.subject == .math }.map(\.id))
        XCTAssertTrue(library.recommendedQuestions(subject: .math, knowledgePoints: [], grade: 7, excluding: allExcluded, limit: 5).isEmpty)
        XCTAssertTrue(library.recommendedQuestions(subject: .math, knowledgePoints: [], grade: 7, limit: 0).isEmpty)
    }

    func testRecommendedMainQuestionsComeBeforeVariantsWithoutKnowledgeFocus() {
        let recommended = library.recommendedQuestions(subject: .math, knowledgePoints: [], grade: 7, limit: 5)
        XCTAssertEqual(recommended.count, 5)
        XCTAssertTrue(recommended.allSatisfy { $0.origin == .curated }, "应先练主问题，再练变式")
        XCTAssertEqual(recommended.first?.id, "math-linear-equation", "年级最贴近的题目优先")
    }

    func testPracticeQuestionsAreGradeAwareAndLimited() {
        let biology = library.practiceQuestions(subject: .biology, grade: 7, limit: 1)
        XCTAssertEqual(biology.map(\.id), ["biology-photosynthesis"])
        XCTAssertEqual(library.practiceQuestions(subject: .biology, grade: 7, limit: 10).count, 2)
        XCTAssertTrue(library.practiceQuestions(subject: .math, grade: 7, limit: 0).isEmpty)
        XCTAssertEqual(library.question(id: "missing"), nil)
        XCTAssertEqual(library.questions(for: .politics).count, 2)
    }

    func testDecodeRejectsBrokenPayload() {
        XCTAssertThrowsError(try SeedLibrary.decode(Data("not json".utf8)))
        XCTAssertThrowsError(try SeedLibrary.decode(Data("{\"version\":1,\"questions\":[{\"id\":\"x\"}]}".utf8)))
    }

    func testLocalGuideBuilderProducesHonestScaffold() {
        let guide = LocalGuideBuilder.makeQuestion(text: "  一道全新的题目  ", subject: .physics, grade: 8)
        XCTAssertTrue(guide.id.hasPrefix("local-"))
        XCTAssertEqual(guide.origin, .localGuide)
        XCTAssertEqual(guide.stem, "一道全新的题目")
        XCTAssertEqual(guide.answer, "")
        XCTAssertEqual(guide.answerKind, .freeResponse)
        XCTAssertEqual(guide.hints.count, 3)
        XCTAssertEqual(guide.steps.count, 3)
        XCTAssertEqual(guide.knowledgePoints, ["自主思考"])
        XCTAssertEqual(guide.followUps.count, 3)
        XCTAssertTrue(guide.isLocalGuide)
        XCTAssertTrue(guide.needsSelfAssessment)
    }
}
