import XCTest

final class ScreenshotUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    func testStudyFlowScreenshots() {
        let app = launch(["-uitest-reset", "-demo-data"])
        XCTAssertTrue(app.buttons["home.startPlan"].waitForExistence(timeout: 10))
        snap(app, "01-home")

        selectTab("答疑", app: app)
        tap(id: "sample.math-fraction-add", app: app, maxSwipes: 8)
        XCTAssertTrue(app.textFields["solve.answerField"].firstMatch.waitForExistence(timeout: 8))
        snap(app, "02-solve-question")

        tap(id: "solve.hint", app: app, maxSwipes: 4)
        snap(app, "03-solve-hint")

        let answer = app.textFields["solve.answerField"].firstMatch
        for _ in 0..<6 where !(answer.exists && answer.isHittable) {
            app.swipeUp()
        }
        answer.tap()
        answer.typeText("2/5")
        dismissKeyboard(app: app)
        tap(id: "solve.submit", app: app, maxSwipes: 8)

        XCTAssertTrue(app.buttons["attribution.confirm"].waitForExistence(timeout: 10))
        snap(app, "04-attribution")
        tap(id: "attribution.type.concept", app: app, maxSwipes: 6)
        tap(id: "attribution.confirm", app: app, maxSwipes: 10)

        let status = app.descendants(matching: .any).matching(identifier: "solve.statusMessage").firstMatch
        XCTAssertTrue(status.waitForExistence(timeout: 8))
        snap(app, "05-explanation")

        app.swipeUp()
        app.swipeUp()
        app.swipeUp()
        snap(app, "06-explanation-steps")

        tap(id: "solve.chat", app: app, maxSwipes: 8)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "chat.greeting").firstMatch.waitForExistence(timeout: 8))
        snap(app, "07-chat")

        tap(id: "chat.chip.0", app: app, maxSwipes: 2)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "chat.assistantMessage").firstMatch.waitForExistence(timeout: 8))
        sleep(1)
        snap(app, "08-chat-reply")

        app.buttons["chat.close"].firstMatch.tap()
        tap(id: "solve.finish", app: app, maxSwipes: 16)
        selectTab("错题本", app: app)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "mistakes.subtitle").firstMatch.waitForExistence(timeout: 8))
        snap(app, "09-mistakes")

        tap(id: "mistakes.card.math-discount", app: app, maxSwipes: 14)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "mistake.statusHeadline").firstMatch.waitForExistence(timeout: 8))
        snap(app, "10-mistake-detail")
    }

    func testReportProfileAndHomeworkScreenshots() {
        let app = launch(["-uitest-reset", "-demo-data"])
        XCTAssertTrue(app.buttons["home.startPlan"].waitForExistence(timeout: 10))

        tap(id: "home.report", app: app)
        XCTAssertTrue(app.staticTexts["report.accuracy"].firstMatch.waitForExistence(timeout: 8))
        snap(app, "11-report-top")

        app.swipeUp()
        app.swipeUp()
        snap(app, "12-report-charts")

        tap(id: "report.parent", app: app, maxSwipes: 14)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "parent.stat.accuracy").firstMatch.waitForExistence(timeout: 8))
        snap(app, "13-parent-report")
        app.swipeUp()
        app.swipeUp()
        snap(app, "14-parent-report-more")

        tapBack(app: app)
        tapBack(app: app)
        selectTab("我的", app: app)
        snap(app, "15-profile")

        tap(id: "profile.aiSettings", app: app, maxSwipes: 8)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "ai.currentStatus").firstMatch.waitForExistence(timeout: 8))
        snap(app, "16-ai-settings")
        tapBack(app: app)

        selectTab("今天", app: app)
        tap(id: "home.homework", app: app)
        XCTAssertTrue(app.buttons["homework.sample"].waitForExistence(timeout: 8))
        snap(app, "17-homework-entry")
        tap(id: "homework.sample", app: app, maxSwipes: 8)
        XCTAssertTrue(app.buttons["homework.grade"].waitForExistence(timeout: 8))
        snap(app, "18-homework-setup")
        tap(id: "homework.grade", app: app, maxSwipes: 4)
        XCTAssertTrue(app.staticTexts["homework.score"].firstMatch.waitForExistence(timeout: 10))
        snap(app, "19-homework-results")
    }

    func testOnboardingScreenshots() {
        let app = launch(["-uitest-reset"])
        XCTAssertTrue(app.buttons["onboarding.start"].waitForExistence(timeout: 8))
        snap(app, "20-onboarding-welcome")
        tap(id: "onboarding.start", app: app)
        XCTAssertTrue(app.buttons["onboarding.grade.7"].waitForExistence(timeout: 5))
        snap(app, "21-onboarding-profile")
        tap(id: "onboarding.next", app: app)
        XCTAssertTrue(app.buttons["onboarding.finish"].waitForExistence(timeout: 5))
        snap(app, "22-onboarding-subjects")
    }

    // MARK: - Helpers

    private func snap(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let alert = springboard.alerts.firstMatch
        if alert.waitForExistence(timeout: 1) {
            for title in ["以后", "Not Now"] where alert.buttons[title].exists {
                alert.buttons[title].tap()
                break
            }
        }
        return app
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
            if attempt < maxSwipes { app.swipeUp() }
        }
        XCTFail("无法点击元素 \(id)。exists=\(any.exists) hittable=\(any.isHittable)", file: file, line: line)
    }

    private func tapBack(app: XCUIApplication) {
        let back = app.buttons["返回"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 6))
        back.tap()
    }

    private func dismissKeyboard(app: XCUIApplication) {
        let done = app.buttons["solve.keyboardDone"].firstMatch
        if done.waitForExistence(timeout: 1.5) {
            done.tap()
        }
    }
}
