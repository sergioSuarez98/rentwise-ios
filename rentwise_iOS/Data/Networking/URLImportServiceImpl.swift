import Foundation

/// Best-effort URL import: one GET request with a plain user agent and a
/// short timeout, then local parsing. No credentials, no retries, no
/// anti-scraping evasion — portals that block it fall back to manual entry.
struct URLImportServiceImpl: URLImportService {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchDraft(from url: URL) async throws -> PropertyDraft {
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.setValue("Mozilla/5.0 (compatible; Rentwise/1.0)", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw NetworkError.server(statusCode: statusCode)
        }
        guard let html = String(data: data, encoding: .utf8) else {
            return PropertyDraft(originalURL: url)
        }
        var draft = HTMLMetadataParser.parse(html: html, sourceURL: url)
        // The visible text feeds the AI enrichment (features the parser
        // cannot extract). Best-effort: an empty page simply means no
        // enrichment material.
        draft.pageText = HTMLMetadataParser.visibleText(html: html)
        return draft
    }
}
