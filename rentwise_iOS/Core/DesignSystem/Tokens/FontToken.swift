import SwiftUI

/// Typography tokens. Always based on system text styles so Dynamic Type
/// is preserved. Never use fixed-size fonts in feature views.
extension Font {
    /// Screen title (e.g. "Rentwise").
    static let rwScreenTitle = Font.largeTitle.weight(.bold)

    /// Card/section titles.
    static let rwTitle = Font.title3.weight(.semibold)

    /// Emphasized inline titles (property name in detail, alert titles).
    static let rwHeadline = Font.headline.weight(.semibold)

    /// Small section headers inside detail cards.
    static let rwSectionTitle = Font.subheadline.weight(.semibold)

    /// Prices and other prominent figures.
    static let rwPrice = Font.title2.weight(.bold)

    /// Body text.
    static let rwBody = Font.body

    /// Metadata (location, bedrooms, surface…).
    static let rwMeta = Font.subheadline

    /// Small labels (badges, chips).
    static let rwLabel = Font.footnote.weight(.semibold)
}

/// Shared text tracking for the Clean Native style.
struct RWTitleTracking: ViewModifier {
    func body(content: Content) -> some View {
        content.kerning(-0.5)
    }
}

extension View {
    /// Applies the negative tracking used on large titles.
    func rwScreenTitleStyle() -> some View {
        font(.rwScreenTitle).kerning(-0.5).foregroundStyle(Color.rwTextPrimary)
    }
}
