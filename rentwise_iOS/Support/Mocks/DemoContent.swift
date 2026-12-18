import Foundation

/// Demo content used by placeholder screens and previews while the real
/// data layer is under construction (Phases 2–3).
///
/// All mock data is centralized here (and later in `AI/Mock` and
/// `Resources/PreviewData/`) so screens never define their own fixtures.
/// This keeps the door open for a first-class mock environment where real
/// data sources are swapped for mocks through dependency injection.
enum DemoContent {
    struct Listing: Identifiable, Hashable {
        let id = UUID()
        let price: String
        let score: Int
    }

    static let listings: [Listing] = [
        Listing(price: "1.250 €/mes", score: 92),
        Listing(price: "980 €/mes", score: 76),
        Listing(price: "1.450 €/mes", score: 63),
        Listing(price: "1.100 €/mes", score: 45)
    ]
}
