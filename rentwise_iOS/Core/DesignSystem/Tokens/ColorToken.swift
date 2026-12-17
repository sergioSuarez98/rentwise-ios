import SwiftUI

/// Semantic color tokens. Values live in Assets.xcassets (light/dark variants).
/// Views must never use literal colors — only these tokens or system colors.
extension Color {
    static let rwAccent = Color("AccentColor")
    static let rwAccentPressed = Color("AccentPressed")
    static let rwAccentSoft = Color("AccentSoft")
    static let rwScoreGood = Color("ScoreGood")
    static let rwScoreMid = Color("ScoreMid")
    static let rwScoreLow = Color("ScoreLow")
    static let rwInfo = Color("Info")
    static let rwSurfaceMuted = Color("SurfaceMuted")

    /// Semantic aliases over system colors for grouped surfaces.
    static let rwSurface = Color(.systemBackground)
    static let rwTextPrimary = Color(.label)
    static let rwTextSecondary = Color(.secondaryLabel)
    static let rwSeparator = Color(.separator)
}

/// Exposes the color tokens in `ShapeStyle` contexts
/// (`foregroundStyle(.rwAccent)`, `.background(.rwSurface, …)`).
extension ShapeStyle where Self == Color {
    static var rwAccent: Color { .rwAccent }
    static var rwAccentPressed: Color { .rwAccentPressed }
    static var rwAccentSoft: Color { .rwAccentSoft }
    static var rwScoreGood: Color { .rwScoreGood }
    static var rwScoreMid: Color { .rwScoreMid }
    static var rwScoreLow: Color { .rwScoreLow }
    static var rwInfo: Color { .rwInfo }
    static var rwSurfaceMuted: Color { .rwSurfaceMuted }
    static var rwSurface: Color { .rwSurface }
    static var rwTextPrimary: Color { .rwTextPrimary }
    static var rwTextSecondary: Color { .rwTextSecondary }
    static var rwSeparator: Color { .rwSeparator }
}
