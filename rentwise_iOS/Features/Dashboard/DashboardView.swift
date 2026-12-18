import SwiftUI

/// Dashboard: placeholder screen for Phase 1 that exercises the design
/// system (tokens, cards, chips, score pill) with demo data.
/// It will be replaced by the real property feed in Phase 3.
struct DashboardView: View {
    private let demoListings = DemoContent.listings

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RWSpacing.l) {
                Text("dashboard.subtitle")
                    .font(.rwMeta)
                    .foregroundStyle(.rwTextSecondary)

                chipsRow

                ForEach(demoListings) { listing in
                    DemoPropertyCard(price: listing.price, score: listing.score)
                }
            }
            .padding(.horizontal, RWSpacing.l)
        }
        .background(.rwSurface)
        .navigationTitle("Rentwise")
    }

    private var chipsRow: some View {
        HStack(spacing: RWSpacing.s) {
            FilterChip(title: "chip.score", isSelected: true, action: {})
            FilterChip(title: "chip.price", isSelected: false, action: {})
            FilterChip(title: "chip.recent", isSelected: false, action: {})
        }
    }
}

private struct DemoPropertyCard: View {
    let price: String
    let score: Int

    var body: some View {
        HStack(spacing: RWSpacing.m) {
            // Icon-only placeholder: its size derives from the font, so it
            // adapts to Dynamic Type and different device sizes.
            Image(systemName: "house")
                .font(.rwTitle)
                .foregroundStyle(.rwTextSecondary)
                .padding(RWSpacing.m)
                .background(.rwSurfaceMuted, in: .rect(cornerRadius: RWRadius.badge))

            VStack(alignment: .leading, spacing: RWSpacing.xs) {
                Text(price)
                    .font(.rwPrice)
                    .foregroundStyle(.rwTextPrimary)
                Text("dashboard.demo.meta")
                    .font(.rwMeta)
                    .foregroundStyle(.rwTextSecondary)
            }

            Spacer()

            ScorePill(score: score)
        }
        .padding(RWSpacing.m)
        .rwCardStyle()
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
}
