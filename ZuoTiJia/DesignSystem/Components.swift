import SwiftUI
import UIKit
import ZuoTiJiaCore

// MARK: - Paper background

/// 所有页面共享的“练习册纸”背景：淡横线 + 左侧朱红页边线。
struct AppBackground: View {
    var accent: Color = AppTheme.brand
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            AppTheme.canvas.ignoresSafeArea()
            Canvas { context, size in
                let spacing: CGFloat = 28
                var y: CGFloat = 14
                while y < size.height {
                    var line = Path()
                    line.move(to: CGPoint(x: 0, y: y))
                    line.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(line, with: .color(AppTheme.paperRule.opacity(colorScheme == .dark ? 0.035 : 0.04)), lineWidth: 0.5)
                    y += spacing
                }
                var margin = Path()
                margin.move(to: CGPoint(x: 18, y: 0))
                margin.addLine(to: CGPoint(x: 18, y: size.height))
                context.stroke(margin, with: .color(AppTheme.marginLine.opacity(colorScheme == .dark ? 0.10 : 0.14)), lineWidth: 0.8)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }
}

/// 方格纸图案（用于封面、题卡、Hero 等局部）。
struct SquareGrid: View {
    var spacing: CGFloat = 22
    var color: Color = Color.white.opacity(0.07)

    var body: some View {
        Canvas { context, size in
            var x: CGFloat = 0
            while x <= size.width {
                var line = Path()
                line.move(to: CGPoint(x: x, y: 0))
                line.addLine(to: CGPoint(x: x, y: size.height))
                context.stroke(line, with: .color(color), lineWidth: 0.6)
                x += spacing
            }
            var y: CGFloat = 0
            while y <= size.height {
                var line = Path()
                line.move(to: CGPoint(x: 0, y: y))
                line.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(line, with: .color(color), lineWidth: 0.6)
                y += spacing
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Typography helper

/// 把一句话中的关键词垫上荧光笔底色，像在课本上划过重点。深色模式下高亮段仍用深墨字。
func highlightedText(_ text: String, highlights: [String]) -> AttributedString {
    var result = AttributedString(text)
    let baseInk = UIColor(hex: 0x162033)
    for word in highlights where !word.isEmpty {
        var searchStart = result.startIndex
        while let range = result[searchStart..<result.endIndex].range(of: word) {
            result[range].backgroundColor = UIColor(hex: 0xF4D45D)
            result[range].foregroundColor = baseInk
            searchStart = range.upperBound
        }
    }
    return result
}

// MARK: - Buttons

struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.98

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct PrimaryButton: View {
    enum Kind {
        case primary
        case hero
        case secondary
        case soft
        case ghost
        case destructive
    }

    let title: String
    var icon: String?
    var kind: Kind
    var isEnabled: Bool
    var isLoading: Bool
    var testID: String?
    let action: () -> Void

    init(
        _ title: String,
        icon: String? = nil,
        kind: Kind = .primary,
        isEnabled: Bool = true,
        isLoading: Bool = false,
        testID: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.kind = kind
        self.isEnabled = isEnabled
        self.isLoading = isLoading
        self.testID = testID
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .tint(foreground)
                        .scaleEffect(0.9)
                } else if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                }
                Text(title)
                    .font(.app(.headline, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 52)
            .padding(.horizontal, 16)
            .foregroundStyle(foreground)
            .background(background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: borderColor == .clear ? 0 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.985))
        .disabled(!isEnabled || isLoading)
        .opacity(isEnabled ? 1 : 0.4)
        .accessibilityIdentifierIf(testID)
    }

    private var foreground: Color {
        switch kind {
        case .primary: AppTheme.onBrand
        case .hero: AppTheme.highlighterInk
        case .secondary, .ghost: AppTheme.brand
        case .soft: AppTheme.ink
        case .destructive: Color(light: 0xFFFFFF, dark: 0x1A0F0C)
        }
    }

    private var background: Color {
        switch kind {
        case .primary: AppTheme.brandFill
        case .hero: AppTheme.highlighter
        case .secondary: AppTheme.brandSoft
        case .ghost: .clear
        case .soft: AppTheme.card
        case .destructive: AppTheme.coral
        }
    }

    private var borderColor: Color {
        switch kind {
        case .soft: AppTheme.stroke
        case .ghost: .clear
        default: .clear
        }
    }
}

/// 扁平图标按钮：去掉“白底圆形浮泡”，只保留 44pt 触控区与线条图标。
struct IconButton: View {
    let icon: String
    let accessibilityLabel: String
    var tint: Color = AppTheme.ink
    var background: Color = .clear
    var size: CGFloat = 44
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size * 0.34, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.92))
        .accessibilityLabel(accessibilityLabel)
    }
}

// MARK: - Surfaces

struct SurfaceCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    var padding: CGFloat
    var radius: CGFloat
    var fill: Color
    var shadow: Bool
    var fillWidth: Bool

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: fillWidth ? .infinity : nil, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(AppTheme.stroke, lineWidth: 1)
            )
            .shadow(color: shadow ? AppTheme.shadow.opacity(colorScheme == .dark ? 0.22 : 0.045) : .clear, radius: 8, x: 0, y: 2)
    }
}

extension View {
    func surfaceCard(
        padding: CGFloat = 18,
        radius: CGFloat = AppTheme.cardRadius,
        fill: Color = AppTheme.card,
        shadow: Bool = true,
        fillWidth: Bool = true
    ) -> some View {
        modifier(SurfaceCardModifier(padding: padding, radius: radius, fill: fill, shadow: shadow, fillWidth: fillWidth))
    }

    @ViewBuilder
    func accessibilityIdentifierIf(_ identifier: String?) -> some View {
        if let identifier {
            accessibilityIdentifier(identifier)
        } else {
            self
        }
    }
}

// MARK: - Brand

struct BrandMark: View {
    var size: CGFloat = 38

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .fill(AppTheme.heroGradient)
            SquareGrid(spacing: max(6, size * 0.21), color: Color.white.opacity(0.13))
                .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
            Image(systemName: "checkmark")
                .font(.system(size: size * 0.42, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .offset(x: -size * 0.02, y: size * 0.02)
            Circle()
                .fill(Color(hex: 0xE5553B))
                .frame(width: size * 0.16, height: size * 0.16)
                .offset(x: size * 0.27, y: -size * 0.27)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(uiColor: UIColor(hex: hex))
    }
}

struct HeroContours: View {
    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topTrailing) {
                SquareGrid(spacing: 24, color: Color.white.opacity(0.055))
                Capsule()
                    .fill(AppTheme.highlighter.opacity(0.55))
                    .frame(width: proxy.size.width * 0.38, height: 6)
                    .rotationEffect(.degrees(-18))
                    .offset(x: 26, y: 18)
                Rectangle()
                    .fill(Color(hex: 0xE5553B).opacity(0.55))
                    .frame(width: 2, height: 48)
                    .rotationEffect(.degrees(24))
                    .offset(x: -20, y: proxy.size.height - 70)
            }
        }
        .clipShape(Rectangle())
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Tags & chips

struct Pill: View {
    let text: String
    var icon: String?
    var foreground: Color = AppTheme.ink
    var background: Color = AppTheme.brandSoft
    var fontSize: Font.TextStyle = .caption

    var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
            }
            Text(text)
                .font(.app(fontSize, weight: .semibold))
                .lineLimit(1)
        }
        .foregroundStyle(foreground)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(background, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

struct SelectableChip: View {
    let title: String
    var icon: String?
    var isSelected: Bool
    var testID: String?
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .semibold))
                }
                Text(title)
                    .font(.app(.subheadline, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? AppTheme.onInk : AppTheme.ink)
            .padding(.horizontal, 13)
            .frame(minHeight: 44)
            .background(isSelected ? AppTheme.inkFill : AppTheme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isSelected ? Color.clear : AppTheme.stroke, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.97))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifierIf(testID)
    }
}

struct SubjectBadge: View {
    let subject: Subject
    var showName: Bool = true

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: subject.symbolName)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(subject.tint)
            if showName {
                Text(subject.shortName)
                    .font(.app(.caption, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(subject.displayName)
    }
}

struct ErrorTypeBadge: View {
    let errorType: ErrorType
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: errorType.symbolName)
                .font(.system(size: compact ? 10 : 11, weight: .bold))
                .foregroundStyle(errorType.tint)
            Text(errorType.displayName)
                .font(.app(.caption, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(errorType.softTint, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("错因：\(errorType.displayName)")
    }
}

struct ProgressDots: View {
    var filled: Int
    var total: Int = 3
    var tint: Color = AppTheme.brandFill

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<total, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(index < filled ? tint : AppTheme.strokeStrong.opacity(0.55))
                    .frame(width: 16, height: 6)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("掌握进度 \(min(max(filled, 0), total)) / \(total)")
    }
}

// MARK: - Headers & layouts

struct SectionHeader: View {
    let title: String
    var subtitle: String?
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.display(.title3, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                if let subtitle {
                    Text(subtitle)
                        .font(.app(.footnote))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            if let actionTitle, let action {
                Button(action: action) {
                    HStack(spacing: 2) {
                        Text(actionTitle)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .font(.app(.footnote, weight: .semibold))
                    .foregroundStyle(AppTheme.brand)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle(scale: 0.95))
            }
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxRowWidth: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                maxRowWidth = max(maxRowWidth, x - spacing)
                x = 0
                y += rowHeight + lineSpacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        maxRowWidth = max(maxRowWidth, max(0, x - spacing))
        return CGSize(width: proposal.width ?? maxRowWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + lineSpacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - Progress

struct ProgressRing<Content: View>: View {
    let progress: Double
    var size: CGFloat
    var lineWidth: CGFloat
    var tint: Color
    var trackColor: Color
    let content: () -> Content

    init(
        progress: Double,
        size: CGFloat = 64,
        lineWidth: CGFloat = 7,
        tint: Color = AppTheme.brandFill,
        trackColor: Color = AppTheme.stroke.opacity(0.6),
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.progress = progress
        self.size = size
        self.lineWidth = lineWidth
        self.tint = tint
        self.trackColor = trackColor
        self.content = content
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(trackColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                .rotationEffect(.degrees(-90))
                .animation(.snappy(duration: 0.5), value: progress)
            content()
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .combine)
    }
}

extension ProgressRing where Content == EmptyView {
    init(progress: Double, size: CGFloat = 64, lineWidth: CGFloat = 7, tint: Color = AppTheme.brandFill, trackColor: Color = AppTheme.stroke.opacity(0.6)) {
        self.init(progress: progress, size: size, lineWidth: lineWidth, tint: tint, trackColor: trackColor) { EmptyView() }
    }
}

// MARK: - Notices & empty states

struct InlineNotice: View {
    enum Tone {
        case info
        case warm
        case positive
        case danger

        var iconColor: Color {
            switch self {
            case .info: AppTheme.sky
            case .warm: AppTheme.sunInk
            case .positive: AppTheme.success
            case .danger: AppTheme.coral
            }
        }

        var barColor: Color {
            switch self {
            case .info: AppTheme.sky
            case .warm: AppTheme.highlighter
            case .positive: AppTheme.success
            case .danger: AppTheme.coral
            }
        }

        var background: Color {
            switch self {
            case .info: AppTheme.skySoft
            case .warm: AppTheme.highlighterSoft
            case .positive: AppTheme.successSoft
            case .danger: AppTheme.coralSoft
            }
        }

        var defaultIcon: String {
            switch self {
            case .info: "info.circle"
            case .warm: "highlighter"
            case .positive: "checkmark.seal"
            case .danger: "exclamationmark.triangle"
            }
        }
    }

    let text: String
    var icon: String?
    var tone: Tone = .info

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon ?? tone.defaultIcon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tone.iconColor)
                .padding(.top, 1)
            Text(text)
                .font(.app(.footnote))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(1.5)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 12)
        .padding(.leading, 14)
        .padding(.trailing, 12)
        .background(tone.background, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                .fill(tone.barColor)
                .frame(width: 3)
                .padding(.vertical, 8)
        }
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?
    var testID: String?

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.brandSoft)
                    .frame(width: 60, height: 60)
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(AppTheme.brand)
            }
            .accessibilityHidden(true)
            Text(title)
                .font(.display(.title3, weight: .bold))
                .foregroundStyle(AppTheme.ink)
                .multilineTextAlignment(.center)
            Text(message)
                .font(.app(.subheadline))
                .foregroundStyle(AppTheme.inkSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let actionTitle, let action {
                PrimaryButton(actionTitle, kind: .secondary, testID: testID, action: action)
                    .frame(maxWidth: 240)
                    .padding(.top, 4)
            }
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 22)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Misc

struct TopBar: View {
    let title: String
    var subtitle: String?
    var leadingIcon: String = "chevron.left"
    var leadingLabel: String = "返回"
    var trailing: AnyView?
    let onLeading: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            IconButton(icon: leadingIcon, accessibilityLabel: leadingLabel, tint: AppTheme.ink, size: 44, action: onLeading)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.display(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
                if let subtitle {
                    Text(subtitle)
                        .font(.app(.caption))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if let trailing {
                trailing
            }
        }
        .padding(.horizontal, AppTheme.horizontalPadding)
        .padding(.top, 4)
        .padding(.bottom, 6)
    }
}

/// 朱批印章 / 结果标记：去掉奖牌式双圆环，改为略带倾斜的方形印章。
struct ResultMedal: View {
    let icon: String
    var tint: Color = AppTheme.brand
    var soft: Color = AppTheme.brandSoft
    var size: CGFloat = 84

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .fill(soft)
                .frame(width: size, height: size)
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .strokeBorder(tint.opacity(0.55), lineWidth: 1.2)
                .frame(width: size, height: size)
            Image(systemName: icon)
                .font(.system(size: size * 0.38, weight: .bold))
                .foregroundStyle(tint)
        }
        .rotationEffect(.degrees(-4))
        .accessibilityHidden(true)
    }
}

/// 朱批小印章：用于结果横幅，不依赖颜色单独传达含义（带文字）。
struct CorrectionStamp: View {
    let text: String
    var tint: Color = AppTheme.coral
    var background: Color = AppTheme.coralSoft

    var body: some View {
        Text(text)
            .font(.app(.footnote, weight: .heavy))
            .tracking(1.5)
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(tint.opacity(0.8), lineWidth: 1.4)
            )
            .background(background.opacity(0.55), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            .rotationEffect(.degrees(-5))
            .accessibilityLabel(text)
    }
}

// MARK: - Editorial page furniture

/// 小号栏目标签：像练习册页眉上的章节名，字距略宽。
struct Eyebrow: View {
    let text: String
    var tint: Color = AppTheme.inkSecondary

    var body: some View {
        Text(text)
            .font(.app(.caption2, weight: .semibold))
            .tracking(1.2)
            .foregroundStyle(tint)
            .textCase(.uppercase)
    }
}

/// 统一的大标题页眉：衬线大标题 + 一行副标题 + 可选右侧操作。
struct PageHeader<Trailing: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder var trailing: () -> Trailing

    init(title: String, subtitle: String, @ViewBuilder trailing: @escaping () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.display(.largeTitle, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .font(.app(.footnote, weight: .medium))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            trailing()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension PageHeader where Trailing == EmptyView {
    init(title: String, subtitle: String) {
        self.init(title: title, subtitle: subtitle) { EmptyView() }
    }
}

/// 细分隔线：比系统 Divider 更轻，颜色固定走设计 Token。
struct Hairline: View {
    var vertical: Bool = false
    var body: some View {
        Rectangle()
            .fill(AppTheme.divider)
            .frame(width: vertical ? 1 : nil, height: vertical ? nil : 1)
            .accessibilityHidden(true)
    }
}

/// 练习册卡片：左侧留一条页边线，像撕下来的活页纸。用于题目、错题、对话等核心内容。
struct NotebookCardModifier: ViewModifier {
    var padding: CGFloat
    var radius: CGFloat
    var margin: Color
    var fill: Color

    func body(content: Content) -> some View {
        content
            .padding(.leading, padding + 12)
            .padding([.top, .bottom, .trailing], padding)
            .background(fill, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(margin.opacity(0.55))
                    .frame(width: 1)
                    .padding(.vertical, 12)
                    .padding(.leading, 14)
            }
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(AppTheme.stroke, lineWidth: 1)
            )
    }
}

extension View {
    func notebookCard(
        padding: CGFloat = 16,
        radius: CGFloat = 14,
        margin: Color = AppTheme.marginLine,
        fill: Color = AppTheme.card
    ) -> some View {
        modifier(NotebookCardModifier(padding: padding, radius: radius, margin: margin, fill: fill))
    }
}

/// 下划线式页签：替代胶囊 Chip 做筛选，更像纸质索引。
struct PaperTab: View {
    let title: String
    var count: Int?
    var isSelected: Bool
    var testID: String?
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                HStack(spacing: 4) {
                    Text(title)
                        .font(.app(.subheadline, weight: isSelected ? .bold : .medium))
                    if let count {
                        Text("\(count)")
                            .font(.app(.caption, weight: .semibold).monospacedDigit())
                            .foregroundStyle(isSelected ? AppTheme.brand : AppTheme.inkTertiary)
                    }
                }
                .foregroundStyle(isSelected ? AppTheme.ink : AppTheme.inkSecondary)
                .lineLimit(1)
                Rectangle()
                    .fill(isSelected ? AppTheme.ink : Color.clear)
                    .frame(height: 2)
            }
            .frame(minHeight: 44, alignment: .bottom)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.97))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifierIf(testID)
    }
}

/// 细进度条：用于学科掌握度等横向数据。
struct MeterBar: View {
    let progress: Double
    var tint: Color = AppTheme.brandFill
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(AppTheme.divider)
                Rectangle()
                    .fill(tint)
                    .frame(width: max(height, proxy.size.width * min(max(progress, 0), 1)))
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

/// 大数字 + 小标签：报告与统计页的统一数据单元。
struct StatCell: View {
    let value: String
    let label: String
    var unit: String?
    var tint: Color = AppTheme.ink

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.display(.title2, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if let unit {
                    Text(unit)
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.inkSecondary)
                }
            }
            Text(label)
                .font(.app(.caption, weight: .medium))
                .foregroundStyle(AppTheme.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label) \(value)\(unit ?? "")")
    }
}
