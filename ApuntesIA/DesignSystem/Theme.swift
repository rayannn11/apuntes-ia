import SwiftUI
import UIKit

// MARK: - Theme

enum Theme {

    // MARK: Colores
    enum Palette {
        // Superficies (se adaptan solas a Modo Claro / Oscuro)
        static let background = Color.adaptive(light: 0xF6F5FB, dark: 0x0D0D12)
        static let surface = Color.adaptive(light: 0xFFFFFF, dark: 0x1A1A22)
        static let surfaceSecondary = Color.adaptive(light: 0xEFEEF6, dark: 0x262531)
        static let stroke = Color.adaptive(light: 0xE7E5F1, dark: 0x2F2E3B)

        // Texto
        static let textPrimary = Color.adaptive(light: 0x1B1A2E, dark: 0xF4F3FA)
        static let textSecondary = Color.adaptive(light: 0x6E6C85, dark: 0xA3A1B8)

        // Acentos
        static let violet = Color(hex: 0x7C5CFF)   // eléctrico, color de marca
        static let sky = Color(hex: 0x3FA9F5)
        static let mint = Color(hex: 0x22C58B)
        static let coral = Color(hex: 0xFF6B6B)
        static let amber = Color(hex: 0xF5A524)
        static let pink = Color(hex: 0xF0609E)
        static let flame = Color(hex: 0xFF8A3D)

        // Semánticos
        static let success = mint
        static let error = coral
    }

    // MARK: Tipografía (SF Pro Rounded en títulos, SF Pro en lectura)
    enum Fonts {
        static let largeTitle = Font.system(.largeTitle, design: .rounded, weight: .bold)
        static let title = Font.system(.title2, design: .rounded, weight: .bold)
        static let title3 = Font.system(.title3, design: .rounded, weight: .bold)
        static let headline = Font.system(.headline, design: .rounded, weight: .semibold)
        static let body = Font.system(.body)
        static let caption = Font.system(.caption, weight: .medium)
    }

    // MARK: Medidas
    enum Radius {
        static let card: CGFloat = 20
        static let medium: CGFloat = 16
        static let small: CGFloat = 14
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    // MARK: Degradados
    static let brandGradient = LinearGradient(
        colors: [Color(hex: 0x7C5CFF), Color(hex: 0x9B7BFF), Color(hex: 0x4FB3FF)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let flameGradient = LinearGradient(
        colors: [Color(hex: 0xFFC14D), Color(hex: 0xFF7A3D)],
        startPoint: .top,
        endPoint: .bottom
    )
}

// MARK: - Colores de asignatura

/// Color de cada cuaderno. Se guarda en SwiftData como texto (rawValue).
enum SubjectColor: String, CaseIterable, Codable, Identifiable {
    case violet, sky, mint, coral, amber, pink

    var id: String { rawValue }

    var name: String {
        switch self {
        case .violet: return "Violeta"
        case .sky: return "Azul cielo"
        case .mint: return "Menta"
        case .coral: return "Coral"
        case .amber: return "Ámbar"
        case .pink: return "Rosa"
        }
    }

    private var hexPair: (UInt32, UInt32) {
        switch self {
        case .violet: return (0x7C5CFF, 0xA48BFF)
        case .sky: return (0x3FA9F5, 0x7CCBFF)
        case .mint: return (0x1FBF86, 0x5EE3B0)
        case .coral: return (0xFF6B6B, 0xFF9A84)
        case .amber: return (0xF5A524, 0xFFC861)
        case .pink: return (0xF0609E, 0xFF92C2)
        }
    }

    var color: Color { Color(hex: hexPair.0) }

    var gradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: hexPair.0), Color(hex: hexPair.1)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - Utilidades de color

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// Color que cambia automáticamente entre Modo Claro y Oscuro.
    static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

// MARK: - Estilo de tarjeta

struct StudyCardModifier: ViewModifier {
    var padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                Theme.Palette.surface,
                in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .strokeBorder(Theme.Palette.stroke.opacity(0.7), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.06), radius: 14, x: 0, y: 6)
    }
}

extension View {
    /// Tarjeta blanca/oscura con bordes redondeados (20) y sombra suave.
    func studyCard(padding: CGFloat = Theme.Spacing.l) -> some View {
        modifier(StudyCardModifier(padding: padding))
    }
}

// MARK: - Estilos de botón

struct PrimaryButtonStyle: ButtonStyle {
    var tint: Color = Theme.Palette.violet

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.Fonts.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    colors: [tint, tint.opacity(0.78)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
            )
            .shadow(color: tint.opacity(0.35), radius: 12, x: 0, y: 6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    var tint: Color = Theme.Palette.textPrimary

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.Fonts.headline)
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                Theme.Palette.surfaceSecondary,
                in: RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Para tarjetas pulsables: se encogen un poco al tocarlas.
struct BouncyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.65), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var secondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}

extension ButtonStyle where Self == BouncyButtonStyle {
    static var bouncy: BouncyButtonStyle { BouncyButtonStyle() }
}
