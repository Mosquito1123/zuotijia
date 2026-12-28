import XCTest

/// End-to-end AI tests.
/// - `testMockLLMEndToEndFlow` runs against `scripts/mock_llm_server.py`, exercising the real
///   URLSession -> OpenAICompatibleClient -> UI path without needing a paid key.
/// - `testLiveDeepSeekEndToEnd` runs the same path against api.deepseek.com when
///   `DEEPSEEK_API_KEY` is present in the environment (skipped otherwise).
final class LiveAITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    func testMockLLMEndToEndFlow() throws {
        let baseURL = ProcessInfo.processInfo.environment["UITEST_MOCK_AI_BASE_URL"] ?? "http://localhost:8765/v1"
        guard mockServerIsAvailable(baseURL: baseURL) else {
            throw XCTSkip("Mock LLM server is not running at \(baseURL); start scripts/mock_llm_server.py to run this test.")
        }

        let app = XCUIApplication()
        app.launchArguments = ["-uitest-reset", "-skip-onboarding"]
        app.launchEnvironment["UITEST_AI_BASE_URL"] = baseURL
        app.launchEnvironment["UITEST_AI_MODEL"] = "mock-tutor"
        app.launch()
        dismissSystemAlerts()
        runTutorAIFlow(app: app, variantAnswer: "17", aiTimeout: 15)
    }

    func testLiveDeepSeekEndToEnd() throws {
        guard let key = loadDeepSeekKey() else {
            throw XCTSkip("No DeepSeek key found; put it in .secrets/deepseek.key (gitignored) or set DEEPSEEK_API_KEY in the test environment.")
        }

        let app = XCUIApplication()
        app.launchArguments = ["-uitest-reset", "-skip-onboarding"]
        app.launchEnvironment["DEEPSEEK_API_KEY"] = key
        if let base = ProcessInfo.processInfo.environment["DEEPSEEK_BASE_URL"], !base.isEmpty {
            app.launchEnvironment["DEEPSEEK_BASE_URL"] = base
        }
        if let model = ProcessInfo.processInfo.environment["DEEPSEEK_MODEL"], !model.isEmpty {
            app.launchEnvironment["DEEPSEEK_MODEL"] = model
        }
        app.launch()
        dismissSystemAlerts()
        runTutorAIFlow(app: app, variantAnswer: nil, aiTimeout: 45)
    }

    // MARK: - Shared AI flow

    private func runTutorAIFlow(app: XCUIApplication, variantAnswer: String?, aiTimeout: TimeInterval) {
        selectTab("答疑", app: app)
        tap(id: "tutor.entry", app: app, maxSwipes: 4)
        XCTAssertTrue(app.buttons["tutor.type"].waitForExistence(timeout: 8))
        tap(id: "tutor.type", app: app, maxSwipes: 6)

        let editor = app.textViews["confirm.textEditor"].firstMatch
        XCTAssertTrue(editor.waitForExistence(timeout: 6))
        editor.tap()
        editor.typeText("What is 7 + 8? Answer with the number.")

        let start = app.buttons["confirm.start"].firstMatch
        for _ in 0..<6 where !(start.exists && start.isHittable) {
            app.swipeUp()
        }
        tap(id: "confirm.start", app: app, maxSwipes: 6)

        let answerField = app.textFields["solve.answerField"].firstMatch
        XCTAssertTrue(answerField.waitForExistence(timeout: aiTimeout), "AI 老师应在 \(Int(aiTimeout)) 秒内完成读题并进入答题页")
        answerField.tap()
        answerField.typeText("14")
        dismissKeyboard(app: app)
        tap(id: "solve.submit", app: app, maxSwipes: 8)

        XCTAssertTrue(app.buttons["attribution.confirm"].waitForExistence(timeout: aiTimeout), "答错后应进入错因归因")
        let suggestion = app.descendants(matching: .any).matching(identifier: "attribution.suggestion").firstMatch
        XCTAssertTrue(suggestion.exists, "应展示错因归因建议")
        tap(id: "attribution.confirm", app: app, maxSwipes: 10)

        let status = app.descendants(matching: .any).matching(identifier: "solve.statusMessage").firstMatch
        XCTAssertTrue(status.waitForExistence(timeout: 8))
        XCTAssertTrue(status.label.contains("已收进错题本"), "答错后应自动收录错题，实际：\(status.label)")

        // AI 追问：打开对话，点击第一个推荐问题，等待真实 AI 回复。
        tap(id: "solve.chat", app: app, maxSwipes: 12)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "chat.greeting").firstMatch.waitForExistence(timeout: 8), "应打开 AI 老师对话")
        tap(id: "chat.chip.0", app: app, maxSwipes: 2)
        let assistant = app.descendants(matching: .any).matching(identifier: "chat.assistantMessage").firstMatch
        XCTAssertTrue(assistant.waitForExistence(timeout: aiTimeout), "AI 老师应在 \(Int(aiTimeout)) 秒内回复追问")
        XCTAssertFalse(assistant.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        app.buttons["chat.close"].firstMatch.tap()

        // 同类变式：AI 生成新题后会从解析页切回答题状态（解析页没有答题输入框）。
        tap(id: "solve.variant", app: app, maxSwipes: 14)
        let variantField = app.textFields["solve.answerField"].firstMatch
        XCTAssertTrue(variantField.waitForExistence(timeout: aiTimeout + 5), "AI 老师应生成同类变式并切换到新题答题页")

        if let variantAnswer {
            // 仅当答案已知（本地 mock）时把 AI 变式题做完，验证答对与结束流程。
            variantField.tap()
            variantField.typeText(variantAnswer)
            dismissKeyboard(app: app)
            tap(id: "solve.submit", app: app, maxSwipes: 8)
            let variantStatus = app.descendants(matching: .any).matching(identifier: "solve.statusMessage").firstMatch
            XCTAssertTrue(variantStatus.waitForExistence(timeout: 8))
            XCTAssertTrue(variantStatus.label.contains("答对了"), "AI 同类题答对后应进入解析，实际：\(variantStatus.label)")
            tap(id: "solve.finish", app: app, maxSwipes: 14)
            XCTAssertTrue(app.buttons["tutor.entry"].waitForExistence(timeout: 8), "完成同类题后应回到答疑首页")
        } else {
            // 真实 LLM 生成的变式答案未知：验证已切到新题并回到答题状态即可。
            sleep(1)
            tap(id: "solve.close", app: app, maxSwipes: 4)
            XCTAssertTrue(app.buttons["tutor.entry"].waitForExistence(timeout: 8), "关闭 AI 变式后应回到答疑首页")
        }
    }

    func testMockAIDirectSolveSkipsAnsweringAndShowsVerifiedSolution() throws {
        let baseURL = ProcessInfo.processInfo.environment["UITEST_MOCK_AI_BASE_URL"] ?? "http://localhost:8765/v1"
        guard mockServerIsAvailable(baseURL: baseURL) else {
            throw XCTSkip("Mock LLM server is not running at \(baseURL); start scripts/mock_llm_server.py to run this test.")
        }

        let app = XCUIApplication()
        app.launchArguments = ["-uitest-reset", "-skip-onboarding"]
        app.launchEnvironment["UITEST_AI_BASE_URL"] = baseURL
        app.launchEnvironment["UITEST_AI_MODEL"] = "mock-tutor"
        app.launch()
        dismissSystemAlerts()

        selectTab("答疑", app: app)
        tap(id: "tutor.entry", app: app, maxSwipes: 4)
        XCTAssertTrue(app.buttons["tutor.type"].waitForExistence(timeout: 8))
        tap(id: "tutor.type", app: app, maxSwipes: 6)

        let editor = app.textViews["confirm.textEditor"].firstMatch
        XCTAssertTrue(editor.waitForExistence(timeout: 6))
        editor.tap()
        editor.typeText("What is 7 + 8? Answer with the number.")
        tap(id: "confirm.directToggle", app: app, maxSwipes: 6)
        tap(id: "confirm.start", app: app, maxSwipes: 6)

        let status = app.descendants(matching: .any).matching(identifier: "solve.statusMessage").firstMatch
        XCTAssertTrue(status.waitForExistence(timeout: 15), "AI 搜题应跳过作答，直接进入分步解析")
        XCTAssertTrue(status.label.contains("独立验算"), "解析页应显示独立验算结果，实际：\(status.label)")
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "solve.solutionSummary").firstMatch.exists)
        let reference = app.descendants(matching: .any).matching(identifier: "solve.referenceAnswer").firstMatch
        XCTAssertTrue(reference.exists)
        XCTAssertTrue(reference.label.contains("15"), "应显示参考答案 15，实际：\(reference.label)")
        XCTAssertFalse(app.textFields["solve.answerField"].firstMatch.exists, "直接搜题模式不应要求先作答")
        XCTAssertTrue(app.buttons["solve.variant"].firstMatch.exists, "解析页应提供同类题入口")
        tap(id: "solve.finish", app: app, maxSwipes: 14)
        XCTAssertTrue(app.buttons["tutor.entry"].waitForExistence(timeout: 8), "完成解析后应回到拍照搜题首页")
    }

    // MARK: - Helpers

    /// 优先读取测试进程环境变量；否则读取仓库根目录下被 .gitignore 忽略的 .secrets/deepseek.key。
    /// 这样真实 Key 不会出现在命令行历史、仓库或构建产物中，也不要求它被提交。
    private func loadDeepSeekKey() -> String? {
        if let value = ProcessInfo.processInfo.environment["DEEPSEEK_API_KEY"]?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty {
            return value
        }
        let repoRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for relativePath in [".secrets/deepseek.key", ".artifacts/deepseek.key"] {
            let url = repoRoot.appendingPathComponent(relativePath)
            if let raw = try? String(contentsOf: url, encoding: .utf8) {
                let key = raw.split(whereSeparator: \.isNewline).first.map(String.init)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if !key.isEmpty { return key }
            }
        }
        return nil
    }

    private func mockServerIsAvailable(baseURL: String) -> Bool {
        guard let url = URL(string: baseURL), let scheme = url.scheme, let host = url.host else { return false }
        var components = URLComponents()
        components.scheme = scheme
        components.host = host
        components.port = url.port
        components.path = "/health"
        guard let healthURL = components.url else { return false }
        var request = URLRequest(url: healthURL)
        request.timeoutInterval = 2
        let semaphore = DispatchSemaphore(value: 0)
        var healthy = false
        URLSession.shared.dataTask(with: request) { _, response, _ in
            healthy = (response as? HTTPURLResponse)?.statusCode == 200
            semaphore.signal()
        }.resume()
        _ = semaphore.wait(timeout: .now() + 3)
        return healthy
    }

    private func dismissSystemAlerts() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let alert = springboard.alerts.firstMatch
        guard alert.waitForExistence(timeout: 1.2) else { return }
        for title in ["以后", "Not Now", "稍后"] where alert.buttons[title].exists {
            alert.buttons[title].tap()
            return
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
            if attempt < maxSwipes { app.swipeUp() }
        }
        XCTFail("无法点击元素 \(id)。exists=\(any.exists) hittable=\(any.isHittable)", file: file, line: line)
    }

    private func dismissKeyboard(app: XCUIApplication) {
        let done = app.buttons["solve.keyboardDone"].firstMatch
        if done.waitForExistence(timeout: 1.5) {
            done.tap()
        }
    }
}
