import SwiftUI
import UIKit

// Glass style helper: provides reusable glass backgrounds and modifiers
enum GlassPreset {
    case subtle, regular, prominent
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
