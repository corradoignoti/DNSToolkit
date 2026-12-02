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

/// App-wide background. Liquid Glass refracts what sits behind it, so the
/// gradient carries a few soft color accents rather than being flat.
struct GlassBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color("AppGlassTop"), Color("AppGlassBottom")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            GeometryReader { proxy in
                let size = proxy.size
                Circle()
                    .fill(Color.blue.opacity(0.22))
                    .frame(width: size.width * 0.9)
                    .blur(radius: 80)
                    .position(x: size.width * 0.1, y: size.height * 0.12)

                Circle()
                    .fill(Color.teal.opacity(0.18))
                    .frame(width: size.width * 0.8)
                    .blur(radius: 90)
                    .position(x: size.width * 0.95, y: size.height * 0.55)

                Circle()
                    .fill(Color.indigo.opacity(0.16))
                    .frame(width: size.width * 0.9)
                    .blur(radius: 100)
                    .position(x: size.width * 0.2, y: size.height * 0.95)
            }
        }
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
