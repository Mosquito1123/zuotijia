import Foundation
import ZuoTiJiaCore

extension AppStore {
    /// 生成一组跨越 7 天的演示学习记录，用于快速体验完整闭环与截图。
    /// 会清空当前学习记录（保留年级、目标等档案），不会修改 AI 配置。
    func loadDemoData(now: Date = .now, calendar: Calendar = .current) {
        clearLearningData()

        let library = self.library
        let base = calendar.startOfDay(for: now)
        func day(_ daysAgo: Int, _ hour: Int, _ minute: Int = 0) -> Date {
            let target = calendar.date(byAdding: .day, value: -daysAgo, to: base) ?? base
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: target) ?? target
        }
        func today(minutesAgo: Int) -> Date {
            now.addingTimeInterval(-Double(minutesAgo) * 60)
        }
        func question(_ id: String) -> Question? {
            library.question(id: id)
        }

        func attempt(
            _ id: String,
            correct: Bool,
            duration: Double,
            at date: Date,
            source: AttemptSource,
            errorType: ErrorType? = nil,
            isReview: Bool = false
        ) {
            guard let question = question(id) else { return }
            _ = recordAttempt(
                question: question,
                isCorrect: correct,
                errorType: correct ? nil : errorType,
                durationSeconds: duration,
                source: source,
                isReview: isReview,
                now: date
            )
        }

        func mistake(_ id: String, errorType: ErrorType, note: String, at date: Date) {
            guard let question = question(id) else { return }
            _ = recordMistake(question: question, errorType: errorType, note: note, now: date, calendar: calendar)
        }

        func reviewCorrect(_ id: String, duration: Double, at date: Date) {
            attempt(id, correct: true, duration: duration, at: date, source: .review, isReview: true)
            _ = applyCorrectIfTracked(questionID: id, now: date, calendar: calendar)
        }

        // 6 天前：建立最初的错题
        attempt("math-fraction-add", correct: false, duration: 120, at: day(6, 16, 30), source: .tutor, errorType: .concept)
        mistake("math-fraction-add", errorType: .concept, note: "通分后只把分子相加，分母保持不变。", at: day(6, 16, 30))
        attempt("chemistry-reaction", correct: false, duration: 160, at: day(6, 16, 36), source: .tutor, errorType: .concept)
        mistake("chemistry-reaction", errorType: .concept, note: "化学变化中分子种类一定改变，原子种类不变。", at: day(6, 16, 36))

        // 5 天前：第一次复习
        reviewCorrect("math-fraction-add", duration: 80, at: day(5, 18, 10))
        reviewCorrect("chemistry-reaction", duration: 90, at: day(5, 18, 12))
        attempt("english-present-simple", correct: true, duration: 100, at: day(5, 18, 15), source: .practice)

        // 4 天前：新的错题与练习
        attempt("math-linear-equation", correct: false, duration: 150, at: day(4, 17, 0), source: .practice, errorType: .method)
        mistake("math-linear-equation", errorType: .method, note: "得到 2x = 12 后忘记两边同时除以 2。", at: day(4, 17, 0))
        attempt("chinese-idiom", correct: true, duration: 90, at: day(4, 17, 5), source: .practice)

        // 3 天前：连续复习与巩固
        reviewCorrect("math-linear-equation", duration: 100, at: day(3, 17, 10))
        reviewCorrect("chemistry-reaction", duration: 85, at: day(3, 17, 12))
        reviewCorrect("math-fraction-add", duration: 95, at: day(3, 17, 15))
        attempt("math-pythagorean", correct: true, duration: 130, at: day(3, 17, 20), source: .practice)

        // 2 天前：文言文与物理错题
        attempt("chinese-poem", correct: false, duration: 110, at: day(2, 17, 30), source: .tutor, errorType: .memory)
        mistake("chinese-poem", errorType: .memory, note: "把“自缘身在最高层”写成了“只缘”。", at: day(2, 17, 30))
        attempt("physics-speed", correct: false, duration: 140, at: day(2, 17, 36), source: .tutor, errorType: .calculation)
        mistake("physics-speed", errorType: .calculation, note: "求平均速度应该用路程除以时间。", at: day(2, 17, 36))

        // 1 天前：复习 + 今天的到期错题
        reviewCorrect("math-linear-equation", duration: 95, at: day(1, 18, 0))
        reviewCorrect("chinese-poem", duration: 100, at: day(1, 18, 4))
        reviewCorrect("physics-speed", duration: 90, at: day(1, 18, 8))
        attempt("english-fill-blank", correct: false, duration: 130, at: day(1, 18, 12), source: .practice, errorType: .memory)
        mistake("english-fill-blank", errorType: .memory, note: "have 后面要接过去分词 finished。", at: day(1, 18, 12))
        attempt("math-discount", correct: false, duration: 150, at: day(1, 18, 16), source: .practice, errorType: .reading)
        mistake("math-discount", errorType: .reading, note: "七五折是按原价的 75% 付款，不是便宜 75%。", at: day(1, 18, 16))
        attempt("geography-yangtze", correct: true, duration: 70, at: day(1, 18, 20), source: .practice)

        // 今天：把分数加法练到“已掌握”，并做几道新题
        reviewCorrect("math-fraction-add", duration: 120, at: today(minutesAgo: 52))
        attempt("chinese-poem", correct: true, duration: 150, at: today(minutesAgo: 42), source: .review, isReview: true)
        _ = applyCorrectIfTracked(questionID: "chinese-poem", now: today(minutesAgo: 42), calendar: calendar)
        attempt("math-triangle-area", correct: true, duration: 110, at: today(minutesAgo: 31), source: .practice)
        attempt("biology-photosynthesis", correct: true, duration: 100, at: today(minutesAgo: 22), source: .practice)

        // 今日作业清单
        addTask(title: "整理数学错题 3 道", subject: .math, now: now.addingTimeInterval(-3 * 3600))
        if let mathTask = tasks.first(where: { $0.title == "整理数学错题 3 道" }) {
            toggleTask(id: mathTask.id, now: now.addingTimeInterval(-1800))
        }
        addTask(title: "背诵《登飞来峰》", subject: .chinese, now: now.addingTimeInterval(-2 * 3600))
        addTask(title: "英语单词 Unit 3", subject: .english, now: now.addingTimeInterval(-1 * 3600))
    }
}
