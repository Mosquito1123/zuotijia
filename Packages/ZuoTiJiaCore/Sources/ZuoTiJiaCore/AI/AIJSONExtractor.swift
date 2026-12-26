import Foundation

public enum AIJSONExtractor {
    /// 去掉 Markdown 代码围栏，返回尽可能干净的模型输出。
    public static func stripFences(_ content: String) -> String {
        var text = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("```") {
            if let firstLineEnd = text.firstIndex(of: "\n") {
                text = String(text[text.index(after: firstLineEnd)...])
            } else {
                text = text.replacingOccurrences(of: "```", with: "")
            }
            if let fenceRange = text.range(of: "```", options: .backwards) {
                text = String(text[..<fenceRange.lowerBound])
            }
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 从可能带有前后说明文字的回答中截取第一个完整的 JSON 对象。
    public static func extractJSONObject(from content: String) -> Data? {
        let text = stripFences(content)
        guard let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}"), start < end else {
            return nil
        }
        return String(text[start...end]).data(using: .utf8)
    }

    public static func extractJSONArray(from content: String) -> Data? {
        let text = stripFences(content)
        guard let start = text.firstIndex(of: "["), let end = text.lastIndex(of: "]"), start < end else {
            return nil
        }
        return String(text[start...end]).data(using: .utf8)
    }
}
