import SwiftUI

// MARK: - 设计令牌（全部取自 /v6 那份设计稿）
enum Theme {
    static let blue       = Color(hex: 0x2E6BE6)
    static let blueDeep   = Color(hex: 0x1B4FC4)
    static let blueSoft   = Color(hex: 0xE9F1FE)
    static let blueLine   = Color(hex: 0xD5E3FB)
    static let bg         = Color(hex: 0xF7F9FC)
    static let bgTop      = Color(hex: 0xEEF4FF)
    static let card       = Color.white
    static let ink        = Color(hex: 0x0F172A)
    static let ink2       = Color(hex: 0x475467)
    static let ink3       = Color(hex: 0x98A2B3)
    static let line       = Color(hex: 0xE7ECF3)
    static let gray       = Color(hex: 0xF1F3F7)
    static let ok         = Color(hex: 0x12B76A)

    static let rLg: CGFloat = 22
    static let rMd: CGFloat = 16

    /// 0 6 24 rgba(16,24,40,.06) + 0 1 2 rgba(16,24,40,.04)
    static func shadow(_ v: CGFloat = 1) -> Color { Color(red: 16/255, green: 24/255, blue: 40/255).opacity(0.06 * v) }

    /// 全屏底色：顶部一圈淡蓝，往下化进 #F7F9FC
    static var background: some View {
        ZStack {
            bg
            RadialGradient(
                colors: [bgTop, bg.opacity(0.01)],
                center: UnitPoint(x: 0.5, y: -0.05),
                startRadius: 0,
                endRadius: 620
            )
        }
        .ignoresSafeArea()
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red:   Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue:  Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

// MARK: - 通用小零件
struct CardBackground: ViewModifier {
    var radius: CGFloat = Theme.rLg
    func body(content: Content) -> some View {
        content
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Theme.line, lineWidth: 1)
            )
            .shadow(color: Theme.shadow(), radius: 12, x: 0, y: 6)
    }
}

extension View {
    func cardStyle(radius: CGFloat = Theme.rLg) -> some View { modifier(CardBackground(radius: radius)) }
}

/// 顶部那个 40pt 的圆角按钮（三条渐隐横线）
struct DotButton: View {
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(colors: [.white, Color(hex: 0xEEF4FF)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Theme.blue.opacity(0.16), lineWidth: 1)
                    )
                    .shadow(color: Theme.blue.opacity(0.35), radius: 11, x: 0, y: 5)
                VStack(alignment: .leading, spacing: 4.2) {
                    Capsule().fill(Theme.blue).frame(width: 17, height: 2.1)
                    Capsule().fill(Theme.blue.opacity(0.72)).frame(width: 11, height: 2.1)
                    Capsule().fill(Theme.blue.opacity(0.45)).frame(width: 6.5, height: 2.1)
                }
            }
            .frame(width: 40, height: 40)
        }
        .buttonStyle(.plain)
    }
}

/// 右上角蓝色圆形 logo 按钮
struct LogoButton: View {
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(colors: [Color(hex: 0x4E83F2), Theme.blue, Color(hex: 0x1F52C4)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .shadow(color: Theme.blue.opacity(0.55), radius: 12, x: 0, y: 6)
                StarShape()
                    .fill(.white)
                    .frame(width: 19, height: 19)
            }
            .frame(width: 40, height: 40)
        }
        .buttonStyle(.plain)
    }
}

struct StarShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        for i in 0..<8 {
            let angle = Double(i) * .pi / 4 - .pi / 2
            let radius = i % 2 == 0 ? r : r * 0.42
            let pt = CGPoint(x: c.x + CGFloat(cos(angle)) * radius,
                             y: c.y + CGFloat(sin(angle)) * radius)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}
