import SwiftUI
import UIKit
import ZuoTiJiaCore

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        let red = CGFloat((hex >> 16) & 0xFF) / 255.0
        let green = CGFloat((hex >> 8) & 0xFF) / 255.0
        let blue = CGFloat(hex & 0xFF) / 255.0
        self.init(red: red, green: green, blue: blue, alpha: alpha)
    }
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

/// “现代练习册”设计语言：纸白底、墨蓝黑字、钴蓝主色、朱红批改、荧光笔强调。
/// 所有颜色都成对提供浅色/深色值；正文组合对比度 ≥ 4.5:1。
enum AppTheme {
    // MARK: Surfaces & ink
    static let canvas = Color(light: 0xF5F3ED, dark: 0x11141B)
    static let card = Color(light: 0xFFFFFF, dark: 0x1B1F29)
    static let cardRaised = Color(light: 0xFCFBF7, dark: 0x222734)
    static let ink = Color(light: 0x162033, dark: 0xF1F0EA)
    static let inkSecondary = Color(light: 0x566074, dark: 0xB3BBC9)
    static let inkTertiary = Color(light: 0x636D7E, dark: 0x929BAA)
    static let onInk = Color(light: 0xFFFFFF, dark: 0x101522)
    static let inkFill = Color(light: 0x162033, dark: 0xF1F0EA)
    static let stroke = Color(light: 0xDCD8CE, dark: 0x303646)
    static let strokeStrong = Color(light: 0xC9C4B8, dark: 0x41495C)
    static let divider = Color(light: 0xE9E5DC, dark: 0x2A303E)

    // MARK: Brand & signals
    static let brand = Color(light: 0x2148C8, dark: 0x9BB2FF)
    static let brandInk = Color(light: 0x1A3AA6, dark: 0xA9BCFF)
    static let brandFill = Color(light: 0x2148C8, dark: 0x3A5FE0)
    static let onBrand = Color(white: 1.0)
    static let brandSoft = Color(light: 0xE9EEFF, dark: 0x1D294A)
    static let brandSoftStrong = Color(light: 0xD6DFFF, dark: 0x283760)
    static let brandDeep = Color(light: 0x162033, dark: 0x0D1428)

    static let sky = Color(light: 0x2C6392, dark: 0x8DC2F0)
    static let skySoft = Color(light: 0xE8F0F7, dark: 0x1A2A3B)
    static let sun = Color(light: 0xB47A10, dark: 0xEBC15A)
    static let sunInk = Color(light: 0x6F4E00, dark: 0xF0CE7A)
    static let sunSoft = Color(light: 0xFFF3D6, dark: 0x38311F)
    static let coral = Color(light: 0xC4472E, dark: 0xFF927A)
    static let coralInk = Color(light: 0x9C3420, dark: 0xFFB09E)
    static let coralSoft = Color(light: 0xFBECE7, dark: 0x39211C)
    static let success = Color(light: 0x2E7358, dark: 0x86D3B1)
    static let successSoft = Color(light: 0xE7F1EC, dark: 0x1B3129)

    /// 荧光笔黄：用于批注、重点答案、Hero 上的主按钮。
    static let highlighter = Color(light: 0xF4D45D, dark: 0xE6C257)
    static let highlighterSoft = Color(light: 0xFFF6D6, dark: 0x373220)
    static let highlighterInk = Color(light: 0x162033, dark: 0x162033)

    // MARK: Heroes (ink-blue study cover)
    static let heroStart = Color(light: 0x0F1A35, dark: 0x0C1427)
    static let heroMid = Color(light: 0x172A5C, dark: 0x13224A)
    static let heroEnd = Color(light: 0x1E3C84, dark: 0x1A3168)
    static let onHero = Color.white
    static let heroButtonFill = highlighter
    static let heroButtonText = highlighterInk

    static let shadow = Color(light: 0x101A2E, dark: 0x000000)
    static let scrim = Color(light: 0x101522, dark: 0x000000)

    /// 纸张上的淡横线与左侧朱红页边线（画在 AppBackground 里）。
    static let paperRule = Color(light: 0x162033, dark: 0xF1F0EA)
    static let marginLine = Color(light: 0xC4472E, dark: 0xFF927A)

    static let heroGradient = LinearGradient(
        colors: [heroStart, heroMid, heroEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let brandGradient = LinearGradient(
        colors: [brandFill, Color(light: 0x4C6FE6, dark: 0x6E8CFF)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let horizontalPadding: CGFloat = 20
    static let cardRadius: CGFloat = 18
}

extension Font {
    /// 正文与控件：系统无衬线（中文苹方 / 西文 SF），不再使用圆体。
    static func app(_ style: Font.TextStyle, weight: Font.Weight = .regular, design: Font.Design = .default) -> Font {
        .system(style, design: design, weight: weight)
    }

    /// 标题与题目：系统衬线（中文宋体 / 西文 New York），像一本排好版的练习册。
    static func display(_ style: Font.TextStyle, weight: Font.Weight = .bold) -> Font {
        .system(style, design: .serif, weight: weight)
    }

    /// 大数字：衬线 + 等宽数字，避免圆体“糖果感”。
    static func appNumber(_ size: CGFloat, relativeTo style: Font.TextStyle = .title, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .serif).monospacedDigit()
    }
}

extension Subject {
    /// 学科色收敛为“印刷墨色”：钴蓝、朱红、靛青、青绿、赭石、墨绿、棕、灰蓝、梅红、石板灰。
    var tint: Color {
        switch self {
        case .math: Color(light: 0x2148C8, dark: 0x9BB2FF)
        case .chinese: Color(light: 0xC4472E, dark: 0xFF927A)
        case .english: Color(light: 0x4A3FA5, dark: 0xB8ADFF)
        case .physics: Color(light: 0x0E6E82, dark: 0x7FD3E6)
        case .chemistry: Color(light: 0x8A5A00, dark: 0xE7BC68)
        case .biology: Color(light: 0x2E7358, dark: 0x86D3B1)
        case .history: Color(light: 0x7A4B2A, dark: 0xD7A985)
        case .geography: Color(light: 0x3A5F86, dark: 0x9FC3E8)
        case .politics: Color(light: 0x8A3F62, dark: 0xE5A0BE)
        case .science: Color(light: 0x4A5568, dark: 0xAAB7CC)
        }
    }

    var softTint: Color {
        switch self {
        case .math: Color(light: 0xE9EEFF, dark: 0x1D294A)
        case .chinese: Color(light: 0xFBECE7, dark: 0x39211C)
        case .english: Color(light: 0xEEECFA, dark: 0x272347)
        case .physics: Color(light: 0xE4F2F5, dark: 0x15313A)
        case .chemistry: Color(light: 0xF8F0DF, dark: 0x372F1E)
        case .biology: Color(light: 0xE7F1EC, dark: 0x1B3129)
        case .history: Color(light: 0xF4EDE7, dark: 0x33261D)
        case .geography: Color(light: 0xE9F0F7, dark: 0x1B2A3B)
        case .politics: Color(light: 0xF7EBF0, dark: 0x36202C)
        case .science: Color(light: 0xECEFF4, dark: 0x252C38)
        }
    }
}

extension ErrorType {
    var tint: Color {
        switch self {
        case .concept: Color(light: 0x2148C8, dark: 0x9BB2FF)
        case .method: Color(light: 0x5B3FB0, dark: 0xC0AEFF)
        case .calculation: Color(light: 0x9A6200, dark: 0xE7BC68)
        case .reading: Color(light: 0x0E6E82, dark: 0x7FD3E6)
        case .steps: Color(light: 0x3A5F86, dark: 0x9FC3E8)
        case .memory: Color(light: 0xB03E63, dark: 0xF0A0BC)
        }
    }

    var softTint: Color {
        switch self {
        case .concept: Color(light: 0xE9EEFF, dark: 0x1D294A)
        case .method: Color(light: 0xEFECFA, dark: 0x282247)
        case .calculation: Color(light: 0xFFF3D6, dark: 0x38311F)
        case .reading: Color(light: 0xE4F2F5, dark: 0x15313A)
        case .steps: Color(light: 0xE9F0F7, dark: 0x1B2A3B)
        case .memory: Color(light: 0xFBEBF1, dark: 0x38202C)
        }
    }
}

enum AppFormat {
    static let locale = Locale(identifier: "zh_CN")

    private static let monthDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "M月d日"
        return formatter
    }()

    private static let shortDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "M月d日 EEE"
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    static func greeting(now: Date = .now, calendar: Calendar = .current) -> String {
        let hour = calendar.component(.hour, from: now)
        switch hour {
        case 5..<12: return "早上好"
        case 12..<18: return "下午好"
        default: return "晚上好"
        }
    }

    static func shortDate(_ date: Date) -> String {
        shortDateFormatter.string(from: date)
    }

    static func monthDay(_ date: Date) -> String {
        monthDayFormatter.string(from: date)
    }

    static func time(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }

    static func dateRange(_ start: Date, _ end: Date) -> String {
        "\(monthDay(start)) – \(monthDay(end))"
    }

    static func weekdayShort(_ date: Date, calendar: Calendar = .current) -> String {
        let names = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
        let index = calendar.component(.weekday, from: date) - 1
        return names[min(max(index, 0), 6)]
    }

    static func dueLabel(_ nextReviewAt: Date?, now: Date = .now, calendar: Calendar = .current) -> String {
        guard let nextReviewAt else { return "暂无安排" }
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: now),
            to: calendar.startOfDay(for: nextReviewAt)
        ).day ?? 0
        if days <= 0 { return "今天复习" }
        if days == 1 { return "明天复习" }
        return "\(days) 天后复习"
    }

    static func percent(_ value: Double) -> String {
        "\(Int((value * 100).rounded()))%"
    }

    static func duration(_ seconds: Double) -> String {
        let total = max(1, Int(seconds.rounded()))
        if total < 60 { return "\(total) 秒" }
        let minutes = total / 60
        let remainder = total % 60
        return remainder == 0 ? "\(minutes) 分钟" : "\(minutes) 分 \(remainder) 秒"
    }

    static func minutes(_ value: Int) -> String {
        value >= 60 ? "\(value / 60) 小时 \(value % 60) 分钟" : "\(value) 分钟"
    }

    static func gradeLabel(_ grade: Int) -> String {
        ProfileSnapshot(grade: grade).gradeName
    }
}
