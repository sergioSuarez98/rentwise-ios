import SwiftUI

/// Dashboard: placeholder screen for Phase 1 that exercises the design
/// system (tokens, cards, chips, score pill) with demo data.
/// It will be replaced by the real property feed in Phase 3.
struct DashboardView: View {
    private let demoListings: [(price: String, score: Int)] = [
        ("1.250 €/mes", 92),
        ("980 €/mes", 76),
        ("1.450 €/mes", 63),
        ("1.100 €/mes", 45)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RWSpacing.l) {
                Text("dashboard.subtitle")
                    .font(.rwMeta)
                    .foregroundStyle(.rwTextSecondary)

                chipsRow

                ForEach(demoListings, id: \.score) { listing in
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
            RoundedRectangle(cornerRadius: RWRadius.badge)
                .fill(.rwSurfaceMuted)
                .frame(width: 64, height: 64)
                .overlay {
                    Image(systemName: "house")
                        .foregroundStyle(.rwTextSecondary)
                }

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
