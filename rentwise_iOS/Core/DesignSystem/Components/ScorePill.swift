import SwiftUI

/// Compatibility score badge: colored pill with score and semantic label.
/// The color comes from `ScorePalette`; the label guarantees the information
/// is not conveyed by color alone.
struct ScorePill: View {
    let score: Int

    var body: some View {
        VStack(spacing: 0) {
            Text("\(score)")
                .font(.rwPrice)
            Text(ScorePalette.label(for: score))
                .font(.rwLabel)
                .textCase(.uppercase)
                .opacity(0.9)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, RWSpacing.m)
        .padding(.vertical, RWSpacing.s)
        .background(ScorePalette.color(for: score), in: .capsule)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(score) de 100. \(ScorePalette.label(for: score))")
    }
}

#Preview("Score levels") {
    HStack(spacing: RWSpacing.l) {
        ScorePill(score: 92)
        ScorePill(score: 76)
        ScorePill(score: 63)
        ScorePill(score: 45)
    }
    .padding()
}
