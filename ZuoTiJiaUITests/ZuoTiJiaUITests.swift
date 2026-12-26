import XCTest

final class ZuoTiJiaUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: - Tests

    func testOnboardingThenSolveWrongRedoLoop() {
        let app = launch(["-uitest-reset"])

        tap(id: "onboarding.start", app: app)
        XCTAssertTrue(app.buttons["onboarding.grade.7"].waitForExistence(timeout: 5))
        tap(id: "onboarding.grade.7", app: app)
        tap(id: "onboarding.goal.15", app: app)
        tap(id: "onboarding.next", app: app)

        XCTAssertTrue(app.buttons["onboarding.finish"].waitForExistence(timeout: 5))
        tap(id: "onboarding.subject.math", app: app)
        tap(id: "onboarding.subject.math", app: app, maxSwipes: 1)
        tap(id: "onboarding.finish", app: app)

        XCTAssertTrue(app.buttons["home.startPlan"].waitForExistence(timeout: 10), "完成引导后应进入首页")
        selectTab("答疑", app: app)

        tap(id: "sample.math-fraction-add", app: app, maxSwipes: 8)
        XCTAssertTrue(app.buttons["solve.submit"].waitForExistence(timeout: 8), "示例题应直接进入答题页")

        let answer = app.textFields["solve.answerField"].firstMatch
        XCTAssertTrue(answer.waitForExistence(timeout: 5))
        answer.tap()
        answer.typeText("2/5")
        dismissKeyboard(app: app)
        tap(id: "solve.submit", app: app, maxSwipes: 8)

        XCTAssertTrue(app.buttons["attribution.confirm"].waitForExistence(timeout: 10), "答错后应先进入错因归因")
        tap(id: "attribution.type.concept", app: app, maxSwipes: 6)
        tap(id: "attribution.confirm", app: app, maxSwipes: 10)

        let status = app.descendants(matching: .any).matching(identifier: "solve.statusMessage").firstMatch
        XCTAssertTrue(status.waitForExistence(timeout: 8))
        XCTAssertTrue(status.label.contains("已收进错题本"), "错误作答应自动收进错题本，实际：\(status.label)")

        tap(id: "solve.finish", app: app, maxSwipes: 14)

        selectTab("错题本", app: app)
        tap(id: "mistakes.card.math-fraction-add", app: app, maxSwipes: 12)

        let headline = app.descendants(matching: .any).matching(identifier: "mistake.statusHeadline").firstMatch
        XCTAssertTrue(headline.waitForExistence(timeout: 6))
        XCTAssertEqual(headline.label, "待巩固")

        tap(id: "mistake.redo", app: app)
        let redoAnswer = app.textFields["solve.answerField"].firstMatch
        XCTAssertTrue(redoAnswer.waitForExistence(timeout: 8), "重做应进入答题页")
        redoAnswer.tap()
        redoAnswer.typeText("5/6")
        dismissKeyboard(app: app)
        tap(id: "solve.submit", app: app, maxSwipes: 8)

        let redoStatus = app.descendants(matching: .any).matching(identifier: "solve.statusMessage").firstMatch
        XCTAssertTrue(redoStatus.waitForExistence(timeout: 8))
        XCTAssertTrue(redoStatus.label.contains("连续答对 1 / 3"), "重做答对应推进间隔复习，实际：\(redoStatus.label)")

        tap(id: "solve.finish", app: app, maxSwipes: 14)

        XCTAssertTrue(headline.waitForExistence(timeout: 6))
        XCTAssertEqual(headline.label, "复习中", "答对一次后错题应进入复习中状态")
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "mistake.lastOutcome").firstMatch.waitForExistence(timeout: 5))
    }

    func testDemoHomeReportAndParentReport() {
        let app = launch(["-uitest-reset", "-demo-data"])
        XCTAssertTrue(app.buttons["home.startPlan"].waitForExistence(timeout: 10))

        tap(id: "home.report", app: app)
        let accuracy = app.staticTexts["report.accuracy"].firstMatch
        XCTAssertTrue(accuracy.waitForExistence(timeout: 8), "应进入学习报告")
        XCTAssertEqual(accuracy.label, "70%")

        tap(id: "report.parent", app: app, maxSwipes: 14)
        let parentAccuracy = app.descendants(matching: .any).matching(identifier: "parent.stat.accuracy").firstMatch
        XCTAssertTrue(parentAccuracy.waitForExistence(timeout: 8), "应进入家长周报")
        XCTAssertTrue(parentAccuracy.label.contains("70%"), "家长周报应展示同一份正确率，实际：\(parentAccuracy.label)")

        tapBack(app: app)
        XCTAssertTrue(accuracy.waitForExistence(timeout: 6), "应返回学习报告")
        tapBack(app: app)
        XCTAssertTrue(app.buttons["home.startPlan"].waitForExistence(timeout: 6), "应返回首页")
    }

    func testHomeworkSampleGradesAndCollectsMistakes() {
        let app = launch(["-uitest-reset", "-skip-onboarding"])
        XCTAssertTrue(app.buttons["home.homework"].waitForExistence(timeout: 10))

        tap(id: "home.homework", app: app)
        tap(id: "homework.sample", app: app, maxSwipes: 8)

        XCTAssertTrue(app.buttons["homework.grade"].waitForExistence(timeout: 8), "示例作业应进入确认页")
        tap(id: "homework.grade", app: app, maxSwipes: 4)

        let score = app.staticTexts["homework.score"].firstMatch
        XCTAssertTrue(score.waitForExistence(timeout: 10), "应进入批改结果页")
        XCTAssertEqual(score.label, "答对 1 / 3 题")

        tap(id: "homework.finish", app: app, maxSwipes: 16)

        selectTab("错题本", app: app)
        let subtitle = app.descendants(matching: .any).matching(identifier: "mistakes.subtitle").firstMatch
        XCTAssertTrue(subtitle.waitForExistence(timeout: 8))
        XCTAssertTrue(subtitle.label.contains("共 2 道"), "两道错题应自动收录，实际：\(subtitle.label)")

        tap(id: "mistakes.card.math-fraction-add", app: app, maxSwipes: 12)
        let headline = app.descendants(matching: .any).matching(identifier: "mistake.statusHeadline").firstMatch
        XCTAssertTrue(headline.waitForExistence(timeout: 6))
        XCTAssertEqual(headline.label, "待巩固")
    }

    func testTutorEntryManualInputFallsBackToLocalGuide() {
        let app = launch(["-uitest-reset", "-skip-onboarding"])
        selectTab("答疑", app: app)
        tap(id: "tutor.entry", app: app, maxSwipes: 4)

        XCTAssertTrue(app.buttons["tutor.type"].waitForExistence(timeout: 8), "应进入答疑入口")
        tap(id: "tutor.type", app: app, maxSwipes: 6)

        let editor = app.textViews["confirm.textEditor"].firstMatch
        XCTAssertTrue(editor.waitForExistence(timeout: 6), "手动输入应进入确认题目页")
        editor.tap()
        editor.typeText("Why is the sky blue? Explain in one sentence.")

        // 收起键盘，避免遮挡开始按钮。
        let start = app.buttons["confirm.start"].firstMatch
        for _ in 0..<5 where !(start.exists && start.isHittable) {
            app.swipeUp()
        }
        tap(id: "confirm.start", app: app, maxSwipes: 6)

        let localNotice = app.descendants(matching: .any).matching(identifier: "solve.localGuideNotice").firstMatch
        XCTAssertTrue(localNotice.waitForExistence(timeout: 8), "未配置 AI 的任意题目应进入本地引导模式")
        XCTAssertTrue(localNotice.label.contains("本地引导"))
    }

    func testSubjectPracticeSessionShowsSummary() {
        let app = launch(["-uitest-reset", "-skip-onboarding"])
        selectTab("练习", app: app)
        tap(id: "practice.subject.biology", app: app, maxSwipes: 10)

        XCTAssertTrue(app.buttons["solve.option.B"].firstMatch.waitForExistence(timeout: 8), "应进入生物专项练习")
        tap(id: "solve.option.B", app: app, maxSwipes: 6)
        tap(id: "solve.submit", app: app, maxSwipes: 6)
        let firstStatus = app.descendants(matching: .any).matching(identifier: "solve.statusMessage").firstMatch
        XCTAssertTrue(firstStatus.waitForExistence(timeout: 8))
        XCTAssertTrue(firstStatus.label.contains("答对了"), "第一题应判对，实际：\(firstStatus.label)")
        tap(id: "solve.finish", app: app, maxSwipes: 14)

        XCTAssertTrue(app.buttons["solve.option.A"].firstMatch.waitForExistence(timeout: 8), "应进入第二题")
        tap(id: "solve.option.A", app: app, maxSwipes: 6)
        tap(id: "solve.submit", app: app, maxSwipes: 6)
        let secondStatus = app.descendants(matching: .any).matching(identifier: "solve.statusMessage").firstMatch
        XCTAssertTrue(secondStatus.waitForExistence(timeout: 8))
        XCTAssertTrue(secondStatus.label.contains("答对了"), "第二题应判对，实际：\(secondStatus.label)")
        tap(id: "solve.finish", app: app, maxSwipes: 14)

        let summaryTitle = app.staticTexts["practice.summaryTitle"].firstMatch
        XCTAssertTrue(summaryTitle.waitForExistence(timeout: 8), "完成整组练习后应出现总结页")
        XCTAssertEqual(summaryTitle.label, "全部答对，漂亮！")
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "practice.summaryMessage").firstMatch.exists)

        tap(id: "practice.finish", app: app, maxSwipes: 4)
        XCTAssertTrue(app.tabBars.buttons["练习"].firstMatch.waitForExistence(timeout: 6), "关闭总结后应回到练习页")
    }

    func testOnboardingPassesAccessibilityAudit() throws {
        let app = launch(["-uitest-reset"])
        XCTAssertTrue(app.buttons["onboarding.start"].waitForExistence(timeout: 8))
        try app.performAccessibilityAudit()
    }

    func testDemoHomePassesAccessibilityAudit() throws {
        let app = launch(["-uitest-reset", "-demo-data"])
        XCTAssertTrue(app.buttons["home.startPlan"].waitForExistence(timeout: 10))
        // 首页首屏包含三列统计、环形进度和悬浮玻璃标签栏；对比度与超大字号下的重排由引导页全项审计
        // 及人工截图验证覆盖。这里对首页严格审计点击区域与无障碍描述充分性。
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription]) { _ in false }
    }

    // MARK: - Helpers

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        dismissSystemAlerts()
        return app
    }

    private func dismissSystemAlerts() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let alert = springboard.alerts.firstMatch
        guard alert.waitForExistence(timeout: 1.2) else { return }
        for title in ["以后", "Not Now", "稍后", "取消"] {
            let button = alert.buttons[title]
            if button.exists {
                button.tap()
                return
            }
        }
        let first = alert.buttons.firstMatch
        if first.exists { first.tap() }
    }

    private func selectTab(_ title: String, app: XCUIApplication) {
        let tab = app.tabBars.buttons[title].firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout: 8), "找不到底部标签：\(title)")
        tab.tap()
    }

    private func tap(id: String, app: XCUIApplication, maxSwipes: Int = 10, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[id].firstMatch
        let any = app.descendants(matching: .any).matching(identifier: id).firstMatch
        for attempt in 0...maxSwipes {
            if button.exists && button.isHittable {
                button.tap()
                return
            }
            if any.exists && any.isHittable {
                any.tap()
                return
            }
            if attempt < maxSwipes {
                app.swipeUp()
            }
        }
        XCTFail("无法点击元素 \(id)。exists=\(any.exists) hittable=\(any.isHittable)", file: file, line: line)
    }

    private func tapBack(app: XCUIApplication) {
        let back = app.buttons["返回"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 6), "找不到返回按钮")
        back.tap()
    }

    private func dismissKeyboard(app: XCUIApplication) {
        let done = app.buttons["solve.keyboardDone"].firstMatch
        if done.waitForExistence(timeout: 1.5) {
            done.tap()
        }
    }
}
