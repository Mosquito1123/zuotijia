import Foundation
import Observation
import ZuoTiJiaCore

/// AI 配置：非敏感字段进 UserDefaults，API Key 只进 Keychain。UI 测试和预览使用易失模式，不触碰真实配置。
@MainActor
@Observable
final class AISettings {
    var provider: AIConfiguration.Provider {
        didSet { persist() }
    }
    var baseURLString: String {
        didSet { persist() }
    }
    var model: String {
        didSet { persist() }
    }
    var apiKey: String {
        didSet {
            guard !isVolatile else { return }
            keychain.write(apiKey)
        }
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let keychain: KeychainStore
    @ObservationIgnored private let isVolatile: Bool

    private enum Keys {
        static let provider = "ai.provider"
        static let baseURL = "ai.baseURL"
        static let model = "ai.model"
    }

    init(userDefaults: UserDefaults = .standard, keychain: KeychainStore = KeychainStore(), isVolatile: Bool = false) {
        self.defaults = userDefaults
        self.keychain = keychain
        self.isVolatile = isVolatile
        if isVolatile {
            self.provider = .deepseek
            self.baseURLString = AIConfiguration.deepSeekBaseURL.absoluteString
            self.model = AIConfiguration.deepSeekModel
            self.apiKey = ""
        } else {
            self.provider = userDefaults.string(forKey: Keys.provider)
                .flatMap(AIConfiguration.Provider.init(rawValue:)) ?? .deepseek
            self.baseURLString = userDefaults.string(forKey: Keys.baseURL) ?? AIConfiguration.deepSeekBaseURL.absoluteString
            self.model = userDefaults.string(forKey: Keys.model) ?? AIConfiguration.deepSeekModel
            self.apiKey = keychain.read()
        }
    }

    private func persist() {
        guard !isVolatile else { return }
        defaults.set(provider.rawValue, forKey: Keys.provider)
        defaults.set(baseURLString, forKey: Keys.baseURL)
        defaults.set(model, forKey: Keys.model)
    }

    /// 当前真正可用的配置；不完整或地址不安全时为 nil，自动使用本地引导。
    var activeConfiguration: AIConfiguration? {
        let trimmedURL = baseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmedURL) else { return nil }
        let configuration = AIConfiguration(
            provider: provider,
            baseURL: url,
            model: model.trimmingCharacters(in: .whitespacesAndNewlines),
            apiKey: apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        return configuration.isUsable ? configuration : nil
    }

    var isConfigured: Bool { activeConfiguration != nil }

    var modeDescription: String {
        guard let configuration = activeConfiguration else { return "本地引导模式" }
        return "\(configuration.teacherName)已连接"
    }

    var statusDetail: String {
        guard let configuration = activeConfiguration else {
            return "离线可用：内置题库 + 思考脚手架。连接 AI 后可以讲解任意题目。"
        }
        return "正在使用 \(configuration.model) · \(configuration.baseURL.host ?? "自定义接口")"
    }

    var maskedKey: String {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "未填写" }
        if trimmed.count <= 8 { return "••••••••" }
        return "\(trimmed.prefix(3))••••••\(trimmed.suffix(4))"
    }

    func apply(provider: AIConfiguration.Provider, baseURLString: String, model: String, apiKey: String) {
        self.provider = provider
        self.baseURLString = baseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        self.model = model.trimmingCharacters(in: .whitespacesAndNewlines)
        self.apiKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        persist()
    }

    func clear() {
        provider = .deepseek
        baseURLString = AIConfiguration.deepSeekBaseURL.absoluteString
        model = AIConfiguration.deepSeekModel
        apiKey = ""
        persist()
    }
}
