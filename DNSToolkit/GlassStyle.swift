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
        let opacityColor: Double
        let material: AnyView

        switch preset {
        case .subtle:
            opacityColor = 0.6
            material = AnyView(.ultraThinMaterial)
        case .regular:
            opacityColor = 0.75
            material = AnyView(.thinMaterial)
        case .prominent:
            opacityColor = 0.9
            material = AnyView(.regularMaterial)
        }

        return Group {
            if UIAccessibility.isReduceTransparencyEnabled {
                content
                    .background(Color(.systemBackground).opacity(0.85))
                    .cornerRadius(corner)
                    .overlay(
                        RoundedRectangle(cornerRadius: corner)
                            .stroke(Color.primary.opacity(0.06), lineWidth: 1)
                    )
            } else {
                content
                    .background(
                        material
                            .cornerRadius(corner)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: corner)
                            .stroke(Color.white.opacity(0.06), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 4)
            }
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
