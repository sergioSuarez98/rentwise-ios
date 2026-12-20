import SwiftUI

/// Feed card view data: a presentation projection of `Property` with
/// display-ready, localized strings. Formatting lives here, not in the view,
/// so it is unit-testable and previews are deterministic.
struct PropertyCard: Identifiable, Hashable {
    let id: UUID
    let title: String
    let priceText: String
    let locationText: String
    let metaText: String?
    let imageURL: URL?
    let score: Int?

    init(property: Property, scoreOverride: Int? = nil) {
        self.id = property.id
        self.title = property.title
        self.priceText = property.monthlyRent
            .formatted(.currency(code: "EUR").precision(.fractionLength(0)))
            + String(localized: "card_price_perMonth")
        self.locationText = property.locationDescription
        self.metaText = Self.metaText(for: property)
        self.imageURL = property.imageURL
        // `scoreOverride` lets the feed show the deterministic fit score;
        // `nil` keeps the property's own score.
        self.score = scoreOverride ?? property.score
    }

    private static func metaText(for property: Property) -> String? {
        var parts: [String] = []
        if let bedrooms = property.bedrooms, bedrooms > 0 {
            parts.append("\(bedrooms) \(String(localized: "property_meta_bedrooms_short"))")
        }
        if let surface = property.surfaceArea {
            parts.append(surface.formatted(.number.precision(.fractionLength(0))) + " m²")
        }
        parts.append(property.propertyType.localizedName)
        return parts.joined(separator: " · ")
    }
}

/// Feed card: thumbnail, price, location, meta and score badge.
struct PropertyCardView: View {
    let card: PropertyCard

    var body: some View {
        HStack(spacing: RWSpacing.m) {
            thumbnail

            VStack(alignment: .leading, spacing: RWSpacing.xs) {
                Text(card.title)
                    .font(.rwBody)
                    .foregroundStyle(.rwTextPrimary)
                    .lineLimit(2)
                Text(card.priceText)
                    .font(.rwPrice)
                    .foregroundStyle(.rwTextPrimary)
                Text(card.locationText)
                    .font(.rwMeta)
                    .foregroundStyle(.rwTextSecondary)
                if let meta = card.metaText {
                    Text(meta)
                        .font(.rwMeta)
                        .foregroundStyle(.rwTextSecondary)
                }
            }

            Spacer(minLength: RWSpacing.s)

            if let score = card.score {
                ScorePill(score: score)
            }
        }
        .padding(RWSpacing.m)
        .rwCardStyle()
    }

    private var thumbnail: some View {
        AsyncImage(url: card.imageURL) { image in
            image
                .resizable()
                .aspectRatio(contentMode: .fill)
        } placeholder: {
            placeholderIcon
        }
        .frame(width: 84, height: 84)
        .clipShape(.rect(cornerRadius: RWRadius.badge))
        .accessibilityHidden(true)
    }

    private var placeholderIcon: some View {
        Image(systemName: "house")
            .font(.rwTitle)
            .foregroundStyle(.rwTextSecondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.rwSurfaceMuted, in: .rect(cornerRadius: RWRadius.badge))
    }
}

#Preview("Card") {
    PropertyCardView(card: PropertyCard(property: Property(
        title: "Piso luminoso en Chamberí",
        monthlyRent: 1250,
        city: "Madrid",
        district: "Chamberí",
        surfaceArea: 85,
        bedrooms: 3,
        propertyType: .apartment,
        score: 92
    )))
    .padding()
}
