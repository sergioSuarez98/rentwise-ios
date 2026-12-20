import Foundation

/// Best-effort result of importing a listing from a URL. Every field is
/// optional: the fetch never "fails completely" — it returns whatever the
/// page exposed, and the user fills in the rest manually.
struct PropertyDraft: Hashable {
    var title: String?
    var monthlyRent: Double?
    var city: String?
    /// Surface in m², when the listing discloses it.
    var surfaceArea: Double?
    /// Number of bedrooms, when the listing discloses it.
    var bedrooms: Int?
    var imageURL: URL?
    var originalURL: URL?

    init(
        title: String? = nil,
        monthlyRent: Double? = nil,
        city: String? = nil,
        surfaceArea: Double? = nil,
        bedrooms: Int? = nil,
        imageURL: URL? = nil,
        originalURL: URL? = nil
    ) {
        self.title = title
        self.monthlyRent = monthlyRent
        self.city = city
        self.surfaceArea = surfaceArea
        self.bedrooms = bedrooms
        self.imageURL = imageURL
        self.originalURL = originalURL
    }
}

/// Imports listing metadata from a public URL (single best-effort request,
/// no credentials, no aggressive scraping). Implementations live in the Data
/// layer; tests use a mock from `Support/Mocks`.
protocol URLImportService {
    func fetchDraft(from url: URL) async throws -> PropertyDraft
}
