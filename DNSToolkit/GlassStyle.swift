import SwiftUI

// Liquid Glass styling helpers built on top of the native iOS 26 glass APIs.
// Native `glassEffect` already adapts to Reduce Transparency / Increase Contrast,
// and the non-glass surfaces below use adaptive system fills, so no manual
// accessibility fallback is needed.

enum GlassPreset {
    /// Non-glass, adaptive system fill. Use for surfaces nested inside a glass card
    /// (glass on glass should be avoided).
    case subtle
    /// Standard Liquid Glass card.
    case regular
    /// Liquid Glass with a light accent tint, for headers and floating status overlays.
    case prominent
}

enum GlassControlTone {
    case accent, success, danger, neutral

    var color: Color {
        switch self {
        case .accent:
            return .accentColor
        case .success:
            return .green
        case .danger:
            return .red
        case .neutral:
            return .gray
        }
    }
}

enum GlassMetrics {
    static let cardCornerRadius: CGFloat = 24
    static let rowCornerRadius: CGFloat = 14
}

struct GlassModifier: ViewModifier {
    let preset: GlassPreset

    func body(content: Content) -> some View {
        switch preset {
        case .subtle:
            content
                .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: GlassMetrics.rowCornerRadius, style: .continuous))
        case .regular:
            content
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: GlassMetrics.cardCornerRadius, style: .continuous))
        case .prominent:
            content
                .glassEffect(.regular.tint(Color.accentColor.opacity(0.15)), in: RoundedRectangle(cornerRadius: GlassMetrics.cardCornerRadius, style: .continuous))
        }
    }
}

extension View {
    func glass(_ preset: GlassPreset = .regular) -> some View {
        modifier(GlassModifier(preset: preset))
    }

    /// Text field surface. The explicit accent tint keeps the caret and selection
    /// clearly visible in both light and dark mode.
    func glassInput() -> some View {
        modifier(GlassInputModifier())
    }

    /// Neutral fill used for rows and controls that sit inside a glass card.
    func glassControlSurface(cornerRadius: CGFloat = GlassMetrics.rowCornerRadius) -> some View {
        modifier(GlassControlSurfaceModifier(cornerRadius: cornerRadius))
    }
}

struct GlassInputModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .tint(.accentColor)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(.fill.tertiary, in: Capsule(style: .continuous))
    }
}

struct GlassControlSurfaceModifier: ViewModifier {
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

/// Full-width primary action rendered as tinted, interactive Liquid Glass.
struct GlassFilledButtonStyle: ButtonStyle {
    let tone: GlassControlTone

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .foregroundStyle(isEnabled ? AnyShapeStyle(Color.white) : AnyShapeStyle(.secondary))
            .contentShape(Capsule(style: .continuous))
            .glassEffect(glass, in: Capsule(style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }

    private var glass: Glass {
        isEnabled ? .regular.tint(tone.color).interactive() : .regular
    }
}

/// Circular icon button rendered as interactive Liquid Glass.
struct GlassIconButtonStyle: ButtonStyle {
    let tone: GlassControlTone

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .padding(10)
            .foregroundStyle(foregroundStyle)
            .contentShape(Circle())
            .glassEffect(glass, in: Circle())
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }

    private var glass: Glass {
        switch tone {
        case .neutral:
            return .regular.interactive()
        default:
            return isEnabled ? .regular.tint(tone.color).interactive() : .regular
        }
    }

    private var foregroundStyle: AnyShapeStyle {
        if !isEnabled {
            return AnyShapeStyle(.tertiary)
        }
        switch tone {
        case .neutral:
            return AnyShapeStyle(.primary)
        default:
            return AnyShapeStyle(Color.white)
        }
    }
}

/// Small floating confirmation toast (e.g. "Copied to clipboard!").
struct GlassToast: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "checkmark.circle.fill")
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .glassEffect(.regular, in: Capsule(style: .continuous))
    }
}

/// App-wide background: a vivid mesh gradient (iOS 26 wallpaper style) that
/// gives the Liquid Glass surfaces colorful content to refract. It has dedicated
/// light and dark palettes.
struct GlassBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let dark = colorScheme == .dark
        MeshGradient(
            width: 3,
            height: 3,
            points: [
                [0, 0], [0.5, 0], [1, 0],
                [0, 0.5], [0.6, 0.45], [1, 0.5],
                [0, 1], [0.5, 1], [1, 1]
            ],
            colors: dark ? [
                .init(red: 0.05, green: 0.10, blue: 0.30), .init(red: 0.10, green: 0.15, blue: 0.40), .init(red: 0.02, green: 0.25, blue: 0.35),
                .init(red: 0.15, green: 0.08, blue: 0.35), .init(red: 0.05, green: 0.20, blue: 0.40), .init(red: 0.00, green: 0.30, blue: 0.35),
                .init(red: 0.04, green: 0.05, blue: 0.15), .init(red: 0.10, green: 0.05, blue: 0.25), .init(red: 0.02, green: 0.12, blue: 0.20)
            ] : [
                .init(red: 0.55, green: 0.75, blue: 1.00), .init(red: 0.70, green: 0.80, blue: 1.00), .init(red: 0.55, green: 0.90, blue: 0.95),
                .init(red: 0.75, green: 0.70, blue: 1.00), .init(red: 0.85, green: 0.90, blue: 1.00), .init(red: 0.60, green: 0.92, blue: 0.90),
                .init(red: 0.90, green: 0.85, blue: 1.00), .init(red: 0.80, green: 0.88, blue: 1.00), .init(red: 0.75, green: 0.95, blue: 0.95)
            ]
        )
        .ignoresSafeArea()
    }
}

/// Wraps a tool view in its own navigation stack with a large title, the shared
/// background and the About button in the toolbar (rendered as glass by the system).
struct ToolScreen<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: Content

    @State private var isShowingAbout = false

    var body: some View {
        NavigationStack {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { GlassBackground() }
                .navigationTitle(title)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("About", systemImage: "info") {
                            isShowingAbout = true
                        }
                    }
                }
                .sheet(isPresented: $isShowingAbout) {
                    NavigationStack {
                        AboutView()
                            .toolbar {
                                ToolbarItem(placement: .confirmationAction) {
                                    Button("Done", systemImage: "checkmark") {
                                        isShowingAbout = false
                                    }
                                }
                            }
                    }
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                }
        }
    }
}
