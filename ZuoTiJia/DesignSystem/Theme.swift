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

/// “清新 + 一点高级感”的设计 Token：深松石绿主色、暖白画布、晨光橙点缀。
enum AppTheme {
    static let canvas = Color(light: 0xF4F7F2, dark: 0x0A1513)
    static let card = Color(light: 0xFFFFFF, dark: 0x13231F)
    static let cardRaised = Color(light: 0xFFFFFF, dark: 0x1B302B)
    static let ink = Color(light: 0x142A26, dark: 0xF1F7F4)
    static let inkSecondary = Color(light: 0x4F645E, dark: 0xA8BCB6)
    static let inkTertiary = Color(light: 0x5E726C, dark: 0x93A8A2)

    static let brand = Color(light: 0x0E7C64, dark: 0x55D6B3)
    /// 小字号品牌色文本：比品牌主色更深/更亮，给足对比度余量。
    static let brandInk = Color(light: 0x0A5A4A, dark: 0x7FE6CC)
    static let brandFill = Color(light: 0x0E7C64, dark: 0x59D9B6)
    static let onBrand = Color(light: 0xFFFFFF, dark: 0x06231C)
    static let brandSoft = Color(light: 0xE2F3EC, dark: 0x163A31)
    static let brandSoftStrong = Color(light: 0xCDEBDF, dark: 0x1F4C40)
    static let brandDeep = Color(light: 0x0A5A4A, dark: 0x0F3A31)

    static let sky = Color(light: 0x2B6FC4, dark: 0x7AB8FF)
    static let skySoft = Color(light: 0xE7F1FC, dark: 0x132B45)
    static let sun = Color(light: 0xE8952B, dark: 0xFFC266)
    static let sunInk = Color(light: 0x8A4F00, dark: 0xFFD58F)
    static let sunSoft = Color(light: 0xFFF1DC, dark: 0x3B2B12)
    static let coral = Color(light: 0xB84A3E, dark: 0xFF9A8D)
    static let coralInk = Color(light: 0x8C2F25, dark: 0xFFB1A6)
    static let coralSoft = Color(light: 0xFDECE8, dark: 0x3A1D19)

    static let stroke = Color(light: 0xE3EAE4, dark: 0x263B35)
    static let strokeStrong = Color(light: 0xD3DED7, dark: 0x334C45)
    static let divider = Color(light: 0xEDF2EE, dark: 0x22362F)

    static let heroStart = Color(light: 0x0A4D42, dark: 0x0C382F)
    static let heroMid = Color(light: 0x0C6052, dark: 0x105043)
    static let heroEnd = Color(light: 0x0E6A59, dark: 0x156050)
    static let onHero = Color.white
    static let heroButtonText = Color(light: 0x0A4A3F, dark: 0x0A3028)
    static let heroButtonFill = Color.white

    static let shadow = Color(light: 0x0B2A23, dark: 0x000000)
    static let scrim = Color(light: 0x0B1F1B, dark: 0x000000)

    static let heroGradient = LinearGradient(
        colors: [heroStart, heroMid, heroEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let brandGradient = LinearGradient(
        colors: [brand, Color(light: 0x2DB79A, dark: 0x8CEBD2)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let horizontalPadding: CGFloat = 20
    static let cardRadius: CGFloat = 26
}

extension Font {
    static func app(_ style: Font.TextStyle, weight: Font.Weight = .regular, design: Font.Design = .rounded) -> Font {
        .system(style, design: design, weight: weight)
    }

    static func appNumber(_ size: CGFloat, relativeTo style: Font.TextStyle = .title, weight: Font.Weight = .heavy) -> Font {
        .system(size: size, weight: weight, design: .rounded).width(.standard)
    }
}

extension Subject {
    /// 学科主题色：用于图标、图表和浅色底，不直接作为小字正文颜色。
    var tint: Color {
        switch self {
        case .math: Color(light: 0x2B6FC4, dark: 0x82B4FF)
        case .chinese: Color(light: 0xB4542F, dark: 0xFFA588)
        case .english: Color(light: 0x6A4BC0, dark: 0xBB9CFF)
        case .physics: Color(light: 0x0E7C64, dark: 0x55D6B3)
        case .chemistry: Color(light: 0xA55F0A, dark: 0xF3B55B)
        case .biology: Color(light: 0x4C7A1F, dark: 0x9AD06A)
        case .history: Color(light: 0x855634, dark: 0xD4A57C)
        case .geography: Color(light: 0x1B7696, dark: 0x6DC8E8)
        case .politics: Color(light: 0x9C3F59, dark: 0xEE8BA7)
        case .science: Color(light: 0x45689F, dark: 0x9DB8EE)
        }
    }

    var softTint: Color {
        switch self {
        case .math: Color(light: 0xE7F1FC, dark: 0x132B45)
        case .chinese: Color(light: 0xFBEDE6, dark: 0x3B2118)
        case .english: Color(light: 0xEFEAFB, dark: 0x261F45)
        case .physics: Color(light: 0xE2F3EC, dark: 0x163A31)
        case .chemistry: Color(light: 0xFCF1DF, dark: 0x3B2B12)
        case .biology: Color(light: 0xEEF6E4, dark: 0x1E3314)
        case .history: Color(light: 0xF5EEE7, dark: 0x35271C)
        case .geography: Color(light: 0xE6F4F8, dark: 0x122F3B)
        case .politics: Color(light: 0xFAEAF0, dark: 0x3A1C28)
        case .science: Color(light: 0xEAF0F8, dark: 0x1A2840)
        }
    }
}

extension ErrorType {
    var tint: Color {
        switch self {
        case .concept: Color(light: 0x2B6FC4, dark: 0x82B4FF)
        case .method: Color(light: 0x6A4BC0, dark: 0xBB9CFF)
        case .calculation: Color(light: 0xB56A0A, dark: 0xF3B55B)
        case .reading: Color(light: 0x0B7C74, dark: 0x62D9CF)
        case .steps: Color(light: 0x4A6FA5, dark: 0x9DB8EE)
        case .memory: Color(light: 0xB84A70, dark: 0xF08FB0)
        }
    }

    var softTint: Color {
        switch self {
        case .concept: Color(light: 0xE7F1FC, dark: 0x132B45)
        case .method: Color(light: 0xEFEAFB, dark: 0x261F45)
        case .calculation: Color(light: 0xFCF1DF, dark: 0x3B2B12)
        case .reading: Color(light: 0xE1F4F2, dark: 0x123532)
        case .steps: Color(light: 0xEAF0F8, dark: 0x1A2840)
        case .memory: Color(light: 0xFBEAF0, dark: 0x3A1C2B)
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
