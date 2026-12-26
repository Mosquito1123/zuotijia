import SwiftUI
import ZuoTiJiaCore

struct AIConfigurationView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    @State private var provider: AIConfiguration.Provider = .deepseek
    @State private var baseURLString = AIConfiguration.deepSeekBaseURL.absoluteString
    @State private var model = AIConfiguration.deepSeekModel
    @State private var apiKey = ""
    @State private var didLoad = false

    @State private var isTesting = false
    @State private var feedbackText: String?
    @State private var feedbackIsError = false
    @State private var showClearConfirm = false

    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case baseURL
        case model
        case key
    }

    private var trimmedBaseURL: String {
        baseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedModel: String {
        model.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedKey: String {
        apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var draftConfiguration: AIConfiguration? {
        guard let url = URL(string: trimmedBaseURL) else { return nil }
        let configuration = AIConfiguration(provider: provider, baseURL: url, model: trimmedModel, apiKey: trimmedKey)
        return configuration.isUsable ? configuration : nil
    }

    private var validationHint: String? {
        if let configuration = draftConfiguration, configuration.isUsable { return nil }
        if provider == .deepseek && trimmedKey.isEmpty {
            return "填写 DeepSeek API Key 后即可保存。"
        }
        guard let url = URL(string: trimmedBaseURL), let scheme = url.scheme?.lowercased(), url.host != nil else {
            return "请填写有效的接口地址，例如 https://api.deepseek.com。"
        }
        let isLocal = ["localhost", "127.0.0.1", "::1"].contains(url.host?.lowercased() ?? "")
        if !(scheme == "https" || (scheme == "http" && isLocal)) {
            return "接口地址需要以 https:// 开头（本机调试可用 localhost）。"
        }
        if trimmedModel.isEmpty {
            return "填写模型名称后即可保存。"
        }
        return "请检查接口地址、模型名称和 API Key。"
    }

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: 0) {
                TopBar(
                    title: "AI 老师",
                    subtitle: "可选配置 · 不配置也能离线使用",
                    leadingIcon: "chevron.left",
                    leadingLabel: "返回",
                    onLeading: { dismiss() }
                )
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        statusCard
                        providerSection
                        fieldsCard
                        if let feedbackText {
                            InlineNotice(
                                text: feedbackText,
                                icon: feedbackIsError ? "exclamationmark.triangle.fill" : "checkmark.seal.fill",
                                tone: feedbackIsError ? .danger : .positive
                            )
                            .accessibilityIdentifier("ai.feedback")
                        }
                        actionButtons
                        securityCard
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 4)
                    .padding(.bottom, 34)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .onAppear(perform: load)
        .onChange(of: baseURLString) { _, _ in clearFeedback() }
        .onChange(of: model) { _, _ in clearFeedback() }
        .onChange(of: apiKey) { _, _ in clearFeedback() }
        .confirmationDialog("断开 AI 老师？", isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("断开并清除密钥", role: .destructive) { clearAI() }
            Button("取消", role: .cancel) {}
        } message: {
            Text("会清除保存在本机钥匙串中的 API Key，并恢复为默认的本地引导模式。已生成的学习记录不会受影响。")
        }
    }

    // MARK: - Status

    private var statusCard: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(app.isAIConnected ? AppTheme.brandFill : AppTheme.card)
                    .frame(width: 46, height: 46)
                Image(systemName: app.isAIConnected ? "sparkles" : "iphone")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(app.isAIConnected ? AppTheme.onBrand : AppTheme.sunInk)
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text("当前状态")
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.inkSecondary)
                    Spacer(minLength: 4)
                    if app.isAIConnected {
                        Pill(text: "已启用", icon: "checkmark.seal.fill", foreground: AppTheme.ink, background: AppTheme.card, fontSize: .caption2)
                    } else {
                        Pill(text: "离线可用", icon: "lock.fill", foreground: AppTheme.ink, background: AppTheme.card, fontSize: .caption2)
                    }
                }
                Text(app.isAIConnected ? app.aiModeLabel : "本地引导模式")
                    .font(.app(.title3, weight: .heavy))
                    .foregroundStyle(AppTheme.ink)
                    .accessibilityIdentifier("ai.currentStatus")
                Text(app.aiSettings.statusDetail)
                    .font(.app(.footnote))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .surfaceCard(padding: 18, radius: 24, fill: app.isAIConnected ? AppTheme.brandSoft : AppTheme.sunSoft)
    }

    // MARK: - Provider

    private var providerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("选择服务")
                .font(.app(.subheadline, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
            HStack(spacing: 10) {
                providerCard(
                    target: .deepseek,
                    icon: "sparkles",
                    title: "DeepSeek",
                    subtitle: "官方 API\n需要 API Key",
                    testID: "ai.provider.deepseek"
                )
                providerCard(
                    target: .custom,
                    icon: "link",
                    title: "自定义 / 代理",
                    subtitle: "OpenAI 兼容\nKey 可留空",
                    testID: "ai.provider.custom"
                )
            }
            Text("切换服务会清空已填写的 Key，需要重新填写；只有点「保存并启用」才会生效，避免把密钥误发给其他服务。")
                .font(.app(.caption))
                .foregroundStyle(AppTheme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func providerCard(target: AIConfiguration.Provider, icon: String, title: String, subtitle: String, testID: String) -> some View {
        let selected = provider == target
        return Button {
            selectProvider(target)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(selected ? AppTheme.brandFill : AppTheme.brandSoft)
                            .frame(width: 36, height: 36)
                        Image(systemName: icon)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(selected ? AppTheme.onBrand : AppTheme.brand)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(selected ? AppTheme.brand : AppTheme.strokeStrong)
                }
                Text(title)
                    .font(.app(.subheadline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text(subtitle)
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(13)
            .frame(maxWidth: .infinity, minHeight: 122, alignment: .topLeading)
            .background(selected ? AppTheme.brandSoft : AppTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(selected ? AppTheme.brand : AppTheme.stroke, lineWidth: selected ? 1.6 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.97))
        .accessibilityLabel("\(title)，\(subtitle.replacingOccurrences(of: "\n", with: "，"))")
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier(testID)
    }

    // MARK: - Fields

    private var fieldsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("接口地址（Base URL）")
                        .font(.app(.subheadline, weight: .semibold))
                        .foregroundStyle(AppTheme.ink)
                    Spacer(minLength: 4)
                    Pill(text: provider == .deepseek ? "官方" : "自定义", foreground: AppTheme.inkSecondary, background: AppTheme.canvas, fontSize: .caption2)
                }
                TextField(provider == .deepseek ? "https://api.deepseek.com" : "https://your-proxy.example.com/v1", text: $baseURLString)
                    .font(.app(.subheadline, weight: .medium))
                    .foregroundStyle(AppTheme.ink)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .focused($focusedField, equals: .baseURL)
                    .padding(.horizontal, 14)
                    .frame(height: 52)
                    .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(focusedField == .baseURL ? AppTheme.brand : AppTheme.stroke, lineWidth: focusedField == .baseURL ? 1.5 : 1)
                    )
                    .accessibilityIdentifier("ai.baseURL")
                Text(provider == .deepseek
                     ? "默认 https://api.deepseek.com，会自动拼接 /chat/completions。"
                     : "可填写到 /v1，或直接填写完整的 /chat/completions 地址；仅支持 HTTPS（本机调试可用 localhost）。")
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("模型名称")
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                TextField(provider == .deepseek ? "deepseek-chat" : "例如：deepseek-chat / 代理自定义模型名", text: $model)
                    .font(.app(.subheadline, weight: .medium))
                    .foregroundStyle(AppTheme.ink)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .focused($focusedField, equals: .model)
                    .padding(.horizontal, 14)
                    .frame(height: 52)
                    .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(focusedField == .model ? AppTheme.brand : AppTheme.stroke, lineWidth: focusedField == .model ? 1.5 : 1)
                    )
                    .accessibilityIdentifier("ai.model")
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("API Key")
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                SecureField(provider == .deepseek ? "粘贴 DeepSeek API Key（sk-…）" : "代理不需要鉴权时可留空", text: $apiKey)
                    .font(.app(.subheadline, weight: .medium))
                    .foregroundStyle(AppTheme.ink)
                    .textContentType(.password)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .focused($focusedField, equals: .key)
                    .padding(.horizontal, 14)
                    .frame(height: 52)
                    .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(focusedField == .key ? AppTheme.brand : AppTheme.stroke, lineWidth: focusedField == .key ? 1.5 : 1)
                    )
                    .accessibilityIdentifier("ai.apiKey")

                if provider == .deepseek {
                    Link(destination: URL(string: "https://platform.deepseek.com/api_keys")!) {
                        HStack(spacing: 4) {
                            Text("去 DeepSeek 开放平台获取 API Key")
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 9, weight: .bold))
                        }
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.brand)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("ai.getKeyLink")
                } else {
                    Text("如果代理已经替你保管服务端密钥，Key 可以留空；需要鉴权时再填写。")
                        .font(.app(.caption))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .surfaceCard(padding: 18, radius: 24)
    }

    // MARK: - Actions

    private var actionButtons: some View {
        VStack(spacing: 10) {
            PrimaryButton("保存并启用", icon: "checkmark", isEnabled: draftConfiguration != nil, testID: "ai.save") {
                save()
            }
            PrimaryButton("测试连接", icon: "bolt.fill", kind: .soft, isEnabled: draftConfiguration != nil && !isTesting, isLoading: isTesting, testID: "ai.test") {
                testConnection()
            }
            if let validationHint {
                Text(validationHint)
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if app.isAIConnected || !trimmedKey.isEmpty {
                Button("断开并清除密钥") {
                    showClearConfirm = true
                }
                .font(.app(.footnote, weight: .semibold))
                .foregroundStyle(AppTheme.coral)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
                .accessibilityIdentifier("ai.clear")
            }
        }
    }

    private var securityCard: some View {
        InlineNotice(
            text: "直连模式：题目文字、作答和对话会发送到你填写的 AI 服务商（如 DeepSeek），用于生成讲解；题目图片本身不上传，只上传本机 OCR 后的文字。\n\nAPI Key 只保存在本机钥匙串，不会写入代码、日志或导出文件。如果希望上架后让所有用户免配置使用，可在「自定义 / 代理」里填写你自己的代理地址，由代理保管服务端密钥。",
            icon: "lock.shield.fill",
            tone: .info
        )
        .accessibilityIdentifier("ai.securityNotice")
    }

    // MARK: - Logic

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        let settings = app.aiSettings
        provider = settings.provider
        baseURLString = settings.baseURLString
        model = settings.model
        apiKey = settings.apiKey
    }

    private func selectProvider(_ target: AIConfiguration.Provider) {
        guard provider != target else { return }
        provider = target
        apiKey = ""
        feedbackText = nil
        focusedField = nil
        if target == .deepseek {
            baseURLString = AIConfiguration.deepSeekBaseURL.absoluteString
            model = AIConfiguration.deepSeekModel
        } else {
            baseURLString = ""
            model = ""
        }
    }

    private func clearFeedback() {
        if feedbackText != nil {
            feedbackText = nil
            feedbackIsError = false
        }
    }

    private func save() {
        guard let configuration = draftConfiguration else { return }
        focusedField = nil
        app.aiSettings.apply(provider: provider, baseURLString: baseURLString, model: model, apiKey: apiKey)
        feedbackIsError = false
        feedbackText = "已保存，\(configuration.teacherName)已启用。可以点「测试连接」确认网络和密钥是否可用。"
    }

    private func testConnection() {
        guard let configuration = draftConfiguration else { return }
        focusedField = nil
        feedbackText = nil
        isTesting = true
        let client = OpenAICompatibleClient(configuration: configuration)
        Task { @MainActor in
            do {
                let reply = try await client.testConnection()
                isTesting = false
                feedbackIsError = false
                let clean = reply.replacingOccurrences(of: "\n", with: " ")
                feedbackText = "连接成功：\(clean.prefix(60))"
            } catch {
                isTesting = false
                feedbackIsError = true
                feedbackText = "连接失败：\(friendlyMessage(error))"
            }
        }
    }

    private func clearAI() {
        focusedField = nil
        app.aiSettings.clear()
        provider = .deepseek
        baseURLString = AIConfiguration.deepSeekBaseURL.absoluteString
        model = AIConfiguration.deepSeekModel
        apiKey = ""
        feedbackIsError = false
        feedbackText = "已断开 AI 老师并清除本机密钥，现在使用本地引导模式。"
    }
}
