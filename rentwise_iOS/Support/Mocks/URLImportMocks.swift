import Foundation

/// Mock URL import service for previews and unit tests. Returns a fixed
/// draft (or a configurable one) without touching the network.
struct MockURLImportService: URLImportService {
    var draft: PropertyDraft
    var error: Error?

    init(draft: PropertyDraft = PropertyDraft(), error: Error? = nil) {
        self.draft = draft
        self.error = error
    }

    func fetchDraft(from url: URL) async throws -> PropertyDraft {
        if let error {
            throw error
        }
        var result = draft
        result.originalURL = url
        return result
    }
}
