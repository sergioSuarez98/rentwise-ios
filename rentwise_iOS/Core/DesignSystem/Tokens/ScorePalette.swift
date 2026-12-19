import SwiftUI

/// Single source of truth for compatibility score colors and labels.
/// 85–100 → accent · 70–84 → good · 50–69 → mid · 0–49 → low.
/// Color is always accompanied by a textual label (accessibility).
enum ScorePalette {
    static func color(for score: Int) -> Color {
        switch score {
        case 85...100: .rwAccent
        case 70..<85: .rwScoreGood
        case 50..<70: .rwScoreMid
        default: .rwScoreLow
        }
    }

    static func label(for score: Int) -> String {
        switch score {
        case 85...100: String(localized: "score_level_excellent")
        case 70..<85: String(localized: "score_level_good")
        case 50..<70: String(localized: "score_level_fair")
        default: String(localized: "score_level_low")
        }
    }
}
