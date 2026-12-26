import Foundation

/// 全科目录。内置示例题库优先覆盖小学高年级到初中，其他学段可通过 AI 老师继续扩展。
public enum Subject: String, Codable, CaseIterable, Identifiable, Sendable, Hashable {
    case math
    case chinese
    case english
    case physics
    case chemistry
    case biology
    case history
    case geography
    case politics
    case science

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .math: "数学"
        case .chinese: "语文"
        case .english: "英语"
        case .physics: "物理"
        case .chemistry: "化学"
        case .biology: "生物"
        case .history: "历史"
        case .geography: "地理"
        case .politics: "道德与法治"
        case .science: "科学"
        }
    }

    public var shortName: String {
        switch self {
        case .politics: "道法"
        default: displayName
        }
    }

    public var symbolName: String {
        switch self {
        case .math: "function"
        case .chinese: "text.book.closed.fill"
        case .english: "character.bubble.fill"
        case .physics: "atom"
        case .chemistry: "flask.fill"
        case .biology: "leaf.fill"
        case .history: "building.columns.fill"
        case .geography: "globe.asia.australia.fill"
        case .politics: "scale.3d"
        case .science: "scope"
        }
    }

    /// 引导页和默认练习顺序：先语数英，再理科与文科。
    public static let defaultSelection: [Subject] = [.math, .chinese, .english]

    public static let allSelection: [Subject] = allCases
}
