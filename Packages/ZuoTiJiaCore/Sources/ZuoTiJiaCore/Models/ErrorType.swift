import Foundation

/// 错因分类：描述“卡在哪”，而不是给孩子贴标签。
public enum ErrorType: String, Codable, CaseIterable, Identifiable, Sendable, Hashable {
    case concept
    case method
    case calculation
    case reading
    case steps
    case memory

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .concept: "概念不清"
        case .method: "方法不会"
        case .calculation: "计算失误"
        case .reading: "审题遗漏"
        case .steps: "步骤不完整"
        case .memory: "记忆模糊"
        }
    }

    public var summary: String {
        switch self {
        case .concept: "对定义、公式或规律理解不牢"
        case .method: "不知道用哪种方法或从哪一步下手"
        case .calculation: "思路对了，但运算过程出了偏差"
        case .reading: "漏看了条件、单位或问题要求"
        case .steps: "会做，但过程跳步或表达不完整"
        case .memory: "知识点见过，但关键时刻想不起来"
        }
    }

    public var suggestion: String {
        switch self {
        case .concept: "回到课本，把概念用自己的话讲一遍，再配一道基础题。"
        case .method: "先看例题的解题框架，合上答案，照着框架重做一次。"
        case .calculation: "放慢速度，把每一步写在纸上，做完用逆运算检查。"
        case .reading: "读题时圈出已知条件、单位和所求，再开始列式。"
        case .steps: "对照标准步骤，把缺失的那一步补出来，而不是只改答案。"
        case .memory: "用间隔复习把知识“捞”回来，第二天和第三天各回顾一次。"
        }
    }

    public var symbolName: String {
        switch self {
        case .concept: "lightbulb.fill"
        case .method: "puzzlepiece.extension.fill"
        case .calculation: "plus.forwardslash.minus"
        case .reading: "eye.fill"
        case .steps: "list.number"
        case .memory: "brain.head.profile"
        }
    }

    /// 容错解析：远端 AI 偶尔会返回中文、连字符或近义词。
    public static func parse(_ raw: String?) -> ErrorType? {
        guard let raw else { return nil }
        let value = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "-", with: "_")
            .replacingOccurrences(of: " ", with: "_")
        switch value {
        case "concept", "conceptual", "concept_unclear", "概念不清", "概念混淆", "概念错误":
            return .concept
        case "method", "strategy", "method_error", "方法不会", "方法不当", "方法错误":
            return .method
        case "calculation", "computing", "calculation_error", "计算失误", "计算错误", "运算错误":
            return .calculation
        case "reading", "misread", "reading_error", "审题遗漏", "审题不清", "审题错误":
            return .reading
        case "steps", "procedure", "incomplete_steps", "步骤不完整", "跳步", "过程不完整":
            return .steps
        case "memory", "recall", "memory_error", "记忆模糊", "遗忘", "记忆错误":
            return .memory
        default:
            return nil
        }
    }
}
