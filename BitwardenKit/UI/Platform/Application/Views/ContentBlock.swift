import BitwardenResources
import SwiftUI

// MARK: - ContentBlock

/// A view that displays a block of content, where each content item is separated by a divider.
/// The block has the secondary background color applied with rounded corners.
///
/// Adapted from: https://movingparts.io/variadic-views-in-swiftui
///
public struct ContentBlock<Content: View>: View {
    // MARK: Properties

    /// The content to display in the content block.
    let content: Content

    /// The amount of leading padding to apply to the divider.
    let dividerLeadingPadding: CGFloat

    // MARK: View

    public var body: some View {
        // This uses SwiftUI's `VariadicView` API, which isn't part of SwiftUI's public API but
        // since much of SwiftUI itself uses this, there's a low likelihood of this being removed.
        _VariadicView.Tree(Layout(dividerLeadingPadding: dividerLeadingPadding)) {
            // Variadic children resolve their environment here, not inside the layout's card,
            // so mark them as sitting on glass at this point.
            content
                .environment(\.isOnFridayGlass, true)
        }
    }

    // MARK: Initialization

    /// Initialize a `ContentBlock`.
    ///
    /// - Parameters:
    ///   - dividerLeadingPadding: The amount of leading padding to apply to the divider. Defaults
    ///     to `0` which will cause the divider to span the full width of the view.
    ///   - content: The content to display in the content block.
    ///
    public init(dividerLeadingPadding: CGFloat = 0, @ViewBuilder content: () -> Content) {
        self.content = content()
        self.dividerLeadingPadding = dividerLeadingPadding
    }
}

extension ContentBlock {
    /// The layout for the content block.
    private struct Layout: _VariadicView_UnaryViewRoot {
        // MARK: Properties

        /// The amount of leading padding to apply to the divider.
        let dividerLeadingPadding: CGFloat

        // MARK: View

        func body(children: _VariadicView.Children) -> some View {
            let last = children.last?.id

            VStack(spacing: 0) {
                ForEach(children) { child in
                    VStack(alignment: .leading, spacing: 0) {
                        child

                        if child.id != last {
                            FridayGlassDivider()
                                .padding(.leading, dividerLeadingPadding)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .fridayGlassCard()
        }
    }
}

// MARK: - FridayGlass

/// F.R.I.D.A.Y. Vault glass surfaces, matching the web vault (25.09.2026): one tinted, blurred
/// surface with a hairline edge and a soft drop shadow for every card, list, and settings block.
///
/// Values mirror `FRIDAY-Vault-Web/src/user.vaultwarden.scss.hbs` ("Glas für alle drei"):
/// dark `rgba(10, 24, 38, 0.6)`, edge `rgba(255, 255, 255, 0.055)`, shadow `0 18 44 rgba(0, 0, 0, 0.22)`;
/// light `rgba(255, 255, 255, 0.62)`, edge `rgba(0, 106, 159, 0.1)`, shadow `0 16 40 rgba(43, 82, 104, 0.1)`.
public enum FridayGlass {
    /// The corner radius of glass cards.
    public static let cornerRadius: CGFloat = 16

    /// The corner radius of smaller glass controls such as single fields.
    public static let controlCornerRadius: CGFloat = 12

    /// The tint laid over the blur. Dark uses 0.8 instead of the web's 0.6 because the iOS
    /// material already lifts the backdrop toward neutral grey; 0.8 brings it back to night blue.
    public static let tint = dynamic(
        dark: UIColor(red: 10 / 255, green: 24 / 255, blue: 38 / 255, alpha: 0.8),
        light: UIColor(red: 1, green: 1, blue: 1, alpha: 0.62),
    )

    /// The opaque fallback used when Reduce Transparency is on.
    public static let solid = dynamic(
        dark: UIColor(red: 12 / 255, green: 27 / 255, blue: 44 / 255, alpha: 1),
        light: UIColor(red: 1, green: 1, blue: 1, alpha: 1),
    )

    /// The hairline edge around a glass surface.
    public static let edge = dynamic(
        dark: UIColor(white: 1, alpha: 0.055),
        light: UIColor(red: 0, green: 106 / 255, blue: 159 / 255, alpha: 0.1),
    )

    /// The faint top highlight inside a glass surface (`inset 0 1px`).
    public static let highlight = dynamic(
        dark: UIColor(white: 1, alpha: 0.04),
        light: UIColor(white: 1, alpha: 0.5),
    )

    /// The separator between rows inside a glass surface.
    public static let divider = dynamic(
        dark: UIColor(white: 1, alpha: 0.06),
        light: UIColor(red: 0, green: 106 / 255, blue: 159 / 255, alpha: 0.1),
    )

    /// The drop shadow color.
    public static let shadow = dynamic(
        dark: UIColor(white: 0, alpha: 0.22),
        light: UIColor(red: 43 / 255, green: 82 / 255, blue: 104 / 255, alpha: 0.1),
    )

    private static func dynamic(dark: UIColor, light: UIColor) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

/// The background of a F.R.I.D.A.Y. glass card: blur, tint, hairline edge, top highlight and shadow.
public struct FridayGlassSurface: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    let cornerRadius: CGFloat

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        ZStack {
            if reduceTransparency {
                shape.fill(FridayGlass.solid)
            } else {
                shape.fill(.ultraThinMaterial)
                shape.fill(FridayGlass.tint)
            }
        }
        .compositingGroup()
        .shadow(color: FridayGlass.shadow, radius: 20, x: 0, y: 16)
        .overlay(shape.strokeBorder(FridayGlass.edge, lineWidth: 1))
        .overlay(
            shape
                .inset(by: 1)
                .stroke(
                    LinearGradient(
                        colors: [FridayGlass.highlight, .clear],
                        startPoint: .top,
                        endPoint: UnitPoint(x: 0.5, y: 0.08),
                    ),
                    lineWidth: 1,
                ),
        )
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Creates a glass surface with the given corner radius.
    public init(cornerRadius: CGFloat = FridayGlass.cornerRadius) {
        self.cornerRadius = cornerRadius
    }
}

/// A one-pixel row separator for use inside glass surfaces.
public struct FridayGlassDivider: View {
    @Environment(\.displayScale) private var displayScale

    public var body: some View {
        Rectangle()
            .fill(FridayGlass.divider)
            .frame(height: 1 / max(displayScale, 1))
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }

    /// Creates a glass divider.
    public init() {}
}

private struct IsOnFridayGlassKey: EnvironmentKey {
    static let defaultValue = false
}

public extension EnvironmentValues {
    /// Whether the view already sits on a F.R.I.D.A.Y. glass card, so rows and fields inside it
    /// stay transparent instead of stacking a second surface.
    var isOnFridayGlass: Bool {
        get { self[IsOnFridayGlassKey.self] }
        set { self[IsOnFridayGlassKey.self] = newValue }
    }
}

/// A glass card. A card that already sits on glass (e.g. a toggle block inside the login card)
/// only keeps its clipping, so glass never stacks on glass.
private struct FridayGlassCard: ViewModifier {
    @Environment(\.isOnFridayGlass) private var isOnFridayGlass

    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if isOnFridayGlass {
            content.clipShape(shape)
        } else {
            content
                .environment(\.isOnFridayGlass, true)
                .clipShape(shape)
                .background(FridayGlassSurface(cornerRadius: cornerRadius))
        }
    }
}

/// The background of a field or row: transparent on a glass card, its own glass card otherwise.
private struct FridayFieldBackground: ViewModifier {
    @Environment(\.isOnFridayGlass) private var isOnFridayGlass

    let cornerRadius: CGFloat
    let isEnabled: Bool

    func body(content: Content) -> some View {
        if !isEnabled {
            content
                .background(SharedAsset.Colors.backgroundSecondaryDisabled.swiftUIColor)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else if isOnFridayGlass {
            content.contentShape(Rectangle())
        } else {
            content.fridayGlassCard(cornerRadius: cornerRadius)
        }
    }
}

public extension View {
    /// Places the view on a F.R.I.D.A.Y. glass card and clips its content to the card's corners.
    ///
    /// - Parameter cornerRadius: The corner radius of the card.
    ///
    func fridayGlassCard(cornerRadius: CGFloat = FridayGlass.cornerRadius) -> some View {
        modifier(FridayGlassCard(cornerRadius: cornerRadius))
    }

    /// The background of a field or settings row: transparent when it already sits on a glass
    /// card, otherwise its own glass card.
    ///
    /// - Parameters:
    ///   - isEnabled: Whether the field is enabled; disabled fields keep the muted solid fill.
    ///   - cornerRadius: The corner radius when the field stands on its own.
    ///
    func fridayFieldBackground(
        isEnabled: Bool = true,
        cornerRadius: CGFloat = FridayGlass.controlCornerRadius,
    ) -> some View {
        modifier(FridayFieldBackground(cornerRadius: cornerRadius, isEnabled: isEnabled))
    }
}

// MARK: - View + ContentBlock

public extension View {
    /// Wraps the view within a `ContentBlock`.
    ///
    func contentBlock() -> some View {
        ContentBlock {
            self
        }
    }
}

// MARK: Previews

#if DEBUG
#Preview {
    ContentBlock {
        Text("Apple 🍎").padding()
        Text("Banana 🍌").padding()
        Text("Grapes 🍇").padding()
    }
    .padding()
    .background(SharedAsset.Colors.backgroundPrimary.swiftUIColor)
}
#endif
