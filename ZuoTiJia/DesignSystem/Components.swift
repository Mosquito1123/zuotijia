import SwiftUI
import UIKit
import ZuoTiJiaCore

// MARK: - Background

struct AppBackground: View {
    var accent: Color = AppTheme.brand

    var body: some View {
        ZStack {
            AppTheme.canvas.ignoresSafeArea()
            GeometryReader { proxy in
                Circle()
                    .fill(RadialGradient(colors: [accent.opacity(0.13), accent.opacity(0)], center: .center, startRadius: 8, endRadius: 250))
                    .frame(width: 520, height: 520)
                    .position(x: proxy.size.width - 40, y: -170)
                Circle()
                    .fill(RadialGradient(colors: [AppTheme.sky.opacity(0.09), AppTheme.sky.opacity(0)], center: .center, startRadius: 8, endRadius: 230))
                    .frame(width: 480, height: 480)
                    .position(x: 10, y: proxy.size.height * 0.62)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Buttons

struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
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
                        .font(.system(size: 16, weight: .bold))
                }
                Text(title)
                    .font(.app(.headline, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 54)
            .padding(.horizontal, 16)
            .foregroundStyle(foreground)
            .background(background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: borderColor == .clear ? 0 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(PressableStyle())
        .disabled(!isEnabled || isLoading)
        .opacity(isEnabled ? 1 : 0.45)
        .accessibilityIdentifierIf(testID)
    }

    private var foreground: Color {
        switch kind {
        case .primary, .destructive: AppTheme.onBrand
        case .hero: AppTheme.heroButtonText
        case .secondary, .ghost: AppTheme.brand
        case .soft: AppTheme.ink
        }
    }

    private var background: Color {
        switch kind {
        case .primary: AppTheme.brandFill
        case .hero: AppTheme.heroButtonFill
        case .secondary: AppTheme.brandSoft
        case .ghost: .clear
        case .soft: AppTheme.card
        case .destructive: AppTheme.coral
        }
    }

    private var borderColor: Color {
        switch kind {
        case .soft: AppTheme.stroke
        default: .clear
        }
    }
}

struct IconButton: View {
    let icon: String
    let accessibilityLabel: String
    var tint: Color = AppTheme.ink
    var background: Color = AppTheme.card
    var size: CGFloat = 44
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size * 0.36, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .background(background, in: Circle())
                .overlay(Circle().strokeBorder(AppTheme.stroke.opacity(0.9), lineWidth: 1))
                .contentShape(Circle())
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
                    .strokeBorder(AppTheme.stroke.opacity(0.85), lineWidth: 1)
            )
            .shadow(color: shadow ? AppTheme.shadow.opacity(colorScheme == .dark ? 0.28 : 0.06) : .clear, radius: 16, x: 0, y: 8)
    }
}

extension View {
    func surfaceCard(
        padding: CGFloat = 20,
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
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(AppTheme.heroGradient)
            Image(systemName: "checkmark")
                .font(.system(size: size * 0.44, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .offset(x: -size * 0.02, y: size * 0.04)
            Circle()
                .fill(Color(light: 0xFFC66D, dark: 0xFFC66D))
                .frame(width: size * 0.19, height: size * 0.19)
                .offset(x: size * 0.27, y: -size * 0.27)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct HeroContours: View {
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(red: 1.0, green: 0.78, blue: 0.43).opacity(0.34), .clear],
                            center: .center,
                            startRadius: 2,
                            endRadius: 120
                        )
                    )
                    .frame(width: 260, height: 260)
                    .position(x: proxy.size.width - 10, y: 10)
                Circle()
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
                    .frame(width: min(proxy.size.width, 360) * 0.9, height: min(proxy.size.width, 360) * 0.9)
                    .position(x: proxy.size.width * 0.94, y: proxy.size.height * 0.12)
                Circle()
                    .stroke(Color.white.opacity(0.07), lineWidth: 1)
                    .frame(width: min(proxy.size.width, 360) * 1.25, height: min(proxy.size.width, 360) * 1.25)
                    .position(x: proxy.size.width * 0.94, y: proxy.size.height * 0.12)
                Circle()
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
                    .frame(width: 260, height: 260)
                    .position(x: 0, y: proxy.size.height)
            }
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Pills & chips

struct Pill: View {
    let text: String
    var icon: String?
    var foreground: Color = AppTheme.ink
    var background: Color = AppTheme.brandSoft
    var fontSize: Font.TextStyle = .caption

    var body: some View {
        HStack(spacing: 5) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .bold))
            }
            Text(text)
                .font(.app(fontSize, weight: .semibold))
                .lineLimit(1)
        }
        .foregroundStyle(foreground)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(background, in: Capsule())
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
            .foregroundStyle(isSelected ? AppTheme.onBrand : AppTheme.ink)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(isSelected ? AppTheme.brandFill : AppTheme.card, in: Capsule())
            .overlay(Capsule().strokeBorder(isSelected ? Color.clear : AppTheme.stroke, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle(scale: 0.96))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifierIf(testID)
    }
}

struct SubjectBadge: View {
    let subject: Subject
    var showName: Bool = true

    var body: some View {
        HStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(subject.softTint)
                    .frame(width: 26, height: 26)
                Image(systemName: subject.symbolName)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(subject.tint)
            }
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
        HStack(spacing: 5) {
            Image(systemName: errorType.symbolName)
                .font(.system(size: compact ? 10 : 11, weight: .bold))
                .foregroundStyle(errorType.tint)
            Text(errorType.displayName)
                .font(.app(.caption, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .lineLimit(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(errorType.softTint, in: Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("错因：\(errorType.displayName)")
    }
}

struct ProgressDots: View {
    var filled: Int
    var total: Int = 3
    var tint: Color = AppTheme.brand

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<total, id: \.self) { index in
                Capsule()
                    .fill(index < filled ? tint : AppTheme.strokeStrong)
                    .frame(width: 18, height: 6)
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
                    .font(.app(.title3, weight: .bold))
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
                    HStack(spacing: 3) {
                        Text(actionTitle)
                        Image(systemName: "chevron.right")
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
        tint: Color = AppTheme.brand,
        trackColor: Color = AppTheme.stroke.opacity(0.7),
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
                .stroke(trackColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(
                    AngularGradient(colors: [tint, tint.opacity(0.62), tint], center: .center, startAngle: .degrees(0), endAngle: .degrees(360)),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.snappy(duration: 0.5), value: progress)
            content()
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .combine)
    }
}

extension ProgressRing where Content == EmptyView {
    init(progress: Double, size: CGFloat = 64, lineWidth: CGFloat = 7, tint: Color = AppTheme.brand, trackColor: Color = AppTheme.stroke.opacity(0.7)) {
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
            case .warm: AppTheme.sun
            case .positive: AppTheme.brand
            case .danger: AppTheme.coral
            }
        }

        var background: Color {
            switch self {
            case .info: AppTheme.skySoft
            case .warm: AppTheme.sunSoft
            case .positive: AppTheme.brandSoft
            case .danger: AppTheme.coralSoft
            }
        }

        var defaultIcon: String {
            switch self {
            case .info: "info.circle.fill"
            case .warm: "lightbulb.fill"
            case .positive: "checkmark.seal.fill"
            case .danger: "exclamationmark.triangle.fill"
            }
        }
    }

    let text: String
    var icon: String?
    var tone: Tone = .info

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon ?? tone.defaultIcon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tone.iconColor)
                .padding(.top, 1)
            Text(text)
                .font(.app(.footnote))
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(tone.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(AppTheme.brandSoft)
                    .frame(width: 76, height: 76)
                Image(systemName: icon)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(AppTheme.brand)
            }
            .accessibilityHidden(true)
            Text(title)
                .font(.app(.title3, weight: .bold))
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
        .padding(.vertical, 26)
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
        HStack(spacing: 12) {
            IconButton(icon: leadingIcon, accessibilityLabel: leadingLabel, tint: AppTheme.ink, background: AppTheme.card, size: 44, action: onLeading)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.app(.headline, weight: .bold))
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
        .padding(.top, 6)
        .padding(.bottom, 8)
    }
}

/// 显示在结果页/总结页的轻量庆祝徽章（尊重“减少动态效果”设置）。
struct ResultMedal: View {
    let icon: String
    var tint: Color = AppTheme.brand
    var soft: Color = AppTheme.brandSoft
    var size: CGFloat = 84

    var body: some View {
        ZStack {
            Circle()
                .fill(soft)
                .frame(width: size, height: size)
            Circle()
                .stroke(tint.opacity(0.28), lineWidth: 2)
                .frame(width: size + 14, height: size + 14)
            Image(systemName: icon)
                .font(.system(size: size * 0.4, weight: .bold))
                .foregroundStyle(tint)
        }
        .accessibilityHidden(true)
    }
}
