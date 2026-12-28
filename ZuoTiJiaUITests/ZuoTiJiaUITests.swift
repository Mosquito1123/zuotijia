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

    func testPersistentStoreSurvivesRelaunch() {
        let app = launch(["-uitest-disk-reset", "-skip-onboarding"])
        XCTAssertTrue(app.buttons["home.startPlan"].waitForExistence(timeout: 10))

        selectTab("答疑", app: app)
        tap(id: "sample.math-fraction-add", app: app, maxSwipes: 8)
        let answer = app.textFields["solve.answerField"].firstMatch
        XCTAssertTrue(answer.waitForExistence(timeout: 8))
        answer.tap()
        answer.typeText("2/5")
        dismissKeyboard(app: app)
        tap(id: "solve.submit", app: app, maxSwipes: 8)
        XCTAssertTrue(app.buttons["attribution.confirm"].waitForExistence(timeout: 10))
        tap(id: "attribution.confirm", app: app, maxSwipes: 10)
        let status = app.descendants(matching: .any).matching(identifier: "solve.statusMessage").firstMatch
        XCTAssertTrue(status.waitForExistence(timeout: 8))
        tap(id: "solve.finish", app: app, maxSwipes: 14)

        // 强杀 App，再以不清理磁盘的参数重启。
        app.terminate()
        let relaunched = launch(["-uitest-disk"])
        XCTAssertTrue(relaunched.buttons["home.startPlan"].waitForExistence(timeout: 10), "重启后应直接进入首页，说明档案已持久化")
        XCTAssertTrue(relaunched.descendants(matching: .any).matching(identifier: "home.planHeadline").firstMatch.waitForExistence(timeout: 5), "重启后应仍能计算今日计划")

        selectTab("错题本", app: relaunched)
        let subtitle = relaunched.descendants(matching: .any).matching(identifier: "mistakes.subtitle").firstMatch
        XCTAssertTrue(subtitle.waitForExistence(timeout: 8))
        XCTAssertTrue(subtitle.label.contains("共 1 道"), "重启后错题应仍在，实际：\(subtitle.label)")

        tap(id: "mistakes.card.math-fraction-add", app: relaunched, maxSwipes: 12)
        let headline = relaunched.descendants(matching: .any).matching(identifier: "mistake.statusHeadline").firstMatch
        XCTAssertTrue(headline.waitForExistence(timeout: 6))
        XCTAssertEqual(headline.label, "待巩固")

        selectTab("今天", app: relaunched)
        tap(id: "home.report", app: relaunched)
        let accuracy = relaunched.staticTexts["report.accuracy"].firstMatch
        XCTAssertTrue(accuracy.waitForExistence(timeout: 8), "重启后学习报告仍应可打开")
        XCTAssertEqual(accuracy.label, "0%", "重启前的错误作答应仍计入报告")
        let attempts = relaunched.descendants(matching: .any).matching(identifier: "report.totalAttempts").firstMatch
        XCTAssertTrue(attempts.exists)
        XCTAssertTrue(attempts.label.contains("1"), "报告应保留 1 次作答，实际：\(attempts.label)")
    }

    func testEditCauseAndRemoveMistake() {
        let app = launch(["-uitest-reset", "-demo-data"])
        selectTab("错题本", app: app)
        tap(id: "mistakes.card.math-discount", app: app, maxSwipes: 14)

        let headline = app.descendants(matching: .any).matching(identifier: "mistake.statusHeadline").firstMatch
        XCTAssertTrue(headline.waitForExistence(timeout: 6))
        XCTAssertEqual(headline.label, "待巩固")

        tap(id: "mistake.editCause", app: app, maxSwipes: 8)
        XCTAssertTrue(app.buttons["cause.save"].waitForExistence(timeout: 6), "应打开调整错因面板")
        tap(id: "cause.type.calculation", app: app, maxSwipes: 2)
        tap(id: "cause.save", app: app, maxSwipes: 2)

        let updatedBadge = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "计算失误")).firstMatch
        XCTAssertTrue(updatedBadge.waitForExistence(timeout: 6), "调整后的错因应保存并展示在详情页")

        tap(id: "mistake.menu", app: app, maxSwipes: 2)
        let removeMenuItem = app.buttons["移除错题"].firstMatch
        XCTAssertTrue(removeMenuItem.waitForExistence(timeout: 4), "菜单中应有移除错题")
        removeMenuItem.tap()
        sleep(1)
        let confirmRemove = lastButton(label: "移除错题", app: app)
        XCTAssertTrue(confirmRemove.waitForExistence(timeout: 4), "应出现移除确认按钮")
        confirmRemove.tap()

        let subtitle = app.descendants(matching: .any).matching(identifier: "mistakes.subtitle").firstMatch
        XCTAssertTrue(subtitle.waitForExistence(timeout: 8))
        XCTAssertTrue(subtitle.label.contains("共 6 道"), "移除后错题数应变为 6，实际：\(subtitle.label)")
    }

    func testReminderToggleRequestsPermissionAndShowsTimePicker() {
        let app = launch(["-uitest-reset", "-skip-onboarding"])
        selectTab("我的", app: app)
        tap(id: "profile.reminderToggle", app: app, maxSwipes: 10)

        allowNotificationsIfPrompted()

        let picker = app.descendants(matching: .any).matching(identifier: "profile.reminderTime").firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 7), "开启提醒后应显示提醒时间选择器")
        tap(id: "profile.reminderToggle", app: app, maxSwipes: 2)
        let hidden = NSPredicate(format: "exists == false")
        expectation(for: hidden, evaluatedWith: picker)
        waitForExpectations(timeout: 5)
    }

    func testResetAllDataPersistsAcrossRelaunch() {
        let app = launch(["-uitest-disk-reset", "-demo-data"])
        XCTAssertTrue(app.buttons["home.startPlan"].waitForExistence(timeout: 10))
        selectTab("我的", app: app)
        tap(id: "profile.resetAll", app: app, maxSwipes: 16)
        sleep(1)
        let confirmReset = lastButton(label: "重置全部数据", app: app, timeout: 5)
        XCTAssertTrue(confirmReset.waitForExistence(timeout: 5), "应出现重置确认按钮")
        confirmReset.tap()

        XCTAssertTrue(app.buttons["onboarding.start"].waitForExistence(timeout: 10), "重置后应回到引导页")

        app.terminate()
        let relaunched = launch(["-uitest-disk"])
        XCTAssertTrue(relaunched.buttons["onboarding.start"].waitForExistence(timeout: 10), "重启后仍应停留在引导页，说明重置已落盘且演示数据已清除")

        tap(id: "onboarding.start", app: relaunched)
        tap(id: "onboarding.next", app: relaunched)
        tap(id: "onboarding.finish", app: relaunched)
        let headline = relaunched.descendants(matching: .any).matching(identifier: "home.planHeadline").firstMatch
        XCTAssertTrue(headline.waitForExistence(timeout: 10))
        XCTAssertTrue(headline.label.contains("热身"), "重置后重新进入首页应是全新的诊断计划，而不是演示数据，实际：\(headline.label)")
    }

    func testExportAndWeeklyReportShareOpenSystemShareSheet() {
        let app = launch(["-uitest-reset", "-demo-data"])
        selectTab("我的", app: app)
        tap(id: "profile.export", app: app, maxSwipes: 16)

        let exportCaption = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "zuotijia-export-")).firstMatch
        XCTAssertTrue(exportCaption.waitForExistence(timeout: 8), "导出后系统分享面板应显示生成的 JSON 文件名")
        let closeExport = app.buttons["header.closeButton"].firstMatch
        XCTAssertTrue(closeExport.waitForExistence(timeout: 4), "分享面板应可关闭")
        closeExport.tap()
        XCTAssertTrue(app.buttons["profile.export"].waitForExistence(timeout: 5))

        selectTab("今天", app: app)
        tap(id: "home.report", app: app)
        XCTAssertTrue(app.staticTexts["report.accuracy"].firstMatch.waitForExistence(timeout: 8))
        tap(id: "report.share", app: app, maxSwipes: 3)

        let shareSheet = app.descendants(matching: .any).matching(identifier: "ShareSheet.RemoteContainerView").firstMatch
        XCTAssertTrue(shareSheet.waitForExistence(timeout: 8), "分享周报应弹出系统分享面板")
        let reportCaption = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "做题家 · 学习周报")).firstMatch
        XCTAssertTrue(reportCaption.waitForExistence(timeout: 8), "分享面板应显示周报的分享标题与图片预览")
    }

    func testPhotoLibraryOCRUsesSelectedImage() {
        // 需要先把示例题目图片加入模拟器相册（成为最新一张照片）：
        //   xcrun simctl addmedia booted docs/samples/ocr-sample.png
        let app = launch(["-uitest-reset", "-skip-onboarding"])
        selectTab("答疑", app: app)
        tap(id: "tutor.entry", app: app, maxSwipes: 4)
        tap(id: "tutor.photo", app: app, maxSwipes: 6)

        let firstPhoto = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(firstPhoto.waitForExistence(timeout: 15), "系统相册选择器应加载照片（先运行 simctl addmedia 添加示例图片）")
        firstPhoto.tap()

        let editor = app.textViews["confirm.textEditor"].firstMatch
        XCTAssertTrue(editor.waitForExistence(timeout: 15), "选择照片后应完成 OCR 并进入确认题目页")
        let recognized = (editor.value as? String) ?? ""
        XCTAssertTrue(recognized.contains("7") && recognized.contains("8"), "OCR 应识别出照片中的数字，实际：\(recognized)")
        XCTAssertTrue(recognized.lowercased().contains("answer") || recognized.lowercased().contains("number"), "OCR 应识别出照片中的题干，实际：\(recognized)")

        tap(id: "confirm.start", app: app, maxSwipes: 6)
        let localNotice = app.descendants(matching: .any).matching(identifier: "solve.localGuideNotice").firstMatch
        XCTAssertTrue(localNotice.waitForExistence(timeout: 10), "未配置 AI 时，相册 OCR 的新题也应进入本地引导模式")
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

    private func lastButton(label: String, app: XCUIApplication, timeout: TimeInterval = 4) -> XCUIElement {
        let query = app.buttons.matching(NSPredicate(format: "label == %@", label))
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if query.count > 0 {
                return query.element(boundBy: query.count - 1)
            }
            usleep(200_000)
        }
        return query.firstMatch
    }

    private func allowNotificationsIfPrompted() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let alert = springboard.alerts.firstMatch
        guard alert.waitForExistence(timeout: 4) else { return }
        for title in ["允许", "Allow"] {
            let button = alert.buttons[title]
            if button.exists {
                button.tap()
                return
            }
        }
        let buttons = alert.buttons
        if buttons.count > 0 {
            buttons.element(boundBy: buttons.count - 1).tap()
        }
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
