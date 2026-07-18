import SwiftUI
import UIKit

// Glass style helper: provides reusable glass backgrounds and modifiers
enum GlassPreset {
    case subtle, regular, prominent
}

enum GlassControlTone {
    case accent, success, danger, neutral
}

struct GlassModifier: ViewModifier {
    let preset: GlassPreset

    func body(content: Content) -> some View {
        let corner: CGFloat = 12

        return Group {
            if UIAccessibility.isReduceTransparencyEnabled {
                content
                    .background(
                        RoundedRectangle(cornerRadius: corner, style: .continuous)
                            .fill(Color(.systemBackground).opacity(reducedTransparencyOpacity))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: corner, style: .continuous)
                            .stroke(Color.primary.opacity(0.06), lineWidth: 1)
                    )
            } else {
                content
                    .background(
                        RoundedRectangle(cornerRadius: corner, style: .continuous)
                            .fill(material)
                            .overlay(
                                RoundedRectangle(cornerRadius: corner, style: .continuous)
                                    .fill(Color.white.opacity(highlightOpacity))
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: corner, style: .continuous)
                            .stroke(Color.white.opacity(borderOpacity), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(shadowOpacity), radius: 8, x: 0, y: 4)
            }
        }
    }

    private var material: Material {
        switch preset {
        case .subtle:
            return .ultraThinMaterial
        case .regular:
            return .thinMaterial
        case .prominent:
            return .regularMaterial
        }
    }

    private var reducedTransparencyOpacity: Double {
        switch preset {
        case .subtle:
            return 0.72
        case .regular:
            return 0.82
        case .prominent:
            return 0.9
        }
    }

    private var highlightOpacity: Double {
        switch preset {
        case .subtle:
            return 0.03
        case .regular:
            return 0.05
        case .prominent:
            return 0.08
        }
    }

    private var borderOpacity: Double {
        switch preset {
        case .subtle:
            return 0.08
        case .regular:
            return 0.12
        case .prominent:
            return 0.16
        }
    }

    private var shadowOpacity: Double {
        switch preset {
        case .subtle:
            return 0.04
        case .regular:
            return 0.08
        case .prominent:
            return 0.12
        }
    }
}

extension View {
    func glass(_ preset: GlassPreset = .regular) -> some View {
        modifier(GlassModifier(preset: preset))
    }

    func glassInput() -> some View {
        modifier(GlassInputModifier())
    }

    func glassControlSurface(cornerRadius: CGFloat = 12) -> some View {
        modifier(GlassControlSurfaceModifier(cornerRadius: cornerRadius))
    }

    func glassToolbarCapsule() -> some View {
        modifier(GlassToolbarCapsuleModifier())
    }
}

struct GlassInputModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(fillColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.white.opacity(UIAccessibility.isReduceTransparencyEnabled ? 0.05 : 0.18), lineWidth: 1)
            )
    }

    private var fillColor: Color {
        if UIAccessibility.isReduceTransparencyEnabled {
            return Color(.secondarySystemBackground).opacity(0.98)
        }

        return Color.white.opacity(0.12)
    }
}

struct GlassControlSurfaceModifier: ViewModifier {
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(fillStyle)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(UIAccessibility.isReduceTransparencyEnabled ? 0.04 : 0.1), lineWidth: 1)
            )
    }

    private var fillStyle: AnyShapeStyle {
        if UIAccessibility.isReduceTransparencyEnabled {
            return AnyShapeStyle(Color(.secondarySystemBackground).opacity(0.92))
        }

        return AnyShapeStyle(Color.white.opacity(0.08))
    }
}

struct GlassFilledButtonStyle: ButtonStyle {
    let tone: GlassControlTone

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(backgroundColor.opacity(backgroundOpacity(isPressed: configuration.isPressed)))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.white.opacity(configuration.isPressed ? 0.06 : 0.12))
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(isEnabled ? 0.18 : 0.08), lineWidth: 1)
            )
            .foregroundStyle(Color.white.opacity(isEnabled ? 1 : 0.75))
            .shadow(color: backgroundColor.opacity(isEnabled ? 0.28 : 0.12), radius: 10, x: 0, y: 6)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }

    private var backgroundColor: Color {
        switch tone {
        case .accent:
            return .blue
        case .success:
            return .green
        case .danger:
            return .red
        case .neutral:
            return .gray
        }
    }

    private func backgroundOpacity(isPressed: Bool) -> Double {
        if !isEnabled {
            return 0.35
        }

        return isPressed ? 0.72 : 0.88
    }
}

struct GlassIconButtonStyle: ButtonStyle {
    let tone: GlassControlTone

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .padding(10)
            .background(
                Circle()
                    .fill(backgroundColor.opacity(configuration.isPressed ? 0.24 : 0.16))
            )
            .overlay(
                Circle()
                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
            )
            .foregroundStyle(foregroundColor)
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }

    private var backgroundColor: Color {
        switch tone {
        case .accent:
            return .blue
        case .success:
            return .green
        case .danger:
            return .red
        case .neutral:
            return .white
        }
    }

    private var foregroundColor: Color {
        switch tone {
        case .neutral:
            return .primary
        default:
            return .white
        }
    }
}

struct GlassToolbarCapsuleModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                Capsule(style: .continuous)
                    .fill(UIAccessibility.isReduceTransparencyEnabled ? Color(.secondarySystemBackground).opacity(0.94) : Color.white.opacity(0.12))
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(UIAccessibility.isReduceTransparencyEnabled ? 0.05 : 0.14), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
    }
}

struct GlassBackground: View {
    var body: some View {
        LinearGradient(
            colors: [Color("AppGlassTop", bundle: nil), Color("AppGlassBottom", bundle: nil)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
        .background(.ultraThinMaterial)
    }
}
