import Testing
import SwiftUI
@testable import rentwise_iOS

/// Unit tests for the compatibility score palette mapping.
struct ScorePaletteTests {
    @Test("Scores of 85 or above map to the accent tier")
    func excellentScoresUseAccent() {
        #expect(ScorePalette.label(for: 85) == String(localized: "score.level.excellent"))
        #expect(ScorePalette.label(for: 100) == String(localized: "score.level.excellent"))
    }

    @Test("Scores of 70 to 84 map to the good tier")
    func goodScores() {
        #expect(ScorePalette.label(for: 70) == String(localized: "score.level.good"))
        #expect(ScorePalette.label(for: 84) == String(localized: "score.level.good"))
    }

    @Test("Scores of 50 to 69 map to the fair tier")
    func fairScores() {
        #expect(ScorePalette.label(for: 50) == String(localized: "score.level.fair"))
        #expect(ScorePalette.label(for: 69) == String(localized: "score.level.fair"))
    }

    @Test("Scores below 50 map to the low tier")
    func lowScores() {
        #expect(ScorePalette.label(for: 0) == String(localized: "score.level.low"))
        #expect(ScorePalette.label(for: 49) == String(localized: "score.level.low"))
    }

    @Test("Boundary scores belong to exactly one tier")
    func boundariesDoNotOverlap() {
        let labels = [
            ScorePalette.label(for: 49),
            ScorePalette.label(for: 50),
            ScorePalette.label(for: 69),
            ScorePalette.label(for: 70),
            ScorePalette.label(for: 84),
            ScorePalette.label(for: 85)
        ]
        let uniqueLabels = Set(labels)
        #expect(uniqueLabels.count == 4)
    }
}
